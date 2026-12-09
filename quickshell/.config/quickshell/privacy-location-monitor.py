#!/usr/bin/env python3

import json
import os
import re
import signal
import subprocess
import threading


_lock = threading.Lock()
_active = {}
_monitors = []


def _process_name(bus, sender):
    try:
        status = subprocess.check_output(
            ["busctl", f"--{bus}", "status", sender],
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=2,
        )
    except (OSError, subprocess.SubprocessError):
        return "Application"

    pid_match = re.search(r"^PID=(\d+)$", status, re.MULTILINE)
    if not pid_match:
        return "Application"

    pid = int(pid_match.group(1))
    fallback = "Application"
    for _ in range(12):
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as cmdline_file:
                cmdline = cmdline_file.read().split(b"\0")
            with open(f"/proc/{pid}/status", encoding="utf-8") as status_file:
                process_status = status_file.read()
        except OSError:
            break

        args = [arg.decode("utf-8", "replace") for arg in cmdline if arg]
        if args:
            executable = os.path.basename(args[0]).lower()
            app_names = {
                "firefox": "Firefox",
                "chromium": "Chromium",
                "google-chrome": "Google Chrome",
                "brave": "Brave",
                "microsoft-edge": "Microsoft Edge",
            }
            if executable in app_names:
                return app_names[executable]
            if fallback == "Application" and executable not in {
                "xdg-desktop-portal",
                "xdg-desktop-portal-gtk",
                "xdg-desktop-portal-wlr",
            }:
                fallback = executable

        parent_match = re.search(r"^PPid:\s+(\d+)$", process_status, re.MULTILINE)
        if not parent_match:
            break
        parent_pid = int(parent_match.group(1))
        if parent_pid <= 1 or parent_pid == pid:
            break
        pid = parent_pid

    return fallback.replace("-", " ").title()


def _emit(event, app):
    apps = sorted(set(_active.values()))
    print(json.dumps({"event": event, "app": app, "apps": apps}), flush=True)


def _handle_message(bus, message):
    if "method call " not in message:
        return

    interface_match = re.search(r"interface=([^;\s]+)", message)
    member_match = re.search(r"member=([^;\s]+)", message)
    sender_match = re.search(r"sender=([^\s]+)", message)
    path_match = re.search(r"path=([^;\s]+)", message)
    if not (interface_match and member_match and sender_match and path_match):
        return

    interface = interface_match.group(1)
    member = member_match.group(1)
    if interface == "org.freedesktop.GeoClue2.Client":
        source = "geoclue"
    elif interface == "org.freedesktop.portal.Location":
        source = "portal"
    else:
        return

    if member not in {"Start", "Stop"}:
        return

    sender = sender_match.group(1)
    key = f"{source}:{sender}:{path_match.group(1)}"
    with _lock:
        if member == "Start":
            if key in _active:
                return
            app = _process_name(bus, sender)
            _active[key] = app
            _emit("start", app)
        else:
            app = _active.pop(key, None)
            if app is not None:
                _emit("stop", app)


def _monitor(bus, interface):
    try:
        process = subprocess.Popen(
            [
                "dbus-monitor",
                f"--{bus}",
                f"type='method_call',interface='{interface}'",
            ],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
        )
    except OSError as error:
        print(f"Location monitor: cannot start dbus-monitor: {error}", flush=True)
        return

    _monitors.append(process)
    message = []
    assert process.stdout is not None
    for line in process.stdout:
        if re.match(r"^(?:signal|method call|method return|error) time=", line):
            if message:
                _handle_message(bus, "".join(message))
            message = [line]
        elif line.strip():
            message.append(line)
        elif message:
            _handle_message(bus, "".join(message))
            message.clear()


def _shutdown(_signum, _frame):
    for process in _monitors:
        process.terminate()


signal.signal(signal.SIGTERM, _shutdown)
signal.signal(signal.SIGINT, _shutdown)

print(json.dumps({"event": "state", "app": "", "apps": []}), flush=True)
threads = [
    threading.Thread(
        target=_monitor,
        args=("system", "org.freedesktop.GeoClue2.Client"),
        daemon=True,
    ),
    threading.Thread(
        target=_monitor,
        args=("session", "org.freedesktop.portal.Location"),
        daemon=True,
    ),
]
for thread in threads:
    thread.start()

for thread in threads:
    thread.join()

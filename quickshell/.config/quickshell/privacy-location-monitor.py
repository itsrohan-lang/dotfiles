#!/usr/bin/env python3

import argparse
import ctypes
import glob
import json
import os
import re
import signal
import subprocess
import sys
import threading
import time


_lock = threading.Lock()
_active = {}
_monitors = []
_stop_event = threading.Event()
_initial_ppid = os.getppid()

_BROWSER_MAP = {
    "firefox": "Firefox",
    "firefox-bin": "Firefox",
    "chromium": "Chromium",
    "google-chrome": "Google Chrome",
    "chrome": "Google Chrome",
    "brave": "Brave",
    "brave-browser": "Brave",
    "microsoft-edge": "Microsoft Edge",
    "zen": "Zen Browser",
    "zen-bin": "Zen Browser",
    "librewolf": "LibreWolf",
    "vivaldi-bin": "Vivaldi",
    "floorp": "Floorp",
}

_APP_MAP = {
    "telegram": "Telegram",
    "telegramdesktop": "Telegram",
    "org.telegram.desktop": "Telegram",
    "discord": "Discord",
    "vesktop": "Vesktop",
    "obs": "OBS Studio",
    "mpv": "mpv",
}

_IGNORED_PORTAL_EXECS = {
    "xdg-desktop-portal",
    "xdg-desktop-portal-gtk",
    "xdg-desktop-portal-wlr",
}

_IGNORED_VIDEO_DAEMONS = {
    "pipewire",
    "pipewire-pulse",
    "wireplumber",
    "xdg-desktop-portal",
    "xdg-desktop-portal-gtk",
    "xdg-desktop-portal-wlr",
    "udevd",
    "systemd-udevd",
}

_BROWSER_TITLE_SUFFIXES = (
    " — Mozilla Firefox Private Browsing",
    " — Mozilla Firefox",
    " - Mozilla Firefox",
    " - Chromium",
    " - Google Chrome",
    " - Brave",
    " - Microsoft Edge",
    " — Zen Browser",
    " — LibreWolf",
    " - Vivaldi",
    " — Floorp",
)

_GENERIC_TITLES = {
    "",
    "mozilla firefox",
    "mozilla firefox private browsing",
    "firefox",
    "new tab",
    "private browsing",
    "start page",
    "chromium",
    "google chrome",
    "brave",
}

_PORTAL_TTL_SECONDS = 30.0


def _set_pdeathsig():
    try:
        libc = ctypes.CDLL("libc.so.6", use_errno=True)
        libc.prctl(1, signal.SIGTERM)
    except OSError:
        pass


def _mango_clients():
    try:
        raw = subprocess.check_output(
            ["mmsg", "get", "all-clients"],
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=1.5,
        )
        data = json.loads(raw)
        return data.get("clients", []) if isinstance(data, dict) else []
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        return []


def _clean_browser_title(raw_title, browser_name):
    title = (raw_title or "").strip()
    for suffix in _BROWSER_TITLE_SUFFIXES:
        if title.endswith(suffix):
            title = title[: -len(suffix)].strip()
            break
    if title.lower() in _GENERIC_TITLES or title.lower() == browser_name.lower():
        return ""
    if len(title) > 48:
        title = title[:45].rstrip() + "..."
    return title


def _read_proc_chain(start_pid):
    chain = []
    seen = set()
    pid = start_pid
    for _ in range(12):
        if pid <= 1 or pid in seen:
            break
        seen.add(pid)
        executable = ""
        try:
            with open(f"/proc/{pid}/cmdline", "rb") as f:
                args = [a.decode("utf-8", "replace") for a in f.read().split(b"\0") if a]
            if args:
                executable = os.path.basename(args[0]).lower()
        except OSError:
            executable = ""
        if not executable:
            try:
                with open(f"/proc/{pid}/comm", encoding="utf-8", errors="replace") as f:
                    executable = f.read().strip().lower()
            except OSError:
                break
        chain.append((pid, executable))
        try:
            with open(f"/proc/{pid}/status", encoding="utf-8", errors="replace") as f:
                status_text = f.read()
        except OSError:
            break
        m = re.search(r"^PPid:\s+(\d+)$", status_text, re.MULTILINE)
        if not m:
            break
        pid = int(m.group(1))
    return chain


def _match_browser_title(chain_pids, browser_name, clients):
    if not clients:
        return ""
    pid_set = set(chain_pids)
    matches = [c for c in clients if c.get("pid") in pid_set]
    if not matches:
        b_lower = browser_name.lower()
        matches = [c for c in clients if b_lower in str(c.get("appid", "")).lower()]
    if not matches:
        return ""
    matches.sort(key=lambda c: (not c.get("is_focused", False), not c.get("is_visible", False)))
    for client in matches:
        cleaned = _clean_browser_title(client.get("title", ""), browser_name)
        if cleaned:
            return cleaned
    return ""


def _resolve_subject(pid=None, hint_name="", clients=None):
    chain = _read_proc_chain(int(pid)) if pid else []
    chain_pids = [p for p, _ in chain]

    browser_name = ""
    app_name = ""
    for _, exe in chain:
        if exe in _BROWSER_MAP:
            browser_name = _BROWSER_MAP[exe]
            break
        if exe in _APP_MAP and not app_name:
            app_name = _APP_MAP[exe]
        elif not app_name and exe not in _IGNORED_PORTAL_EXECS and exe not in {
            "python3",
            "python",
            "sh",
            "bash",
        }:
            app_name = exe

    if not browser_name and hint_name:
        h_low = hint_name.strip().lower()
        if h_low in _BROWSER_MAP:
            browser_name = _BROWSER_MAP[h_low]
        elif h_low in _APP_MAP:
            app_name = _APP_MAP[h_low]
        elif not app_name:
            app_name = hint_name.strip()

    if browser_name:
        if clients is None:
            clients = _mango_clients()
        site = _match_browser_title(chain_pids, browser_name, clients)
        return f"{browser_name} ({site})" if site else browser_name

    if app_name:
        if app_name in _APP_MAP.values():
            return app_name
        return app_name.replace("-", " ").title() if "-" in app_name and app_name.islower() else app_name

    return "Application"


def _process_name(bus, sender, clients=None):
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
    return _resolve_subject(pid=int(pid_match.group(1)), clients=clients)


def _active_apps():
    return sorted(set(item["app"] for item in _active.values()))


def _emit(event, app):
    print(json.dumps({"event": event, "app": app, "apps": _active_apps()}), flush=True)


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
    sender = sender_match.group(1)
    path = path_match.group(1)
    now = time.monotonic()

    if interface == "org.freedesktop.GeoClue2.Client" and member in {"Start", "Stop"}:
        key = f"geoclue:{sender}:{path}"
        with _lock:
            if member == "Start":
                app = _process_name(bus, sender)
                is_new = key not in _active
                _active[key] = {"app": app, "expires": None}
                if is_new:
                    _emit("start", app)
            else:
                removed = _active.pop(key, None)
                if removed is not None:
                    _emit("stop", removed["app"])
        return

    if interface == "org.freedesktop.portal.Location" and member == "Start":
        session_match = re.search(r'object path "([^"]+)"', message)
        session_path = session_match.group(1) if session_match else ""
        key = f"portal:{session_path or sender}"
        with _lock:
            app = _process_name(bus, sender)
            is_new = key not in _active or _active[key]["app"] != app
            _active[key] = {"app": app, "expires": now + _PORTAL_TTL_SECONDS}
            if is_new:
                _emit("start", app)
        return

    if interface == "org.freedesktop.portal.Session" and member == "Close":
        key = f"portal:{path}"
        with _lock:
            removed = _active.pop(key, None)
            if removed is not None:
                _emit("stop", removed["app"])


def _monitor(bus, match_rule):
    try:
        process = subprocess.Popen(
            ["dbus-monitor", f"--{bus}", match_rule],
            stdout=subprocess.PIPE,
            stderr=subprocess.DEVNULL,
            text=True,
            bufsize=1,
            preexec_fn=_set_pdeathsig,
        )
    except OSError:
        return

    with _lock:
        _monitors.append(process)
    message = []
    assert process.stdout is not None
    for line in process.stdout:
        if _stop_event.is_set():
            break
        if re.match(r"^(?:signal|method call|method return|error) time=", line):
            if message:
                _handle_message(bus, "".join(message))
            message = [line]
        elif line.strip():
            message.append(line)
        elif message:
            _handle_message(bus, "".join(message))
            message.clear()


def _check_media_once():
    try:
        dump = json.loads(
            subprocess.check_output(["pw-dump"], text=True, stderr=subprocess.DEVNULL, timeout=2)
        )
    except (OSError, subprocess.SubprocessError, json.JSONDecodeError):
        dump = []

    pw_clients = {}
    for obj in dump:
        if obj.get("type") == "PipeWire:Interface:Client":
            props = obj.get("info", {}).get("props", {})
            pw_clients[obj.get("id")] = props

    raw_mics = []
    raw_cams = []
    for obj in dump:
        if obj.get("type") != "PipeWire:Interface:Node":
            continue
        info = obj.get("info", {})
        if info.get("state") != "running":
            continue
        props = info.get("props", {})
        media_class = props.get("media.class", "")
        client_props = pw_clients.get(props.get("client.id"), {})
        pid = props.get("application.process.id") or client_props.get("application.process.id")
        hint = (
            props.get("application.name")
            or client_props.get("application.name")
            or props.get("node.description")
            or props.get("node.name")
            or ""
        )
        if media_class == "Stream/Input/Audio":
            capture_sink = props.get("stream.capture.sink")
            if capture_sink is True or str(capture_sink).lower() == "true":
                continue
            raw_mics.append((pid, str(hint)))
        elif media_class == "Stream/Input/Video":
            raw_cams.append((pid, str(hint)))

    video_devs = set(glob.glob("/dev/video[0-9]*"))
    if video_devs:
        seen_pids = {str(p) for p, _ in raw_cams if p}
        for proc_dir in glob.glob("/proc/[0-9]*"):
            pid_str = os.path.basename(proc_dir)
            if pid_str in seen_pids:
                continue
            try:
                with open(f"{proc_dir}/comm", encoding="utf-8", errors="replace") as f:
                    comm = f.read().strip().lower()
                if comm in _IGNORED_VIDEO_DAEMONS:
                    continue
                fds = os.listdir(f"{proc_dir}/fd")
            except OSError:
                continue
            for fd in fds:
                try:
                    target = os.readlink(f"{proc_dir}/fd/{fd}")
                except OSError:
                    continue
                if target in video_devs:
                    raw_cams.append((int(pid_str), comm))
                    seen_pids.add(pid_str)
                    break

    mango_clients = _mango_clients() if (raw_mics or raw_cams) else []
    mics = sorted(
        {_resolve_subject(pid=pid, hint_name=hint, clients=mango_clients) for pid, hint in raw_mics}
    )
    cams = sorted(
        {_resolve_subject(pid=pid, hint_name=hint, clients=mango_clients) for pid, hint in raw_cams}
    )
    print(json.dumps({"camera": cams, "microphone": mics}), flush=True)


def _cleanup_expired():
    now = time.monotonic()
    with _lock:
        expired_keys = [
            key
            for key, item in _active.items()
            if item["expires"] is not None and now >= item["expires"]
        ]
        for key in expired_keys:
            removed = _active.pop(key)
            _emit("stop", removed["app"])


def _shutdown(_signum=None, _frame=None):
    _stop_event.set()
    with _lock:
        for process in _monitors:
            try:
                process.terminate()
            except OSError:
                pass
    os._exit(0)


def main():
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--check-media", action="store_true")
    args = parser.parse_args()

    if args.check_media:
        _check_media_once()
        return

    _set_pdeathsig()
    signal.signal(signal.SIGTERM, _shutdown)
    signal.signal(signal.SIGINT, _shutdown)

    print(json.dumps({"event": "state", "app": "", "apps": []}), flush=True)
    threads = [
        threading.Thread(
            target=_monitor,
            args=("system", "type='method_call',interface='org.freedesktop.GeoClue2.Client'"),
            daemon=True,
        ),
        threading.Thread(
            target=_monitor,
            args=("session", "type='method_call',interface='org.freedesktop.portal.Location'"),
            daemon=True,
        ),
        threading.Thread(
            target=_monitor,
            args=("session", "type='method_call',interface='org.freedesktop.portal.Session',member='Close'"),
            daemon=True,
        ),
    ]
    for thread in threads:
        thread.start()

    while not _stop_event.wait(2.0):
        if os.getppid() != _initial_ppid:
            _shutdown()
        _cleanup_expired()


if __name__ == "__main__":
    main()

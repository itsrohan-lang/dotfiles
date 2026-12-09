#!/usr/bin/env python3

import ctypes
import json
import os
import signal
import time


try:
    ctypes.CDLL("libc.so.6", use_errno=True).prctl(1, signal.SIGTERM)
except OSError:
    pass
_initial_ppid = os.getppid()


def default_interface():
    try:
        with open("/proc/net/route", encoding="ascii") as routes:
            next(routes)
            candidates = []
            for line in routes:
                fields = line.split()
                if len(fields) >= 4 and fields[1] == "00000000":
                    flags = int(fields[3], 16)
                    if flags & 1:
                        candidates.append((int(fields[6]), fields[0]))
        if candidates:
            return min(candidates)[1]
    except (OSError, ValueError):
        pass
    return ""


def counters(interface):
    base = f"/sys/class/net/{interface}/statistics"
    with open(f"{base}/rx_bytes", encoding="ascii") as rx_file:
        received = int(rx_file.read())
    with open(f"{base}/tx_bytes", encoding="ascii") as tx_file:
        sent = int(tx_file.read())
    return received, sent


interface = ""
previous = None
previous_time = time.monotonic()

while True:
    if os.getppid() != _initial_ppid:
        break
    current_interface = default_interface()
    try:
        current = counters(current_interface) if current_interface else None
    except (OSError, ValueError):
        current_interface = ""
        current = None

    now = time.monotonic()
    elapsed = max(now - previous_time, 0.001)
    if current_interface != interface:
        interface = current_interface
        previous = current
        download_mbps = 0.0
        upload_mbps = 0.0
    elif current is not None and previous is not None:
        download_mbps = max(0, current[0] - previous[0]) * 8 / elapsed / 1_000_000
        upload_mbps = max(0, current[1] - previous[1]) * 8 / elapsed / 1_000_000
    else:
        download_mbps = 0.0
        upload_mbps = 0.0

    print(
        json.dumps(
            {
                "interface": interface,
                "downloadMbps": download_mbps,
                "uploadMbps": upload_mbps,
            }
        ),
        flush=True,
    )
    previous = current
    previous_time = now
    time.sleep(1)

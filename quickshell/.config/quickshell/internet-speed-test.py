#!/usr/bin/env python3

import http.client
import json
import os
import sys
import time
import urllib.request


DOWNLOAD_BYTES = 25_000_000
UPLOAD_BYTES = 8_000_000
CHUNK_BYTES = 64 * 1024
HOST = "speed.cloudflare.com"


def emit(event, **values):
    print(json.dumps({"event": event, **values}), flush=True)


def download_test():
    url = f"https://{HOST}/__down?bytes={DOWNLOAD_BYTES}&cacheBust={time.time_ns()}"
    request = urllib.request.Request(
        url,
        headers={
            "Cache-Control": "no-cache",
            "User-Agent": "QuickshellSpeedTest/1.0",
        },
    )
    transferred = 0
    last_update = time.monotonic()
    last_bytes = 0

    with urllib.request.urlopen(request, timeout=30) as response:
        started = time.monotonic()
        last_update = started
        while True:
            chunk = response.read(CHUNK_BYTES)
            if not chunk:
                break
            transferred += len(chunk)
            now = time.monotonic()
            if now - last_update >= 0.2:
                speed = (transferred - last_bytes) * 8 / (now - last_update) / 1_000_000
                emit(
                    "progress",
                    phase="download",
                    mbps=speed,
                    progress=min(transferred / DOWNLOAD_BYTES, 1),
                    transferred=transferred,
                    total=DOWNLOAD_BYTES,
                )
                last_update = now
                last_bytes = transferred

    duration = max(time.monotonic() - started, 0.001)
    if transferred == 0:
        raise RuntimeError("The download test returned no data.")
    return transferred * 8 / duration / 1_000_000


def upload_test():
    payload = os.urandom(UPLOAD_BYTES)
    connection = http.client.HTTPSConnection(HOST, timeout=30)
    transferred = 0
    last_update = time.monotonic()
    last_bytes = 0

    try:
        connection.putrequest("POST", "/__up")
        connection.putheader("Content-Type", "application/octet-stream")
        connection.putheader("Content-Length", str(len(payload)))
        connection.putheader("User-Agent", "QuickshellSpeedTest/1.0")
        connection.endheaders()
        started = time.monotonic()
        last_update = started

        while transferred < len(payload):
            end = min(transferred + CHUNK_BYTES, len(payload))
            connection.send(payload[transferred:end])
            transferred = end
            now = time.monotonic()
            if now - last_update >= 0.2:
                speed = (transferred - last_bytes) * 8 / (now - last_update) / 1_000_000
                emit(
                    "progress",
                    phase="upload",
                    mbps=speed,
                    progress=transferred / len(payload),
                    transferred=transferred,
                    total=len(payload),
                )
                last_update = now
                last_bytes = transferred

        response = connection.getresponse()
        response.read()
        if response.status < 200 or response.status >= 300:
            raise RuntimeError(f"Upload test server returned HTTP {response.status}.")
    finally:
        connection.close()

    duration = max(time.monotonic() - started, 0.001)
    return transferred * 8 / duration / 1_000_000


def main():
    emit("status", message="Testing download…")
    download_mbps = download_test()
    emit("result", phase="download", mbps=download_mbps)

    emit("status", message="Testing upload…")
    upload_mbps = upload_test()
    emit("result", phase="upload", mbps=upload_mbps)

    emit("done", downloadMbps=download_mbps, uploadMbps=upload_mbps)


try:
    main()
except Exception as error:
    emit("error", message=str(error) or error.__class__.__name__)
    sys.exit(1)

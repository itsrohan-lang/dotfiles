#!/usr/bin/env python3
"""Small provider-neutral CalDAV synchronizer for the Quickshell calendar."""
import base64
import datetime as dt
import json
import os
import sys
import urllib.request
import xml.etree.ElementTree as ET

ROOT = os.path.join(os.environ.get("XDG_CONFIG_HOME") or os.path.expanduser("~/.config"), "quickshell")
ACCOUNTS = os.path.join(ROOT, "calendar-accounts.json")
EVENTS = os.path.join(ROOT, "calendar-events.json")
LOCAL_EVENTS = os.path.join(ROOT, "calendar-local-events.json")


def read_json(path, fallback):
    try:
        with open(path) as f:
            return json.load(f)
    except (OSError, ValueError):
        return fallback


def write_json(path, value):
    os.makedirs(ROOT, exist_ok=True)
    with open(path, "w") as f:
        json.dump(value, f, indent=2)
    os.chmod(path, 0o600)


def request(url, username, password, method, body="", depth="1", content_type="application/xml; charset=utf-8"):
    data = body.encode() if body else None
    req = urllib.request.Request(url, data=data, method=method)
    req.add_header("Depth", depth)
    if body:
        req.add_header("Content-Type", content_type)
    token = base64.b64encode(f"{username}:{password}".encode()).decode()
    req.add_header("Authorization", f"Basic {token}")
    with urllib.request.urlopen(req, timeout=20) as response:
        return response.read()


def unfold(ics):
    return ics.replace("\r\n ", "").replace("\r\n\t", "").splitlines()


def parse_events(ics, account):
    result, current = [], None
    for line in unfold(ics):
        if line == "BEGIN:VEVENT":
            current = {}
        elif line == "END:VEVENT" and current is not None:
            if current.get("date") and current.get("summary"):
                current["account"] = account
                result.append(current)
            current = None
        elif current is not None and ":" in line:
            key, value = line.split(":", 1)
            key = key.split(";", 1)[0]
            if key == "SUMMARY":
                current["summary"] = value.replace("\\n", " ").replace("\\,", ",")
            elif key == "DTSTART":
                current["date"] = value[:8] if len(value) >= 8 else value
                if len(current["date"]) == 8:
                    current["date"] = (
                        current["date"][:4] + "-" + current["date"][4:6] + "-" + current["date"][6:]
                    )
    return result


def calendar_urls(account):
    # A calendar collection URL can be supplied directly. For account/home URLs,
    # discover calendar collections one level below it.
    url = account["url"].rstrip("/") + "/"
    body = """<?xml version="1.0" encoding="utf-8" ?>
<d:propfind xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:caldav">
  <d:prop><d:resourcetype><c:calendar/></d:resourcetype></d:prop>
</d:propfind>"""
    try:
        xml = request(url, account["username"], account["password"], "PROPFIND", body)
        root = ET.fromstring(xml)
        found = []
        for response in root.findall("{DAV:}response"):
            resource = response.find(".//{DAV:}resourcetype/{urn:ietf:params:xml:ns:caldav}calendar")
            href = response.find("{DAV:}href")
            if resource is not None and href is not None and href.text:
                found.append(urllib.request.urljoin(url, href.text))
        return found or [account["url"]]
    except Exception:
        return [account["url"]]


def sync_account(account):
    now = dt.datetime.now(dt.timezone.utc)
    later = now + dt.timedelta(days=180)
    body = f"""<?xml version="1.0" encoding="utf-8" ?>
<c:calendar-query xmlns:c="urn:ietf:params:xml:ns:caldav" xmlns:d="DAV:">
  <d:prop><d:getetag/><c:calendar-data/></d:prop>
  <c:filter><c:comp-filter name="VCALENDAR"><c:comp-filter name="VEVENT">
    <c:time-range start="{now.strftime("%Y%m%dT%H%M%SZ")}" end="{later.strftime("%Y%m%dT%H%M%SZ")}"/>
  </c:comp-filter></c:comp-filter></c:filter>
</c:calendar-query>"""
    events = []
    for url in calendar_urls(account):
        try:
            xml = request(url, account["username"], account["password"], "REPORT", body)
            root = ET.fromstring(xml)
            for item in root.findall(".//{urn:ietf:params:xml:ns:caldav}calendar-data"):
                events.extend(parse_events(item.text or "", account["name"]))
        except Exception:
            continue
    return events


def add_event(account, summary, date, start, end):
    uid = f"{dt.datetime.now().timestamp():.0f}-{os.getpid()}@quickshell"
    start_value = date.replace("-", "") + "T" + start.replace(":", "") + "00"
    end_value = date.replace("-", "") + "T" + end.replace(":", "") + "00"
    body = (
        "BEGIN:VCALENDAR\r\nVERSION:2.0\r\nPRODID:-//Quickshell//Calendar//EN\r\n"
        "BEGIN:VEVENT\r\nUID:" + uid + "\r\nDTSTAMP:"
        + dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        + "\r\nDTSTART:" + start_value + "\r\nDTEND:" + end_value
        + "\r\nSUMMARY:" + summary.replace("\\", "\\\\").replace("\n", " ").replace(",", "\\,")
        + "\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n"
    )
    calendar = calendar_urls(account)[0].rstrip("/") + "/" + uid + ".ics"
    request(calendar, account["username"], account["password"], "PUT", body, "0", "text/calendar; charset=utf-8")


def main():
    command = sys.argv[1] if len(sys.argv) > 1 else "events"
    accounts = read_json(ACCOUNTS, [])
    if command == "list":
        print(json.dumps([{"name": a["name"], "url": a["url"]} for a in accounts]))
    elif command == "add" and len(sys.argv) >= 6:
        name, url, username, password = sys.argv[2:6]
        accounts = [a for a in accounts if a["name"] != name]
        accounts.append({"name": name, "url": url, "username": username, "password": password})
        write_json(ACCOUNTS, accounts)
        print("Account saved")
    elif command == "remove" and len(sys.argv) >= 3:
        write_json(ACCOUNTS, [a for a in accounts if a["name"] != sys.argv[2]])
        print("Account removed")
    elif command == "sync":
        events = read_json(LOCAL_EVENTS, [])
        errors = []
        for account in accounts:
            try:
                events.extend(sync_account(account))
            except Exception as exc:
                errors.append(f"{account['name']}: {exc}")
        write_json(EVENTS, events)
        print(json.dumps({"events": len(events), "errors": errors}))
    elif command == "add-local-event" and len(sys.argv) >= 6:
        summary, date, start, end = sys.argv[2:6]
        event = {
            "id": f"{dt.datetime.now().timestamp():.0f}-{os.getpid()}",
            "summary": summary,
            "date": date,
            "start": start,
            "end": end,
            "account": "Local calendar",
        }
        local_events = read_json(LOCAL_EVENTS, [])
        local_events.append(event)
        write_json(LOCAL_EVENTS, local_events)
        write_json(EVENTS, read_json(EVENTS, []) + [event])
        print("Local event added")
    elif command == "delete-local-event" and len(sys.argv) >= 4:
        summary, date = sys.argv[2:4]
        local_events = read_json(LOCAL_EVENTS, [])
        removed = False
        remaining = []
        for event in local_events:
            if not removed and event.get("summary") == summary and event.get("date") == date:
                removed = True
                continue
            remaining.append(event)
        write_json(LOCAL_EVENTS, remaining)
        # Rebuild the combined cache after deleting the local event.
        remote_events = [
            event for event in read_json(EVENTS, [])
            if event.get("account") != "Local calendar"
        ]
        write_json(EVENTS, remote_events + remaining)
        print("Local event deleted" if removed else "Event not found")
    elif command == "add-event" and len(sys.argv) >= 7:
        name, summary, date, start, end = sys.argv[2:7]
        account = next((a for a in accounts if a["name"] == name), None)
        if not account:
            print("Account not found", file=sys.stderr)
            return 1
        add_event(account, summary, date, start, end)
        print("Event added")
    else:
        print(json.dumps(read_json(EVENTS, [])))


if __name__ == "__main__":
    main()

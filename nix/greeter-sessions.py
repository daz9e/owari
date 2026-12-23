"""Turn the installed Wayland session files into the JSON list the login screen reads.

Usage: greeter-sessions.py <wayland-sessions directory> <default session id>
"""

import configparser
import json
import re
import sys
from pathlib import Path


def unescape(value):
    escapes = {"s": " ", "n": "\n", "t": "\t", "r": "\r", "\\": "\\"}
    return re.sub(r"\\([sntr\\])", lambda m: escapes[m[1]], value)


def read_session(path):
    parser = configparser.RawConfigParser(strict=False, delimiters=("=",), comment_prefixes=("#",))
    parser.optionxform = str
    parser.read(path, encoding="utf-8")
    if not parser.has_section("Desktop Entry"):
        return None
    entry = parser["Desktop Entry"]
    if "Exec" not in entry or "true" in (entry.get("Hidden"), entry.get("NoDisplay")):
        return None
    # Field codes such as %U mean nothing here, %% is a literal percent sign
    command = re.sub(r"%(.)", lambda m: "%" if m[1] == "%" else "", unescape(entry["Exec"]))
    return {
        "id": path.stem,
        "name": unescape(entry.get("Name", path.stem)),
        "command": command.strip(),
        "desktop": ":".join(filter(None, entry.get("DesktopNames", "").split(";"))),
    }


directory, default = Path(sys.argv[1]), sys.argv[2]
sessions = [s for s in map(read_session, directory.glob("*.desktop")) if s]
sessions.sort(key=lambda s: (s["id"] != default, s["name"].lower(), s["id"]))

# Some desktops install the same session under two names
unique = {}
for session in sessions:
    unique.setdefault((session["command"], session["desktop"]), session)

if not unique:
    sys.exit("owari.greeter: no Wayland session found, see services.displayManager.sessionPackages")
json.dump(list(unique.values()), sys.stdout, indent=2)

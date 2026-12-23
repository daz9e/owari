#!/usr/bin/env python3
"""Extract niri keybinds (with hotkey-overlay-title descriptions) as JSON.

Used by the Quickshell cheatsheet. The niri config does not expose its
keybinds over IPC, so we parse the config directly: starting from config.kdl
and following `include` lines in order, so binds overridden in custom.kdl
(or any other included file) replace the defaults from binds.kdl.
"""
import json
import os
import shlex
import shutil
import sys


def strip_comments(text):
    out = []
    i = 0
    n = len(text)
    in_str = None
    raw = False
    line_comment = False
    block_comment = False
    while i < n:
        c = text[i]
        nxt = text[i + 1] if i + 1 < n else ""
        if line_comment:
            if c == "\n":
                line_comment = False
                out.append(c)
        elif block_comment:
            if c == "*" and nxt == "/":
                block_comment = False
                i += 1
        elif raw:
            if c == '"' and nxt == "#":
                # count trailing hashes
                j = i + 2
                hashes = 0
                while j < n and text[j] == "#":
                    hashes += 1
                    j += 1
                out.append(text[i:j])
                i = j - 1
                raw = False
            else:
                out.append(c)
        elif in_str:
            out.append(c)
            if c == "\\":
                if i + 1 < n:
                    out.append(text[i + 1])
                    i += 2
                    continue
            elif c == in_str:
                in_str = None
        else:
            if c == "/" and nxt == "/":
                line_comment = True
                i += 1
            elif c == "/" and nxt == "*":
                block_comment = True
                i += 1
            elif c == "r" and nxt == "#" and i + 2 < n and text[i + 2] == '"':
                raw = True
                out.append(c)
            elif c in "\"'":
                in_str = c
                out.append(c)
            else:
                out.append(c)
        i += 1
    return "".join(out)


def skip_string(text, i):
    """i is at a quote; return index after the closing quote."""
    quote = text[i]
    i += 1
    while i < len(text):
        if text[i] == "\\":
            i += 2
            continue
        if text[i] == quote:
            return i + 1
        i += 1
    return i


def find_matching_brace(text, open_idx):
    depth = 0
    i = open_idx
    while i < len(text):
        c = text[i]
        if c == '"':
            i = skip_string(text, i)
            continue
        if c == "/" and i + 1 < len(text) and text[i + 1] == "/":
            i = text.find("\n", i)
            if i == -1:
                return len(text)
            continue
        if c == "{":
            depth += 1
        elif c == "}":
            depth -= 1
            if depth == 0:
                return i
        i += 1
    return -1


def split_header(header):
    """Split a bind header into tokens, treating quoted strings as one."""
    tokens = []
    cur = []
    i = 0
    while i < len(header):
        c = header[i]
        if c in "\"'":
            start = i
            i = skip_string(header, i)
            if cur:
                cur.append(header[start:i])
            else:
                tokens.append(header[start:i])
            continue
        if c.isspace():
            if cur:
                tokens.append("".join(cur))
                cur = []
            i += 1
            continue
        cur.append(c)
        i += 1
    if cur:
        tokens.append("".join(cur))
    return tokens


def decode_string(tok):
    if len(tok) >= 2 and tok[0] == '"' and tok[-1] == '"':
        body = tok[1:-1]
        body = body.replace('\\"', '"').replace("\\\\", "\\").replace("\\n", "\n")
        return body
    if tok == "null":
        return None
    return tok


MOD_BITS = {
    "super": 64,
    "win": 64,
    "mod": 64,
    "ctrl": 4,
    "control": 4,
    "shift": 1,
    "alt": 8,
    "mod5": 128,
    "iso_level3_shift": 128,
}

KEY_ALIASES = {
    "mouseleft": "mouse:272",
    "mouseright": "mouse:273",
    "mousemiddle": "mouse:274",
    "mouseback": "mouse:275",
    "mouseforward": "mouse:276",
    "wheelscrollup": "mouse_up",
    "wheelscrolldown": "mouse_down",
    "pageup": "Page_Up",
    "pagedown": "Page_Down",
}


MOD_ALIASES = {
    "win": "super",
    "control": "ctrl",
    "mod5": "iso_level3_shift",
    "mod3": "iso_level5_shift",
}


def combo_identity(combo):
    """Normalize a bind combo the way niri compares them (modifier set + key, case-insensitive).

    Mod is kept distinct from Super/Alt: niri treats Mod+L and Super+L as different binds.
    """
    parts = [p.strip().lower() for p in combo.split("+")]
    key = parts[-1]
    mods = frozenset(MOD_ALIASES.get(m, m) for m in parts[:-1])
    return (mods, key)


def split_command(command):
    try:
        return shlex.split(command)
    except ValueError:
        return command.split()


def guess_app(argv):
    """Best-effort name of the program a spawn action opens, or "" if there is none."""
    while argv and ("=" in argv[0] or os.path.basename(argv[0]) in ("env", "exec", "setsid", "nohup")):
        argv = argv[1:]
    if not argv:
        return ""
    name = os.path.basename(argv[0])
    if name in ("sh", "bash", "fish", "zsh"):
        return guess_app(split_command(argv[2])) if len(argv) > 2 and argv[1] == "-c" else ""
    if name == "launch_first_available.sh":
        # Same choice as the script: the first candidate that is installed
        for candidate in argv[1:]:
            words = split_command(candidate.removeprefix("command -v "))
            if words and shutil.which(words[0]):
                return guess_app(words)
        return ""
    if name == "flatpak" and "run" in argv:
        return next((a for a in argv[argv.index("run") + 1:] if not a.startswith("-")), "")
    return "" if name.endswith(".sh") else name


def parse_action(block):
    """Return (action, args, app) for the action inside a bind block."""
    header, _, _ = read_node_header(block.strip(), 0)
    tokens = split_header(header)
    if not tokens:
        return "", [], ""
    args = [decode_string(t) for t in tokens[1:]]
    app = ""
    if tokens[0] == "spawn":
        app = guess_app(args)
    elif tokens[0] == "spawn-sh" and args:
        app = guess_app(split_command(args[0]))
    return tokens[0], args, app


def convert_bind(combo, description, block):
    parts = combo.split("+")
    if len(parts) == 0:
        return None
    key = parts[-1].strip()
    mods = parts[:-1]
    modmask = 0
    for m in mods:
        modmask |= MOD_BITS.get(m.strip().lower(), 0)
    key_display = KEY_ALIASES.get(key.lower(), key)
    action, args, app = parse_action(block)
    return {
        "key": key_display,
        "modmask": modmask,
        "description": description,
        "action": action,
        "args": args,
        "app": app,
    }


def parse_binds_body(body):
    """Yield (combo, description, action block) for every bind in a `binds {}` body.

    The description is "" for an untitled bind and None for one hidden with a null title.
    """
    i = 0
    n = len(body)
    while i < n:
        # skip whitespace
        while i < n and body[i].isspace():
            i += 1
        if i >= n:
            break
        # read header until top-level '{'
        start = i
        brace_idx = -1
        while i < n:
            c = body[i]
            if c == '"':
                i = skip_string(body, i)
                continue
            if c == "{":
                brace_idx = i
                break
            if c == "}":
                break
            i += 1
        if brace_idx == -1:
            # node without a block; skip line
            while i < n and body[i] != "\n":
                i += 1
            continue
        header = body[start:brace_idx].strip()
        end_idx = find_matching_brace(body, brace_idx)
        if end_idx == -1:
            break
        i = end_idx + 1
        if not header or header.startswith("/-"):  # KDL slashdash: node is commented out
            continue
        tokens = split_header(header)
        if not tokens:
            continue
        title = ""
        for tok in tokens[1:]:
            if tok.startswith("hotkey-overlay-title="):
                title = decode_string(tok.split("=", 1)[1])
        yield tokens[0], title, body[brace_idx + 1:end_idx]


def read_node_header(text, i):
    """Read a top-level node starting at i. Return (header, block_or_None, next_index)."""
    n = len(text)
    start = i
    while i < n:
        c = text[i]
        if c == '"':
            i = skip_string(text, i)
            continue
        if c == "{":
            close = find_matching_brace(text, i)
            if close == -1:
                return text[start:i].strip(), text[i + 1:], n
            return text[start:i].strip(), text[i + 1:close], close + 1
        if c in "\n;":
            return text[start:i].strip(), None, i + 1
        i += 1
    return text[start:i].strip(), None, n


def resolve_include(path, base_dir):
    if path.startswith("~/"):
        path = os.path.join(os.path.expanduser("~"), path[2:])
    return os.path.normpath(os.path.join(base_dir, path))


def collect_binds(path, merged, seen):
    """Walk a niri config file in order, following includes like niri does.

    Binds defined later override earlier binds with the same combo.
    """
    # Resolve includes relative to the path as given, not the symlink target:
    # home-manager links config.kdl into /nix/store while custom.kdl lives next to the link.
    path = os.path.abspath(path)
    real = os.path.realpath(path)
    if real in seen:
        return
    seen.add(real)
    try:
        text = open(path, encoding="utf-8").read()
    except OSError:
        return
    clean = strip_comments(text)
    base_dir = os.path.dirname(path)
    i = 0
    n = len(clean)
    while i < n:
        while i < n and (clean[i].isspace() or clean[i] == ";"):
            i += 1
        if i >= n:
            break
        header, block, i = read_node_header(clean, i)
        if not header or header.startswith("/-"):
            continue
        tokens = split_header(header)
        name = tokens[0]
        if name == "include":
            targets = [decode_string(t) for t in tokens[1:] if t.startswith('"')]
            if targets:
                collect_binds(resolve_include(targets[-1], base_dir), merged, seen)
        elif name == "binds" and block is not None:
            for combo, title, action in parse_binds_body(block):
                ident = combo_identity(combo)
                # Re-assigning keeps the original position, so overrides stay in their category order
                merged[ident] = convert_bind(combo, title, action) if title is not None else None


def main():
    paths = sys.argv[1:]
    if not paths:
        print(json.dumps([]))
        return
    merged = {}
    seen = set()
    for path in paths:
        collect_binds(path, merged, seen)
    print(json.dumps([b for b in merged.values() if b], ensure_ascii=False))


if __name__ == "__main__":
    main()

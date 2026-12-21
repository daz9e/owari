#!/usr/bin/env python3
"""Extract niri keybinds (with hotkey-overlay-title descriptions) as JSON.

Used by the Quickshell cheatsheet. The niri config does not expose its
keybinds over IPC, so we parse binds.kdl directly.
"""
import json
import re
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


def convert_bind(combo, description):
    parts = combo.split("+")
    if len(parts) == 0:
        return None
    key = parts[-1].strip()
    mods = parts[:-1]
    modmask = 0
    for m in mods:
        modmask |= MOD_BITS.get(m.strip().lower(), 0)
    key_display = KEY_ALIASES.get(key.lower(), key)
    return {"key": key_display, "modmask": modmask, "description": description}


def parse_binds(text):
    clean = strip_comments(text)
    m = re.search(r"\bbinds\s*\{", clean)
    if not m:
        return []
    open_idx = clean.find("{", m.start())
    close_idx = find_matching_brace(clean, open_idx)
    if close_idx == -1:
        return []
    body = clean[open_idx + 1:close_idx]
    binds = []
    i = 0
    n = len(body)
    while i < n:
        # skip whitespace
        while i < n and body[i].isspace():
            i += 1
        if i >= n:
            break
        # read header until top-level '{' or ';' or newline
        start = i
        depth = 0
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
        if not header:
            continue
        tokens = split_header(header)
        if len(tokens) < 2:
            continue
        combo = tokens[0]
        title = None
        title_found = False
        for tok in tokens[1:]:
            if tok.startswith("hotkey-overlay-title="):
                title = decode_string(tok.split("=", 1)[1])
                title_found = True
        if not title_found:
            continue
        if title is None or title == "":
            continue
        entry = convert_bind(combo, title)
        if entry:
            binds.append(entry)
    return binds


def main():
    path = sys.argv[1] if len(sys.argv) > 1 else None
    if path:
        try:
            text = open(path, encoding="utf-8").read()
        except OSError:
            text = ""
    else:
        text = sys.stdin.read()
    print(json.dumps(parse_binds(text), ensure_ascii=False))


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Watch one key on every keyboard, for push-to-talk.

    hotkey.py KEYCODE        (linux/input-event-codes.h, e.g. 100 = right Alt)

Compositors such as niri only bind key presses, so releases are read from
/dev/input (needs the `input` group). Prints one event per line:

    down     the key was pressed on its own
    combo    another key was pressed while holding it (e.g. AltGr + letter)
    up       the key was released

Only this key is ever reported; other keys are not logged or identified.
"""

import fcntl
import glob
import os
import selectors
import struct
import sys

EVENT = struct.Struct("llHHi")  # input_event: timeval, type, code, value
EV_KEY = 1
KEY_BYTES = 96  # KEY_CNT / 8
FIRST_BUTTON = 0x100  # mouse and gamepad buttons start here
RESCAN_SECONDS = 3.0


def has_key(fd: int, code: int) -> bool:
    bits = bytearray(KEY_BYTES)
    request = (2 << 30) | (KEY_BYTES << 16) | (ord("E") << 8) | (0x20 + EV_KEY)  # EVIOCGBIT
    try:
        fcntl.ioctl(fd, request, bits)
    except OSError:
        return False
    return bool(bits[code // 8] & (1 << (code % 8)))


def main() -> int:
    if len(sys.argv) != 2 or not sys.argv[1].isdigit() or not 0 < int(sys.argv[1]) < FIRST_BUTTON:
        print("usage: hotkey.py KEYCODE", file=sys.stderr)
        return 2
    code = int(sys.argv[1])
    selector = selectors.DefaultSelector()
    watched: dict[str, int] = {}  # path -> fd
    ignored: set[str] = set()
    holding: str | None = None

    def emit(event: str) -> None:
        print(event, flush=True)

    def rescan() -> bool:
        """Follow keyboards being plugged in. False if no device can be read at all."""
        paths = set(glob.glob("/dev/input/event*"))
        ignored.intersection_update(paths)
        readable = bool(watched or ignored)
        for path in paths - watched.keys() - ignored:
            try:
                fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
            except OSError:
                continue
            readable = True
            if has_key(fd, code):
                watched[path] = fd
                selector.register(fd, selectors.EVENT_READ, path)
            else:
                os.close(fd)
                ignored.add(path)
        return readable

    if not rescan():
        print("error cannot read /dev/input, is the user in the input group?", flush=True)
        return 1

    while True:
        events = selector.select(RESCAN_SECONDS)
        if not events:
            rescan()
        for key, _ in events:
            path = key.data
            try:
                data = os.read(key.fd, EVENT.size * 64)
            except BlockingIOError:
                continue
            except OSError:  # unplugged
                selector.unregister(key.fd)
                os.close(watched.pop(path))
                if holding == path:
                    holding = None
                    emit("up")
                continue
            for _, _, kind, event_code, value in EVENT.iter_unpack(data):
                if kind != EV_KEY or value == 2:  # autorepeat
                    continue
                if event_code == code:
                    if value == 1 and holding is None:
                        holding = path
                        emit("down")
                    elif value == 0 and holding == path:
                        holding = None
                        emit("up")
                elif value == 1 and holding is not None and event_code < FIRST_BUTTON:
                    emit("combo")


if __name__ == "__main__":
    try:
        sys.exit(main())
    except KeyboardInterrupt:
        sys.exit(0)

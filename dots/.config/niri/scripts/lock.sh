#!/usr/bin/env bash
qs -c owari ipc call lock activate >/dev/null 2>&1 && exit 0
exec swaylock -f -c 000000

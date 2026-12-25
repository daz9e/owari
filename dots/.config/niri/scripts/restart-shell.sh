#!/usr/bin/env bash
# Not pkill: on NixOS the process is called .quickshell-wrapped.
# One call stops one instance, so repeat until none is left (5 s at most).
for _ in {1..25}; do
    qs kill -c owari >/dev/null 2>&1 || break
    sleep 0.2
done
nohup qs -c owari >/dev/null 2>&1 &

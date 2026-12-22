#!/usr/bin/env bash
pkill -x qs 2>/dev/null || true
pkill -x quickshell 2>/dev/null || true
sleep 0.2
nohup qs -c owari >/dev/null 2>&1 &

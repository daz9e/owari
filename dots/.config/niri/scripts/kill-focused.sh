#!/usr/bin/env bash
pid=$(niri msg --json focused-window | jq -r '.pid // empty' 2>/dev/null)
[ -n "$pid" ] && kill -9 "$pid"

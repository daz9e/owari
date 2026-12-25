#!/usr/bin/env python3
"""Print the usage limits of AI subscriptions as JSON.

Supports Claude, Codex, OpenCode Go, GitHub Copilot, Z.AI, Kimi and Antigravity.
Reuses the logins that their own tools, OpenCode and pi already keep on disk.
Credentials are only ever read: an expired token is reported as such and left for
its own tool to renew, since refreshing it here could log that tool out.

Most of the endpoints are undocumented, so the answers are cached and a
"429 Too Many Requests" is respected across shell restarts. The cache holds no
credentials.
"""
import argparse
import base64
import json
import os
import shutil
import sqlite3
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timezone
from pathlib import Path

HOME = Path.home()
TIMEOUT = 15
DEFAULT_COOLDOWN = 5 * 60
MAX_COOLDOWN = 60 * 60
NO_PLAN_COOLDOWN = 60 * 60


def env_dir(name, default):
    value = os.environ.get(name)
    return Path(value) if value and os.path.isabs(value) else default


CACHE_PATH = env_dir("XDG_CACHE_HOME", HOME / ".cache") / "owari" / "ai-usage.json"
CLAUDE_DIR = env_dir("CLAUDE_CONFIG_DIR", HOME / ".claude")
CODEX_DIR = env_dir("CODEX_HOME", HOME / ".codex")
OPENCODE_DIR = env_dir("XDG_DATA_HOME", HOME / ".local/share") / "opencode"
PI_DIR = env_dir("PI_CODING_AGENT_DIR", HOME / ".pi/agent")
COPILOT_DIR = env_dir("XDG_CONFIG_HOME", HOME / ".config") / "github-copilot"
KIMI_DIR = env_dir("KIMI_CODE_HOME", HOME / ".kimi-code")


def as_dict(value):
    return value if isinstance(value, dict) else {}


def read_json(path):
    try:
        return as_dict(json.loads(path.read_text()))
    except (OSError, ValueError):
        return {}


# Credentials: each finder yields {source, token, expires (unix seconds or None), account}


def credential(source, token, expires_ms=None, account=None):
    if not isinstance(token, str) or not token.strip():
        return []
    expires = expires_ms / 1000 if isinstance(expires_ms, (int, float)) else None
    return [{"source": source, "token": token.strip(), "expires": expires, "account": account}]


def agent_oauth(source, path, key):
    """OAuth entry in the auth.json format shared by pi and OpenCode."""
    entry = as_dict(read_json(path).get(key))
    if entry.get("type") != "oauth":
        return []
    return credential(source, entry.get("access"), entry.get("expires"), entry.get("accountId"))


def agent_key(source, path, key):
    return credential(source, as_dict(read_json(path).get(key)).get("key"))


def jwt_expiry_ms(token):
    try:
        payload = token.split(".")[1]
        payload += "=" * (-len(payload) % 4)
        return json.loads(base64.urlsafe_b64decode(payload))["exp"] * 1000
    except (AttributeError, IndexError, KeyError, TypeError, ValueError):
        return None


def claude_credentials():
    login = as_dict(read_json(CLAUDE_DIR / ".credentials.json").get("claudeAiOauth"))
    return (
        credential("claude", login.get("accessToken"), login.get("expiresAt"))
        + agent_oauth("pi", PI_DIR / "auth.json", "anthropic")
        + agent_oauth("opencode", OPENCODE_DIR / "auth.json", "anthropic")
    )


def codex_credentials():
    tokens = as_dict(read_json(CODEX_DIR / "auth.json").get("tokens"))
    token = tokens.get("access_token")
    return (
        credential("codex", token, jwt_expiry_ms(token), tokens.get("account_id"))
        + agent_oauth("pi", PI_DIR / "auth.json", "openai-codex")
        + agent_oauth("opencode", OPENCODE_DIR / "auth.json", "openai")
    )


def opencode_db_credentials():
    """OpenCode 2 keeps its logins in a database instead of auth.json."""
    path = OPENCODE_DIR / "opencode.db"
    if not path.exists():
        return []
    try:
        db = sqlite3.connect(f"{path.as_uri()}?mode=ro", uri=True, timeout=1)
        try:
            rows = db.execute(
                "SELECT value FROM credential WHERE integration_id = 'opencode-go' "
                "AND active = 1 ORDER BY time_updated DESC"
            ).fetchall()
        finally:
            db.close()
    except sqlite3.Error:
        return []
    found = []
    for (raw,) in rows:
        try:
            value = as_dict(json.loads(raw))
        except (TypeError, ValueError):
            continue
        if value.get("type") == "oauth":
            found += credential("opencode", value.get("access"), value.get("expires"))
        else:
            found += credential("opencode", value.get("key"))
    return found


def opencode_go_credentials():
    return (
        agent_key("opencode", OPENCODE_DIR / "auth.json", "opencode-go")
        + opencode_db_credentials()
        + agent_key("pi", PI_DIR / "auth.json", "opencode-go")
    )


def copilot_credentials():
    """The usage endpoint takes the GitHub token of a Copilot login, which doesn't expire.

    GitHub CLI logins are left out: having one says nothing about using Copilot.
    """
    found = []
    for name in ("apps.json", "hosts.json"): # Copilot's editor plugins and CLI
        for host, entry in read_json(COPILOT_DIR / name).items():
            if host.split(":")[0] == "github.com":
                found += credential("copilot", as_dict(entry).get("oauth_token"))
    for source, path in (("pi", PI_DIR / "auth.json"), ("opencode", OPENCODE_DIR / "auth.json")):
        entry = as_dict(read_json(path).get("github-copilot"))
        if not entry.get("enterpriseUrl"): # Those tokens belong to another server
            # "access" is a short-lived token that only works for the models
            found += credential(source, entry.get("refresh"))
    return found


def zai_credentials():
    return (
        credential("environment", os.environ.get("ZAI_API_KEY"))
        + agent_key("opencode", OPENCODE_DIR / "auth.json", "zai-coding-plan")
        + agent_key("pi", PI_DIR / "auth.json", "zai")
    )


def kimi_credentials():
    login = read_json(KIMI_DIR / "credentials" / "kimi-code.json")
    expires = login.get("expires_at")
    found = credential("kimi", login.get("access_token"), expires * 1000 if isinstance(expires, (int, float)) else None)
    try:
        if (KIMI_DIR / "region").read_text().strip() == "global":
            for login in found:
                login["url"] = "https://api.kimi.ai/coding/v1/usages"
    except OSError:
        pass
    return (
        credential("environment", os.environ.get("KIMI_API_KEY"))
        + found
        + agent_oauth("pi", PI_DIR / "auth.json", "kimi-coding")
        + agent_key("pi", PI_DIR / "auth.json", "kimi-coding")
        + agent_key("opencode", OPENCODE_DIR / "auth.json", "kimi-for-coding")
    )


def antigravity_credentials():
    agy = shutil.which("agy")
    if not agy:
        return []
    try:
        status = subprocess.run([agy, "login", "--status"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=TIMEOUT)
    except (OSError, subprocess.SubprocessError):
        return []
    return credential("agy", agy) if status.returncode == 0 else []


# Responses: each parser returns a list of {kind, label, percent, resetsAt (unix seconds or None)}


def parse_time(value):
    if isinstance(value, (int, float)):
        return int(value)
    try:
        time = datetime.fromisoformat(value.replace("Z", "+00:00"))
        return int((time if time.tzinfo else time.replace(tzinfo=timezone.utc)).timestamp())
    except (AttributeError, ValueError):
        return None


def number(value):
    """Some providers send their numbers as strings."""
    if isinstance(value, bool):
        return None
    try:
        return float(value)
    except (TypeError, ValueError):
        return None


def window(kind, percent, resets_at, label=""):
    if isinstance(percent, bool) or not isinstance(percent, (int, float)):
        return []
    return [{
        "kind": kind,
        "label": label,
        "percent": max(0, min(100, percent)),
        "resetsAt": parse_time(resets_at),
    }]


def parse_claude(data):
    windows = []
    for kind, key in (("session", "five_hour"), ("weekly", "seven_day")):
        entry = as_dict(data.get(key))
        windows += window(kind, entry.get("utilization"), entry.get("resets_at"))
    # Weekly limits that only cover one model
    for entry in map(as_dict, data.get("limits") or []):
        name = as_dict(as_dict(entry.get("scope")).get("model")).get("display_name")
        if name:
            windows += window("weekly", entry.get("percent"), entry.get("resets_at"), str(name))
    return windows


def parse_codex(data):
    limits = [("", data.get("rate_limit"))]
    for extra in map(as_dict, data.get("additional_rate_limits") or []):
        limits.append((str(extra.get("limit_name") or ""), extra.get("rate_limit")))
    windows = []
    for label, limit in limits:
        for key in ("primary_window", "secondary_window"):
            entry = as_dict(as_dict(limit).get(key))
            # Told apart by length: some plans only have a weekly window, sent as the primary one
            seconds = entry.get("limit_window_seconds") or 0
            kind = "session" if seconds <= 86400 else "weekly" if seconds <= 8 * 86400 else "monthly"
            windows += window(kind, entry.get("used_percent"), entry.get("reset_at"), label)
    return windows


def parse_opencode_go(data):
    usage = as_dict(data.get("usage"))
    windows = []
    for kind, key in (("session", "rolling"), ("weekly", "weekly"), ("monthly", "monthly")):
        entry = as_dict(usage.get(key))
        windows += window(kind, entry.get("percent"), entry.get("resetsAt"))
    return windows


def parse_copilot(data):
    quotas = as_dict(data.get("quota_snapshots"))
    resets_at = data.get("quota_reset_date_utc") or data.get("quota_reset_date")
    windows = []
    for key, label in (("premium_interactions", "Premium"), ("chat", "Chat"), ("completions", "Completions")):
        quota = as_dict(quotas.get(key))
        # An entitlement of 0 means that the plan doesn't include it, not that it is used up
        if quota.get("unlimited") or number(quota.get("entitlement")) == 0:
            continue
        remaining = number(quota.get("percent_remaining"))
        if remaining is not None:
            windows += window("monthly", 100 - remaining, resets_at, label)
    return windows


def parse_zai(data):
    # Failures come as a 200 without data
    windows = []
    for limit in map(as_dict, as_dict(data.get("data")).get("limits") or []):
        resets_at = number(limit.get("nextResetTime"))
        resets_at = resets_at / 1000 if resets_at else None
        if limit.get("type") in ("TOKENS_LIMIT", "CREDIT_LIMIT"):
            kind = {3: "session", 6: "weekly"}.get(limit.get("unit"))
            if kind:
                windows += window(kind, number(limit.get("percentage")), resets_at)
        elif limit.get("type") == "TIME_LIMIT":
            windows += window("monthly", number(limit.get("percentage")), resets_at, "MCP")
    return windows


def parse_kimi(data):
    def block(kind, entry):
        limit, used, remaining = (number(entry.get(key)) for key in ("limit", "used", "remaining"))
        if used is None and limit is not None and remaining is not None:
            used = limit - remaining
        if not limit or used is None:
            return []
        resets_at = entry.get("resetTime") or entry.get("resetAt") or entry.get("reset_at") or entry.get("reset_time")
        return window(kind, used / limit * 100, resets_at)

    windows = []
    for limit in map(as_dict, data.get("limits") or []):
        length = as_dict(limit.get("window"))
        unit = str(length.get("timeUnit") or length.get("time_unit")).removeprefix("TIME_UNIT_").rstrip("S")
        if (length.get("duration"), unit) in ((300, "MINUTE"), (5, "HOUR")):
            windows += block("session", as_dict(limit.get("detail")))
    if data.get("usage"):
        windows += block("weekly", as_dict(data["usage"]))
    else: # Newer accounts have a monthly limit instead of a weekly one
        month = as_dict(as_dict(data.get("usages")).get("limit_month_total"))
        ratio = number(month.get("used_ratio"))
        if ratio is not None:
            windows += window("monthly", ratio * 100, month.get("reset_time") or month.get("resetTime"))
    return windows


def fetch_antigravity(_, login):
    result = subprocess.run([login["token"], "usage", "--json"], capture_output=True, text=True, timeout=TIMEOUT)
    if result.returncode != 0:
        raise OSError(result.stderr.strip() or f"agy exited with {result.returncode}")
    data = as_dict(json.loads(result.stdout))
    if data.get("status") != "SUCCESS":
        raise ValueError("agy usage failed")
    return data


def parse_antigravity(data):
    groups = [as_dict(g) for g in as_dict(as_dict(data.get("command")).get("data")).get("groups") or []]
    gemini = [g for g in groups if "gemini" in str(g.get("name") or "").lower()]
    order = {"5h": 0, "weekly": 1, "monthly": 2}
    windows = []
    for group in gemini or groups[:1]:
        buckets = sorted(map(as_dict, group.get("buckets") or []), key=lambda b: order.get(b.get("window"), 3))
        for bucket in buckets:
            raw_window = bucket.get("window")
            kind = {"5h": "session", "weekly": "weekly", "monthly": "monthly"}.get(raw_window, raw_window)
            remaining = number(bucket.get("remaining_fraction"))
            if isinstance(kind, str) and kind and remaining is not None:
                windows += window(kind, (1 - remaining) * 100, bucket.get("reset_time"))
    return windows


PROVIDERS = [
    {
        "id": "claude",
        "name": "Claude",
        "url": "https://api.anthropic.com/api/oauth/usage",
        "headers": {"anthropic-beta": "oauth-2025-04-20"},
        "credentials": claude_credentials,
        "parse": parse_claude,
    },
    {
        "id": "codex",
        "name": "Codex",
        "url": "https://chatgpt.com/backend-api/wham/usage",
        "headers": {},
        "credentials": codex_credentials,
        "parse": parse_codex,
    },
    {
        "id": "opencode-go",
        "name": "OpenCode Go",
        "url": "https://opencode.ai/zen/go/v1/usage",
        "headers": {},
        "credentials": opencode_go_credentials,
        "parse": parse_opencode_go,
    },
    {
        "id": "copilot",
        "name": "GitHub Copilot",
        "url": "https://api.github.com/copilot_internal/user",
        "headers": { # Only answers to editors
            "User-Agent": "GitHubCopilotChat/0.35.0",
            "Editor-Version": "vscode/1.107.0",
            "Editor-Plugin-Version": "copilot-chat/0.35.0",
        },
        "scheme": "token ",
        "credentials": copilot_credentials,
        "parse": parse_copilot,
    },
    {
        "id": "zai",
        "name": "Z.AI",
        "url": "https://api.z.ai/api/monitor/usage/quota/limit",
        "headers": {},
        "scheme": "", # Refuses the usual "Bearer"
        "credentials": zai_credentials,
        "parse": parse_zai,
    },
    {
        "id": "kimi",
        "name": "Kimi",
        "url": "https://api.kimi.com/coding/v1/usages",
        "headers": {},
        "credentials": kimi_credentials,
        "parse": parse_kimi,
    },
    {
        "id": "antigravity",
        "name": "Antigravity",
        "credentials": antigravity_credentials,
        "fetch": fetch_antigravity,
        "parse": parse_antigravity,
    },
]


class NoRedirect(urllib.request.HTTPRedirectHandler):
    """urllib would send the token along to wherever a redirect points."""

    def redirect_request(self, *args):
        return None


OPENER = urllib.request.build_opener(NoRedirect)


def request(provider, login):
    headers = {
        "Authorization": provider.get("scheme", "Bearer ") + login["token"],
        "Accept": "application/json",
        "User-Agent": "owari-shell",
        **provider["headers"],
    }
    if provider["id"] == "codex" and login["account"]:
        headers["ChatGPT-Account-Id"] = login["account"]
    with OPENER.open(urllib.request.Request(login.get("url", provider["url"]), headers=headers), timeout=TIMEOUT) as response:
        return as_dict(json.load(response))


def cooldown(error):
    try:
        seconds = int(error.headers.get("Retry-After"))
    except (TypeError, ValueError):
        seconds = DEFAULT_COOLDOWN
    return max(60, min(MAX_COOLDOWN, seconds))


def update(provider, cached, max_age):
    """Returns the new cache entry, or None when there is no login for this provider."""
    logins = provider["credentials"]()
    if not logins:
        return None
    now = time.time()
    if cached.get("source") not in [login["source"] for login in logins]:
        cached = {}
    if cached.get("retryAt", 0) > now:
        return cached
    if not cached.get("error") and 0 <= now - cached.get("fetchedAt", 0) < max_age:
        return cached

    entry = {"source": logins[0]["source"], "windows": [], "fetchedAt": 0, **cached, "retryAt": 0}
    entry["error"] = "expired"
    for login in logins:
        if login["expires"] and login["expires"] <= now:
            continue
        try:
            windows = provider["parse"](provider.get("fetch", request)(provider, login))
        except urllib.error.HTTPError as error:
            if error.code in (401, 403):
                entry["error"] = "expired"
                continue
            if error.code == 429:
                entry["error"] = "rateLimited"
                entry["retryAt"] = now + cooldown(error)
            else:
                entry["error"] = "unavailable"
            return entry
        except (OSError, subprocess.SubprocessError, ValueError, TypeError, AttributeError):
            entry["error"] = "unavailable"
            return entry
        if not windows:
            if entry["windows"]:
                entry["error"] = "unavailable"
            else:
                # Probably a login without a subscription, such as a pay-as-you-go key
                entry["error"] = "noPlan"
                entry["retryAt"] = now + NO_PLAN_COOLDOWN
            return entry
        return {"source": login["source"], "windows": windows, "fetchedAt": now, "retryAt": 0, "error": ""}
    return entry


def write_cache(entries):
    try:
        CACHE_PATH.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.NamedTemporaryFile("w", dir=CACHE_PATH.parent, delete=False) as file:
            json.dump(entries, file)
        os.replace(file.name, CACHE_PATH)
    except OSError as error:
        print(f"Could not write {CACHE_PATH}: {error}", file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--max-age", type=int, default=60, help="reuse answers younger than this many seconds")
    args = parser.parse_args()

    cache = read_json(CACHE_PATH)
    with ThreadPoolExecutor() as pool:
        results = list(pool.map(lambda p: update(p, as_dict(cache.get(p["id"])), args.max_age), PROVIDERS))
    entries = {p["id"]: entry for p, entry in zip(PROVIDERS, results) if entry}
    write_cache(entries)

    now = time.time()
    output = []
    for provider in PROVIDERS:
        entry = entries.get(provider["id"])
        if entry and entry["error"] != "noPlan":
            output.append({
                "id": provider["id"],
                "name": provider["name"],
                "error": entry["error"],
                # An old reading says nothing about a window that has started over since
                "windows": [w for w in entry["windows"] if not w["resetsAt"] or w["resetsAt"] > now],
            })
    print(json.dumps(output))


if __name__ == "__main__":
    main()

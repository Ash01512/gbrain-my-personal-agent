#!/usr/bin/env bash
# One-command setup for the Jungle Scout MCP integration.
#
# Runs the whole machine-side process end to end: check prerequisites,
# register the server, verify it connects, list the tools it exposes. Safe to
# run repeatedly -- every stage is idempotent, which is what lets the
# SessionStart hook call this on every session start.
#
# Exit codes:
#   0  fully set up and connected
#   2  waiting on a human (missing credential, or a host not on the allowlist)
#   1  something is genuinely broken

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SERVER_NAME="${JUNGLE_SCOUT_MCP_NAME:-jungle-scout}"
QUIET="${JS_SETUP_QUIET:-0}"

say()  { [ "$QUIET" = "1" ] || printf '\033[1m==>\033[0m %s\n' "$1"; }
warn() { printf '\033[33m WARN\033[0m %s\n' "$1" >&2; }
die()  { printf '\033[31m FAIL\033[0m %s\n' "$1" >&2; exit 1; }

# Load a local .env if present, so a developer can work without exporting
# anything by hand. Environment variables that are already set win, because
# in a remote session those come from the environment settings and are
# authoritative.
if [ -f "$HERE/.env" ]; then
  say "loading .env"
  while IFS= read -r line; do
    case "$line" in ''|'#'*) continue ;; esac
    key="${line%%=*}"
    [ -z "$key" ] && continue
    # Only fill in variables that are not already set.
    if [ -z "${!key:-}" ]; then export "$line"; fi
  done < "$HERE/.env"
fi

command -v claude >/dev/null 2>&1 || die "claude CLI not found on PATH"

# --- Gate: is a human still owed something? -------------------------------
# Checked before registering, so the failure message names the real cause
# instead of a confusing downstream connection error.

BLOCKED=0

if [ -z "${JUNGLE_SCOUT_MCP_URL:-}" ]; then
  warn "JUNGLE_SCOUT_MCP_URL is not set"
  BLOCKED=1
else
  # Probe the host the URL actually names rather than a hardcoded list, so a
  # self-hosted or non-Composio endpoint is checked correctly too.
  host="${JUNGLE_SCOUT_MCP_URL#*://}"
  host="${host%%/*}"
  host="${host%%:*}"
  case "$host" in
    127.0.0.1|localhost)
      say "endpoint is local; skipping egress probe"
      ;;
    *)
      code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 20 "https://$host/" 2>/dev/null)
      if [ -z "$code" ] || [ "$code" = "000" ]; then
        warn "$host is not reachable (egress policy)"
        BLOCKED=1
      fi
      ;;
  esac
fi

if [ "$BLOCKED" = "1" ]; then
  printf '\n'
  warn "setup is waiting on a human. Run ./scripts/preflight.sh for the checklist."
  exit 2
fi

# --- Everything below is fully automatic ----------------------------------

say "registering '$SERVER_NAME'"
"$HERE/scripts/register-mcp.sh" || die "registration failed"

say "verifying connection"
"$HERE/scripts/verify.sh" || die "server registered but not connecting"

say "listing exposed tools"
"$HERE/scripts/smoke-test.sh" || warn "tool listing failed; the server is connected but may expose nothing"

printf '\n\033[32mJungle Scout MCP is set up.\033[0m Its tools load in your next session.\n'

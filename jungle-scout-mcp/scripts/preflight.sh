#!/usr/bin/env bash
# Preflight for the Jungle Scout MCP integration.
#
# Checks the three things that must be true before the MCP server can be
# registered, and reports each as PASS/FAIL with the exact remedy. Never
# exits non-zero for a missing prerequisite -- this is a report, not a gate.
# Exit 1 is reserved for the script itself failing.

set -uo pipefail

PASS=0
FAIL=0

ok()   { printf '  \033[32mPASS\033[0m  %s\n' "$1"; PASS=$((PASS+1)); }
bad()  { printf '  \033[31mFAIL\033[0m  %s\n' "$1"; FAIL=$((FAIL+1)); }
info() { printf '        %s\n' "$1"; }

# Hosts the integration talks to at runtime. mcp.composio.dev serves the
# hosted MCP endpoint; backend.composio.dev is the API the endpoint proxies
# to. Both must be reachable or every tool call fails.
HOSTS="mcp.composio.dev backend.composio.dev composio.dev"

printf '\n\033[1mJungle Scout MCP -- preflight\033[0m\n\n'

printf '\033[1mStep 1: network egress\033[0m\n'
for h in $HOSTS; do
  code=$(curl -sS -o /dev/null -w '%{http_code}' --max-time 20 "https://$h/" 2>/dev/null)
  if [ -n "$code" ] && [ "$code" != "000" ]; then
    ok "$h reachable (HTTP $code)"
  else
    bad "$h unreachable"
  fi
done
if [ "$FAIL" -gt 0 ]; then
  info 'A 403 CONNECT tunnel failure means the host is not on this'
  info 'environment network allowlist. Add the hosts above in the'
  info 'Claude Code environment settings, then re-run this script.'
  info 'https://code.claude.com/docs/en/claude-code-on-the-web'
fi

printf '\n\033[1mStep 2 and 3: credentials\033[0m\n'
if [ -n "${JUNGLE_SCOUT_MCP_URL:-}" ]; then
  case "$JUNGLE_SCOUT_MCP_URL" in
    https://*) ok 'JUNGLE_SCOUT_MCP_URL is set' ;;
    *)         bad 'JUNGLE_SCOUT_MCP_URL is set but is not an https:// URL' ;;
  esac
else
  bad 'JUNGLE_SCOUT_MCP_URL is not set'
  info 'Copy the hosted MCP URL for your Jungle Scout server from the'
  info 'Composio dashboard and set it as an environment variable.'
fi

if [ -n "${COMPOSIO_API_KEY:-}" ]; then
  ok 'COMPOSIO_API_KEY is set'
else
  info 'COMPOSIO_API_KEY is not set (only needed if your MCP URL is not'
  info 'already scoped to an authenticated connected account)'
fi

printf '\n\033[1mStep 4: tooling\033[0m\n'
if command -v claude >/dev/null 2>&1; then
  ok "claude CLI present ($(command -v claude))"
else
  bad 'claude CLI not found on PATH'
fi

printf '\n'
if [ "$FAIL" -eq 0 ]; then
  printf '\033[32mAll %d checks passed.\033[0m Run scripts/register-mcp.sh\n\n' "$PASS"
else
  printf '\033[31m%d check(s) failed\033[0m, %d passed. Fix the above, then re-run.\n\n' "$FAIL" "$PASS"
fi

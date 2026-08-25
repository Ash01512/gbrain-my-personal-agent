#!/usr/bin/env bash
# Confirm the Jungle Scout MCP server is registered and actually connects.
#
# `claude mcp list` pings each configured server, so a Connected line here
# means the transport, the URL and the credentials all work -- not merely
# that a config entry exists.

set -uo pipefail

SERVER_NAME="${JUNGLE_SCOUT_MCP_NAME:-jungle-scout}"

if ! command -v claude >/dev/null 2>&1; then
  echo "[verify] claude CLI not found on PATH." >&2
  exit 1
fi

echo "[verify] configured MCP servers:"
output=$(claude mcp list 2>&1)
echo "$output" | sed 's/^/  /'

line=$(echo "$output" | grep -i "$SERVER_NAME" || true)

if [ -z "$line" ]; then
  echo "[verify] FAIL: '$SERVER_NAME' is not registered. Run scripts/register-mcp.sh" >&2
  exit 1
fi

# Match on the CLI's own health verdict rather than assuming presence is health.
if echo "$line" | grep -qi 'connected\|✓'; then
  echo "[verify] PASS: '$SERVER_NAME' is registered and connected."
  echo "[verify] Start a new Claude Code session for its tools to load."
  exit 0
fi

echo "[verify] FAIL: '$SERVER_NAME' is registered but not connecting." >&2
echo "[verify] Usual causes: host blocked by egress policy (run" >&2
echo "[verify] scripts/preflight.sh), stale URL, or an expired API key." >&2
exit 1

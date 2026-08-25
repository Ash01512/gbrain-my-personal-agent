#!/usr/bin/env bash
# List the tools the Jungle Scout MCP server actually exposes.
#
# verify.sh proves the transport works. This proves the server is useful: one
# that connects but advertises no tools is a misconfigured toolkit on the
# Composio side, and that failure is invisible to a health check.
#
# This speaks JSON-RPC to the endpoint directly rather than parsing CLI
# output, because `claude mcp get` does not report tool inventory.

set -uo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -z "${JUNGLE_SCOUT_MCP_URL:-}" ] && [ -f "$HERE/.env" ]; then
  # shellcheck disable=SC1091
  set -a; . "$HERE/.env"; set +a
fi

if [ -z "${JUNGLE_SCOUT_MCP_URL:-}" ]; then
  echo "[smoke] JUNGLE_SCOUT_MCP_URL is not set" >&2
  exit 1
fi

exec python3 "$HERE/scripts/list_tools.py"

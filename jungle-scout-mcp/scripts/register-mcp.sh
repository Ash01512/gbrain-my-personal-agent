#!/usr/bin/env bash
# Register the Jungle Scout MCP server with Claude Code.
#
# Idempotent: re-registers cleanly on every run, which is what the container
# needs since $HOME is rebuilt each session and the registration lives there.
#
# The server URL is read from the environment rather than committed, because
# a Composio hosted MCP URL embeds a server ID that authorizes access to the
# connected Jungle Scout account. It is a credential.

set -uo pipefail

SERVER_NAME="${JUNGLE_SCOUT_MCP_NAME:-jungle-scout}"

if [ -z "${JUNGLE_SCOUT_MCP_URL:-}" ]; then
  echo "[register-mcp] JUNGLE_SCOUT_MCP_URL is not set; nothing to register." >&2
  echo "[register-mcp] Run scripts/preflight.sh for the full checklist." >&2
  exit 1
fi

if ! command -v claude >/dev/null 2>&1; then
  echo "[register-mcp] claude CLI not found on PATH." >&2
  exit 1
fi

# Drop any previous registration so a changed URL actually takes effect.
# A missing server is not an error here, so the failure is swallowed.
claude mcp remove "$SERVER_NAME" >/dev/null 2>&1 || true

args=(mcp add --transport http "$SERVER_NAME" "$JUNGLE_SCOUT_MCP_URL")

# Composio accepts the API key as a bearer token. Only send one when the key
# is present -- a URL already scoped to a connected account needs no header,
# and an empty Authorization header is rejected outright.
if [ -n "${COMPOSIO_API_KEY:-}" ]; then
  args+=(--header "Authorization: Bearer ${COMPOSIO_API_KEY}")
fi

if claude "${args[@]}"; then
  echo "[register-mcp] registered '$SERVER_NAME'"
else
  echo "[register-mcp] registration failed" >&2
  exit 1
fi

#!/usr/bin/env bash
# SessionStart hook: bring the Jungle Scout MCP integration up, every session.
#
# Claude Code on the web rebuilds $HOME each session and `claude mcp add`
# writes there, so the registration does not survive. This re-runs the full
# setup on every start, which is why setup.sh has to stay idempotent.
#
# Never fatal. A missing credential or a blocked host degrades to a warning:
# a session without the Jungle Scout tools is still a usable session, and a
# hook that exits non-zero blocks startup entirely.

set -uo pipefail

say() { echo "[jungle-scout] $*"; }

# Local machines manage their own MCP registrations; only the ephemeral
# remote container needs re-applying on every start.
if [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]; then
  say "not a remote session; leaving MCP config alone"
  exit 0
fi

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

JS_SETUP_QUIET=1 "$REPO_DIR/setup.sh"
case "$?" in
  0) say "MCP server registered and connected" ;;
  2) say "waiting on setup; run ./setup.sh for the checklist" ;;
  *) say "WARN: setup failed; Jungle Scout tools will be unavailable" ;;
esac

exit 0

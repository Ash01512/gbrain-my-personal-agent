# Setup

Four steps. Steps 1 to 3 need a human -- they touch a settings UI, a browser
login, and a secret. Step 4 is automated and already done in this repo.

## 1. Allow the Composio hosts (environment settings)

A Claude Code web container routes all outbound HTTPS through a policy proxy.
Anything not on the allowlist fails with `CONNECT tunnel failed, response 403`
before a single byte leaves. Confirmed blocked:

| Host | Purpose |
| --- | --- |
| `mcp.composio.dev` | hosted MCP endpoint |
| `backend.composio.dev` | API the endpoint proxies to |
| `composio.dev` | dashboard and docs |

Add all three under the environment's network settings:
https://code.claude.com/docs/en/claude-code-on-the-web

Re-run `./scripts/preflight.sh` afterwards -- step 1 should go green.

## 2. Get the Jungle Scout MCP URL (browser)

In the Composio dashboard, connect the Jungle Scout toolkit and create an MCP
server for it, then copy the hosted MCP URL it issues.

This step cannot be automated from here. It is an interactive OAuth flow, and
a headless container has no browser to complete the callback in. It is also
what replaces `composio login` from Composio's CLI instructions -- the URL is
the credential, so the CLI never needs to hold a session.

## 3. Set the environment variables

Set these in the Claude Code environment settings (not in a committed file):

- `JUNGLE_SCOUT_MCP_URL` -- the URL from step 2, required
- `COMPOSIO_API_KEY` -- only if the URL is not already scoped to a connected
  account, in which case `register-mcp.sh` sends it as a bearer token

`.env.example` documents the same variables for local use.

## 4. Register the server (automated)

Already wired, and nothing here needs doing by hand.

`.claude/hooks/session-start.sh` runs on SessionStart and calls `./setup.sh`,
which registers the server, verifies it connects, and lists its tools. Every
stage is idempotent, so re-running it is always safe -- which is what lets the
hook run it on every single session start.

The hook re-runs each session because `claude mcp add` writes to `$HOME` and
the web container rebuilds `$HOME` each time. It skips on local machines
(`CLAUDE_CODE_REMOTE` is unset there) and warns rather than failing when a
credential is missing, so a broken Composio setup never blocks startup.

To run it by hand:

```bash
./setup.sh
```

Exit codes: `0` set up and connected, `2` waiting on a human (steps 1 to 3),
`1` genuinely broken.

MCP tools load at session start, so the Jungle Scout tools appear in the
**next** session after a successful first registration.

## Troubleshooting

| Symptom | Cause |
| --- | --- |
| `403` in preflight | host missing from the allowlist (step 1) |
| `JUNGLE_SCOUT_MCP_URL is not set` | step 3 not done, or set in the wrong environment |
| registered but not connecting | stale URL, revoked key, or the allowlist was reverted |
| tools absent in a session that registered fine | registration lands mid-session; start a new one |

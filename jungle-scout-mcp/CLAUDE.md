# jungle-scout-mcp

Wires the Jungle Scout MCP server into Claude Code and keeps that wiring alive
across ephemeral web containers. This repo holds no Amazon or Jungle Scout
data -- it is the plumbing, and nothing else.

Deliberately separate from `gbrain-my-personal-agent`: that project is a job
tracker, this one is Amazon product research. They share no data and no
lifecycle, so a failed Composio credential here must not affect a job-search
session there.

## Layout

- `.claude/skills/amazon-product-research/` -- the research workflow itself
- `setup.sh` -- the whole setup process, idempotent, run by the hook
- `scripts/preflight.sh` -- checks egress and credentials, reports what is missing
- `scripts/register-mcp.sh` -- registers the MCP server (idempotent)
- `scripts/verify.sh` -- confirms the server is registered and connecting
- `.claude/hooks/session-start.sh` -- re-applies the registration each session
- `docs/setup.md` -- the four setup steps and which are user-side

## How the registration survives a rebuilt container

`claude mcp add` writes to `$HOME`, which Claude Code on the web rebuilds every
session. The SessionStart hook re-runs the registration from environment
variables on every start, so the tools are present without anyone re-running
setup by hand.

This means the credentials must live in the environment's variables, not in
this repo. `JUNGLE_SCOUT_MCP_URL` embeds a Composio server ID that grants
access to the connected account -- it is a secret, and `.gitignore` keeps
`.env` out of git.

## Network requirement

Composio hosts are not reachable by default from a Claude Code web container:
the egress proxy returns a 403 CONNECT failure for anything not on the
environment's allowlist. `mcp.composio.dev`, `backend.composio.dev` and
`composio.dev` all have to be added there before any tool call works. This is
an environment setting, not something the repo can configure.

Verified blocked as of the last preflight run: all three Composio hosts, plus
`api.junglescout.com` and `developer.junglescout.com` -- so a direct Jungle
Scout API wrapper would need the same allowlist change and buys nothing.

## Why the CLI install is skipped

Composio's documented setup is `curl -fsSL https://composio.dev/install | sh`
followed by `composio login`. Both fail here: the install host is blocked, and
`composio login` opens a browser for OAuth that a headless container has no
way to complete. Registering the hosted MCP URL directly reaches the same
endpoint without either step.

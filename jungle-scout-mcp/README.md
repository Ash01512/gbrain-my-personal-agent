# jungle-scout-mcp

Connects the Jungle Scout MCP server to Claude Code and keeps it connected
across ephemeral web containers.

A standalone project, kept apart from `gbrain-my-personal-agent`: different
domain (Amazon product research vs. job tracking), different credentials,
independent failure. It shares no code, config or data with that project.

> **Staged, not merged.** This lives in a subdirectory of the
> `gbrain-my-personal-agent` repo only because the GitHub app in the session
> that built it could not create repositories (`403 Resource not accessible by
> integration`). It is self-contained. To promote it to its own repo once one
> exists:
>
> ```bash
> git subtree split --prefix=jungle-scout-mcp -b jungle-scout-mcp-only
> git push git@github.com:<you>/jungle-scout-mcp.git jungle-scout-mcp-only:main
> ```
>
> The SessionStart hook in `.claude/` activates when this directory is opened
> as its own project root, so it stays dormant in the parent repo and cannot
> affect a job-tracker session.

## Quick start

```bash
./setup.sh
```

That is the whole process. It checks prerequisites, registers the server,
verifies it connects, and lists the tools it exposes. It is idempotent, so
the SessionStart hook runs it on every session start and the integration
re-establishes itself without anyone touching it.

Exit codes: `0` set up and connected, `2` waiting on a human, `1` broken.

## Using it for product research

Once connected, ask in plain language:

> "Should I sell collapsible dog bowls on Amazon?"
> "How competitive is the yoga mat niche?"
> "Compare bamboo cutting boards vs. acacia."

The `amazon-product-research` skill in `.claude/skills/` picks these up and
runs a five-phase workflow — demand, competition, economics, keywords, verdict
— against whatever Jungle Scout tools the server exposes. It works for any
product, ASIN, niche or category; nothing is hardcoded to a catalogue.

It discovers the available tools at runtime rather than assuming names, since
those vary by Composio toolkit version and Jungle Scout plan. If a phase's
tool is missing it says so instead of estimating, so no figure in a report is
invented.

## What still needs a person, once

Three things cannot be done from inside a container, and `setup.sh` exits `2`
naming whichever is missing:

1. **Allowlist the Composio hosts** — `mcp.composio.dev`,
   `backend.composio.dev`, `composio.dev`. A Claude Code web container routes
   outbound HTTPS through a policy proxy; anything not allowlisted fails with
   `CONNECT tunnel failed, response 403`. This is an environment setting.
2. **Create the MCP server** in the Composio dashboard and copy its hosted
   URL. Interactive OAuth — it needs a browser.
3. **Set `JUNGLE_SCOUT_MCP_URL`** to that URL in the environment variables.

After that, everything is automatic and stays automatic.

## Layout

| Path | Purpose |
| --- | --- |
| `setup.sh` | the whole process, idempotent |
| `scripts/preflight.sh` | per-prerequisite PASS/FAIL with remedies |
| `scripts/register-mcp.sh` | registers the server |
| `scripts/verify.sh` | confirms the CLI reports it connected |
| `scripts/smoke-test.sh` | lists the tools the server actually exposes |
| `scripts/list_tools.py` | JSON-RPC handshake behind the smoke test |
| `.claude/hooks/session-start.sh` | runs `setup.sh` each session |

## Why it re-runs every session

`claude mcp add` writes to `$HOME`, which Claude Code on the web rebuilds each
session. The hook re-applies the registration on every start, so the tools are
simply present.

That is also why the credential must live in the environment's variables
rather than this repo. The MCP URL embeds a Composio server ID authorizing
access to the connected Jungle Scout account — it is a secret. `.gitignore`
keeps `.env` out of git.

## Why Composio's CLI is skipped

Their documented setup is `curl -fsSL https://composio.dev/install | sh` then
`composio login`. Both fail here: the install host is blocked by egress
policy, and the login needs a browser the container does not have. Registering
the hosted MCP URL directly reaches the same endpoint without either step, and
leaves no CLI session to expire.

See `docs/setup.md` for the full walkthrough and troubleshooting.

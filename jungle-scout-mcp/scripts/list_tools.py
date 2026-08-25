#!/usr/bin/env python3
"""Ask the Jungle Scout MCP endpoint what tools it exposes.

Performs the MCP handshake (initialize, then tools/list) over streamable
HTTP. Written against the transport rather than the Claude CLI because the
CLI reports connection health but not tool inventory -- and a server that
connects while exposing nothing is the failure mode worth catching.
"""
import json
import os
import sys
import urllib.error
import urllib.request

URL = os.environ.get("JUNGLE_SCOUT_MCP_URL", "")
KEY = os.environ.get("COMPOSIO_API_KEY", "")
PROTOCOL = "2025-06-18"

if not URL:
    sys.exit("[smoke] JUNGLE_SCOUT_MCP_URL is not set")


def rpc(method, params=None, session=None, notify=False):
    """Send one JSON-RPC message. Returns (result, session_id)."""
    payload = {"jsonrpc": "2.0", "method": method}
    if not notify:
        payload["id"] = 1
    if params is not None:
        payload["params"] = params

    req = urllib.request.Request(
        URL,
        data=json.dumps(payload).encode(),
        method="POST",
        headers={
            "Content-Type": "application/json",
            # Streamable HTTP servers may answer with either, so accept both.
            "Accept": "application/json, text/event-stream",
        },
    )
    if KEY:
        req.add_header("Authorization", f"Bearer {KEY}")
    if session:
        req.add_header("Mcp-Session-Id", session)

    with urllib.request.urlopen(req, timeout=45) as resp:
        sid = resp.headers.get("Mcp-Session-Id") or session
        raw = resp.read().decode(errors="replace").strip()

    if not raw:
        return None, sid

    # An SSE reply wraps the JSON in one or more "data:" lines.
    if raw.startswith("event:") or raw.startswith("data:"):
        for line in raw.splitlines():
            if line.startswith("data:"):
                raw = line[5:].strip()
                break

    try:
        return json.loads(raw), sid
    except json.JSONDecodeError:
        sys.exit(f"[smoke] endpoint returned non-JSON: {raw[:200]}")


try:
    init, sid = rpc(
        "initialize",
        {
            "protocolVersion": PROTOCOL,
            "capabilities": {},
            "clientInfo": {"name": "jungle-scout-smoke-test", "version": "1.0.0"},
        },
    )
    if init and "error" in init:
        sys.exit(f"[smoke] initialize failed: {init['error']}")

    server = (init or {}).get("result", {}).get("serverInfo", {})
    if server:
        print(f"[smoke] server: {server.get('name', '?')} {server.get('version', '')}".rstrip())

    # Servers that follow the spec expect this before serving requests.
    try:
        rpc("notifications/initialized", {}, session=sid, notify=True)
    except urllib.error.HTTPError:
        pass  # optional; some servers reject it and still work

    listing, _ = rpc("tools/list", {}, session=sid)
except urllib.error.HTTPError as e:
    sys.exit(f"[smoke] HTTP {e.code} from endpoint: {e.read().decode(errors='replace')[:200]}")
except urllib.error.URLError as e:
    sys.exit(f"[smoke] could not reach endpoint: {e.reason}")

if listing and "error" in listing:
    sys.exit(f"[smoke] tools/list failed: {listing['error']}")

tools = (listing or {}).get("result", {}).get("tools", [])
if not tools:
    print("[smoke] WARN: server connected but advertised no tools.", file=sys.stderr)
    print("[smoke] Enable the Jungle Scout toolkit and connect its account", file=sys.stderr)
    print("[smoke] in the Composio dashboard, then re-run.", file=sys.stderr)
    sys.exit(1)

print(f"[smoke] PASS: {len(tools)} tool(s) exposed:")
for t in tools:
    desc = (t.get("description") or "").split("\n")[0][:70]
    print(f"    - {t.get('name')}{': ' + desc if desc else ''}")

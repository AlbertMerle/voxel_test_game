#!/usr/bin/env bash
# Refresh Cursor HTTP MCP config from the live Pinecone editor endpoint.
# Antigravity uses ~/.local/bin/pinecone-mcp-bridge (stdio) so it rediscovers
# the live URL on every initialize — this script only ensures that entry exists.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERVER_JSON="$ROOT/.pinecone/mcp/server.json"
TOKEN_FILE="$ROOT/.pinecone/mcp/token"
CURSOR_OUT="$ROOT/.cursor/mcp.json"
ANTIGRAVITY_OUT="${HOME}/.gemini/config/mcp_config.json"
BRIDGE="${HOME}/.local/bin/pinecone-mcp-bridge"

if [[ ! -f "$SERVER_JSON" ]]; then
  echo "Pinecone MCP is not running for this project." >&2
  echo "Open this folder in the Pinecone editor first, then run this script again." >&2
  exit 1
fi

python3 - "$SERVER_JSON" "$TOKEN_FILE" "$CURSOR_OUT" "$ANTIGRAVITY_OUT" "$BRIDGE" "$ROOT" <<'PY'
import json, pathlib, sys
server_path = pathlib.Path(sys.argv[1])
token_path = pathlib.Path(sys.argv[2])
cursor_out = pathlib.Path(sys.argv[3])
antigravity_out = pathlib.Path(sys.argv[4])
bridge = pathlib.Path(sys.argv[5])
project = pathlib.Path(sys.argv[6])

server = json.loads(server_path.read_text())
url = server.get("url") or f"http://127.0.0.1:{server['port']}/mcp"
token = token_path.read_text().strip() if token_path.is_file() else ""

cursor_cfg = {
    "mcpServers": {
        "pinecone": {
            "type": "http",
            "url": url,
        }
    }
}
if token:
    cursor_cfg["mcpServers"]["pinecone"]["headers"] = {
        "Authorization": f"Bearer {token}"
    }
cursor_out.parent.mkdir(parents=True, exist_ok=True)
cursor_out.write_text(json.dumps(cursor_cfg, indent=2) + "\n")
print(f"Wrote {cursor_out} -> {url}")

# Antigravity: durable stdio bridge (resolves live server.json / stable port)
agy = {}
if antigravity_out.is_file():
    try:
        agy = json.loads(antigravity_out.read_text())
    except json.JSONDecodeError:
        agy = {}
servers = agy.setdefault("mcpServers", {})
servers["pinecone"] = {
    "command": "python3",
    "args": [str(bridge), "--project", str(project)],
    "disabled": False,
}
antigravity_out.parent.mkdir(parents=True, exist_ok=True)
antigravity_out.write_text(json.dumps(agy, indent=2) + "\n")
print(f"Wrote {antigravity_out} -> stdio {bridge} --project {project}")
PY

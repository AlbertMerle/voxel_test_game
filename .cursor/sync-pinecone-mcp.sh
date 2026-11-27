#!/usr/bin/env bash
# Copy Pinecone editor MCP endpoint into Cursor's project MCP config.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SERVER_JSON="$ROOT/.pinecone/mcp/server.json"
TOKEN_FILE="$ROOT/.pinecone/mcp/token"
OUT="$ROOT/.cursor/mcp.json"

if [[ ! -f "$SERVER_JSON" || ! -f "$TOKEN_FILE" ]]; then
  echo "Pinecone MCP is not running for this project." >&2
  echo "Open this folder in the Pinecone editor first, then run this script again." >&2
  exit 1
fi

python3 - "$SERVER_JSON" "$TOKEN_FILE" "$OUT" <<'PY'
import json, pathlib, sys
server_path, token_path, out_path = map(pathlib.Path, sys.argv[1:4])
server = json.loads(server_path.read_text())
token = token_path.read_text().strip()
url = server.get("url") or f"http://127.0.0.1:{server['port']}/mcp"
cfg = {
    "mcpServers": {
        "pinecone": {
            "type": "http",
            "url": url,
            "headers": {"Authorization": f"Bearer {token}"},
        }
    }
}
out_path.parent.mkdir(parents=True, exist_ok=True)
out_path.write_text(json.dumps(cfg, indent=2) + "\n")
print(f"Wrote {out_path} -> {url}")
PY

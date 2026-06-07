# pi-dots

Custom Pi configuration and related local tooling.

```bash
# from this repo root
mkdir -p "$HOME/.pi/agent" "$HOME/.config/mcp"
ln -sfn "$PWD/agent/settings.json" "$HOME/.pi/agent/settings.json"
ln -sfn "$PWD/agent/APPEND_SYSTEM.md" "$HOME/.pi/agent/APPEND_SYSTEM.md"
ln -sfn "$PWD/agent/skills" "$HOME/.pi/agent/skills"
ln -sfn "$PWD/config/mcp/mcp.json" "$HOME/.config/mcp/mcp.json"
```

For local session queries, see [query-sessions.md](query-sessions.md).

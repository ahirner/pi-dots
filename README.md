# Query Pi/opencode sessions with flite-cli

Run from this repo root; `flite.yaml` uses relative paths to `~/.pi/...` and `~/.local/share/opencode/opencode.db`.

Refresh the Pi mount, then query:
```bash
scripts/mount-pi-sessions.sh && flite-cli -c flite.yaml -s "SELECT type, count(*) AS n FROM pi_sessions GROUP BY type ORDER BY n DESC"
```

Search Pi:
```bash
scripts/mount-pi-sessions.sh && flite-cli -c flite.yaml -s "SELECT timestamp, role, tool_name, substr(coalesce(text, line), 1, 200) AS hit FROM pi_session_search WHERE line LIKE '%keyword%' LIMIT 20"
```
Search opencode:
```bash
flite-cli -c flite.yaml -s "SELECT session_title, role, tool_name, substr(coalesce(text, line), 1, 200) AS hit FROM opencode_session_search WHERE line LIKE '%keyword%' LIMIT 20"
```

Views: `pi_sessions`, `pi_session_search`, `opencode_sessions`, `opencode_session_search`.
`events.csv` is not from Pi and not copied data; it is a symlink to the original `.jsonl` for raw-line search.

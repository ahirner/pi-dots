# Query sessions with flite-cli

Run from this repo root; `flite.yaml` uses relative paths to `.flite/...`, `~/.pi/...`, and `~/.local/share/opencode/opencode.db`.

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

Inspect local Codex rollouts:

```bash
flite-cli -c flite.yaml -s "SELECT timestamp, type, substr(payload, 1, 200) AS payload FROM codex_sessions ORDER BY timestamp DESC LIMIT 20"
```

Relations: `pi_sessions`, `pi_session_search`, `opencode_sessions`, `opencode_session_search`, `codex_sessions`.

`events.csv` is not copied data; it is a symlink to the original Pi `.jsonl` for raw-line search.

Codex rollout sessions are mounted from raw JSONL lines so `payload` stays a string. Do not add `PARTITIONED BY`: Codex stores dates as `YYYY/MM/DD`, so DataFusion cannot expose `year`, `month`, or `day` partition columns natively from this layout. Do not mount `payload` through the JSON reader as `VARCHAR`; it is heterogeneous object data and flite/DataFusion will fail when a query touches it.

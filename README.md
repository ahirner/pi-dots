# Query Pi sessions with flite-cli

Pi writes only `~/.pi/agent/sessions/<path>/<session>.jsonl`.

Refresh the declarative mount, then query:
```bash
scripts/mount-pi-sessions.sh && flite-cli -c flite.yaml -s "SELECT type, count(*) AS n FROM pi_sessions GROUP BY type ORDER BY n DESC"
```

Search sessions for a keyword:
```bash
scripts/mount-pi-sessions.sh && flite-cli -c flite.yaml -s "SELECT timestamp, role, tool_name, substr(coalesce(text, line), 1, 200) AS hit FROM pi_session_search WHERE lower(line) LIKE '%keyword%' LIMIT 20"
```

Replace `keyword` with your search text, lowercased.
`pi_session_search` pre-parses: `type`, `id`, `timestamp`, `role`, `tool_name`, `custom_type`, `text`, plus raw `line`.
`mount-pi-sessions.sh` creates `.flite/` symlinks only: `events.json` for typed `pi_sessions`, `events.csv` for raw-line search.
`events.csv` is not from Pi and not copied data; it is a symlink to the original `.jsonl`.

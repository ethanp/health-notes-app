# Health

The workspace rules (`Active/AGENTS.md`, from `agent-rules/`) govern this app.
These notes cover only what is specific to Health.

- Shared gradients and shadows are `AppComponents` in
  `lib/theme/app_theme.dart`, built on ethan_ui `EColors` / `EText`.
- `lib/bothering/` is "Anything bothering you?" on top of Notes. Another app
  opens it, already listening, with `healthnotes://bothering`. The spoken
  pattern is matched on the phone; only other words go to the AI proxy.
- Pull to refresh calls `ref.read(syncProvider.notifier).syncAllData()`.
- `scripts/health_mcp.mjs` is the `health` MCP server: agents read and change
  records with it. Health has no Mac app, so it uses the home server's
  PostgREST, the API the phone uploads to, signing in with `.env`'s
  `POWERSYNC_JWT_SECRET`. Change records with its tools, not
  SQL: they check each value, log it for `undo_change`, and never overwrite a
  newer edit from the phone.
- `scripts/mcp/health_tables.mjs` says what each table may hold. Change it with
  `lib/models/` and `db/migrations/`.
- Test the server with `node --test test/health_mcp_test.mjs`.

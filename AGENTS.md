# Health

The workspace rules (`Active/AGENTS.md`, from `agent-rules/`) govern this app.
These notes cover only what is specific to Health.

- Shared gradients and shadows are `AppComponents` in
  `lib/theme/app_theme.dart`, built on ethan_ui `EColors` / `EText`.
- Pull to refresh calls `ref.read(syncProvider.notifier).syncAllData()`.

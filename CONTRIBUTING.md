# Contributing to KadakStore OSS

Thank you for helping build an open-source, transparent Android app marketplace!

## Ways to Contribute
- **Submit Open-Source Apps:** Open an App Submission issue or PR adding verified open-source Android repositories with real APK releases to `catalog/curated_repos.json`.
- **Improve Discovery & Backend:** Extend `backend/` discovery parsers, tests, and API features.
- **Enhance Flutter UI & Theme Studio:** Add accessibility improvements, localization, and new design refinements.

## Development Workflow
1. Fork `techkadak/kadakstore-oss` and create a feature branch (`feat/...` or `fix/...`).
2. Run backend tests:
   ```bash
   cd backend && pnpm install && pnpm test
   ```
3. Run Flutter checks:
   ```bash
   cd app && flutter analyze && flutter test
   ```
4. Never introduce hardcoded fake apps, mock APK URLs, hidden telemetry, or unnecessary Android permissions.
5. Open a Pull Request describing the problem, changes, and test results.

# My RPG Hoard

Help RPG collectors check what they own, need or want while shopping at conventions, fairs and stores. The desktop site will support managing the collection. Version 0.1.0 verifies the development environment with a sample count of zero.

## Workspace

- apps/mobile — React Native, Expo SDK 58 and Expo Router
- apps/web — Next.js App Router and Tailwind CSS
- packages/domain — shared strict TypeScript and Vitest tests
- docs/architecture and docs/decisions — [overview](docs/architecture/overview.md) and [rationale](docs/decisions/001-workspace.md)
- .github/workflows — [continuous integration](.github/workflows/ci.yml)

## Setup

Use Git, Node.js 26.15.1 and pnpm 10.25.0. With nvm installed, run the following in Terminal. Use `nvm install` first if the pinned Node version is missing.

```sh
cd /Users/monster/development/my-rpg-hoard
nvm use
pnpm install --frozen-lockfile
```

Run commands from the repository root. Repeat the directory change and nvm use in each new terminal.

| Command | Purpose |
| --- | --- |
| pnpm mobile | Start Expo and show the QR code |
| pnpm web | Start Next.js at http://localhost:3000 |
| pnpm test | Run domain tests once |
| pnpm lint | Check both apps and the domain package with ESLint |
| pnpm typecheck | Check strict TypeScript across all packages |
| pnpm build | Build the production website |

Use separate terminals for simultaneous servers. Stop each with Control-C. Open the URL printed by Next.js if port 3000 is busy.

## Pixel 7 smoke test

1. Install or update Expo Go from Google Play. For an SDK mismatch, select Android device and SDK 58 at [Expo Go](https://expo.dev/go).
2. For tunnel mode, connect both devices to the internet. Sign in once on the Mac with `pnpm --filter mobile exec expo login` if needed.
3. Double-click [startmobile.command](startmobile.command) in Finder or run `./startmobile.command`. The launcher selects Node with nvm and starts an internet-accessible Expo tunnel. Keep the QR code private and press Control-C in Terminal when finished. For direct LAN access on the same Wi-Fi, use `pnpm mobile` instead. If the terminal targets a development build, press S to switch to Expo Go.
4. In Expo Go tap Scan QR code, allow camera access and scan the terminal code. Keep Metro running.
5. Confirm My RPG Hoard, the tagline, Development, Version 0.1.0 and 0 products appear. Toggle Android Dark theme and increase font size. Check that all text remains reachable and clears the system bars.

## Continuous integration

GitHub Actions runs [CI](.github/workflows/ci.yml) on pushes to main, pull requests targeting main and manual dispatches. The Quality gates job runs on Ubuntu 24.04 with a 20-minute timeout. A newer run for the same event and ref cancels the earlier one. See [decision 002](docs/decisions/002-ci.md).

To reproduce the job, run these commands from the repository root in order. Stop at the first failure.

```sh
nvm use
export CI=true EXPO_NO_TELEMETRY=1 NEXT_TELEMETRY_DISABLED=1
pnpm install --frozen-lockfile
pnpm lint
pnpm typecheck
pnpm coverage
pnpm build
pnpm expo:check
pnpm bundle:android
pnpm bundle:ios
```

Use a fresh terminal for interactive development after setting CI. ESLint and strict TypeScript check the workspace. The web build compiles Next.js for production. Expo checks installed dependencies against its SDK and exports both mobile bundles into separate directories under apps/mobile/dist. These checks require no signing, native compilation, device or Expo login. Keep the Pixel smoke test for runtime behaviour.

### Domain coverage

Run `pnpm coverage` to execute the domain tests with Vitest V8. Read statement, branch, function and line coverage in the terminal or open `packages/domain/coverage/index.html` for source details. Coverage includes untested TypeScript under src and excludes tests, declarations, generated code and build output. No minimum percentage is enforced. Use `pnpm test` for a quick run without reporting.

### Investigating a failure

1. In GitHub, open Actions → CI, select the run for the expected commit and expand the first failed step in Quality gates. Later checks may be skipped.
2. Compare `node -v` and `pnpm -v` with .nvmrc and the root packageManager field. Reproduce the failing step locally after the frozen install.
3. For a stale lockfile, review manifest changes and regenerate with the pinned pnpm if intentional. Review the diff and repeat the frozen install. For an Expo mismatch, inspect the expected versions in `pnpm expo:check` before changing dependencies.
4. For a network or runner interruption, retry the failed job. After the workflow reaches the default branch, use Actions → CI → Run workflow to check a selected branch manually.

## Architecture and database development

Start with the [architecture overview and diagram index](docs/architecture/overview.md). The applications still use sample data. There is no remote project. The database has its own local migrations and tests. Review the [schema and Mermaid diagram](docs/architecture/database.md), [collection rules and acceptance examples](docs/architecture/collection-rules.md), [security, offline recovery and database tests](docs/architecture/database-operations.md) and [accepted and deferred decisions](docs/decisions/003-database.md).

Follow the [local Supabase guide](supabase/README.md) to start the development stack, inspect Studio, run transactional pgTAP suites and stop the containers. Docker is optional for application work. Use `sh supabase/local.sh start` for the local-only database and `sh supabase/local.sh stop` afterwards. The independent database job runs `python3 supabase/tests/verify.py` with Docker available and the working stack stopped. This starts an isolated local project, applies the migrations, checks all suites, exercises concurrent transactions and removes only its own test data. Use `--repeat` for two clean installs and a schema comparison. The application job still runs without Docker.

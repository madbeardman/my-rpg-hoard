# My RPG Hoard

Help RPG collectors check what they own, need or want while shopping at conventions, fairs and stores. The desktop site will support managing the collection. Version 0.1.0 verifies the development environment with a sample count of zero.

## Workspace

- apps/mobile — React Native, Expo SDK 58 and Expo Router
- apps/web — Next.js App Router and Tailwind CSS
- packages/domain — shared strict TypeScript and Vitest tests
- docs/architecture and docs/decisions — [overview](docs/architecture/overview.md) and [rationale](docs/decisions/001-workspace.md)
- .github/workflows — reserved for future automation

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

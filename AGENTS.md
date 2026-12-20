# My RPG Hoard development rules

- Develop mobile first. Plan for offline-first mobile use in future steps.
- Prioritize personal use and allow for future multi-user support. Add commercial functionality only on explicit request.
- Use strict TypeScript. Share business logic where appropriate and keep dependencies and infrastructure minimal.
- Build accessible interfaces with system-controlled light and dark modes.
- Add automated tests alongside implementation. Run pnpm test, pnpm lint, pnpm typecheck and pnpm build before handoff.
- Never commit secrets. When introducing a database, keep migrations under source control and enforce Row-Level Security for personal data.
- Do not commit, push or deploy without explicit approval.
- Do not start subsequent development steps without approval.

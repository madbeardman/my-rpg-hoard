# My RPG Hoard development rules

- Develop mobile first. Plan for offline-first mobile use in future steps.
- Prioritize personal use and allow for future multi-user support. Add commercial functionality only on explicit request.
- Use strict TypeScript. Share business logic where appropriate and keep dependencies and infrastructure minimal.
- Build accessible interfaces with system-controlled light and dark modes.
- Add automated tests alongside implementation. Run pnpm test, pnpm lint, pnpm typecheck and pnpm build before handoff.
- Never commit secrets. When introducing a database, keep migrations under source control and enforce Row-Level Security for personal data.
- Do not commit, push or deploy without explicit approval.
- Do not start subsequent development steps without approval.

## Architecture documentation

- Maintain [the architecture overview](docs/architecture/overview.md), relevant specifications and diagrams alongside significant architectural changes. Record decisions in ADRs under docs/decisions.
- Keep Mermaid source in Git inside Markdown. Label planned and implemented elements distinctly. Reconcile diagrams with actual code and access boundaries.
- Omit credentials and sensitive infrastructure details. Validate Mermaid syntax where practical and check links before declaring any architectural implementation step complete.

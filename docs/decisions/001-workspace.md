# 001 • Share domain code through a pnpm workspace

Accepted for Step 1A.

A collector needs quick answers on a phone while shopping and a larger workspace for future catalogue editing. Expo Router supports native navigation and Expo Go testing. Next.js App Router and Tailwind support semantic HTML and responsive desktop layouts. Keeping the interfaces separate lets each use platform accessibility features.

Use workspace:* for the internal package so resolution stays local. Metro consumes TypeScript source directly and Next.js transpiles the package. This avoids a separate build and stale output. Vitest exercises the same code independently of either UI.

Keep storage and catalogue types undecided until database design. Future offline use and per-user access controls will affect that design.

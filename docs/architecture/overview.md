# Step 1A architecture

The Expo Router screen in apps/mobile and the Next.js App Router page in apps/web both import @hoard/domain. The package has no platform dependencies. It supplies the application name, version and a formatter for product counts. The zero on both screens is sample input. No user data is stored or transmitted.

Each app reads its own build mode. React Native uses the system color scheme, safe areas and a scrollable layout for larger text. Tailwind uses the browser's preferred color scheme. The mobile app targets Android and iOS. Next.js serves the desktop website.

See [decision 001](../decisions/001-workspace.md).

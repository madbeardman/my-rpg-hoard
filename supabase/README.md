# Local database development

Run from the repository root with the local Docker context selected, Node from `nvm use` and pnpm 10.25.0. The [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started) is pinned to 3.7.0 through pnpm dlx. First use downloads the CLI and container images. No global install, Supabase sign-in or cloud link is needed.

## When Docker is needed

Use Docker Desktop for local PostgreSQL, Studio, migration rehearsals and pgTAP. Expo Go, the Next.js site, domain tests, lint, TypeScript, coverage, application builds and the current CI workflow run without it. Production clients need no Docker installation.

## Network boundary

Plain Supabase CLI 3.7.0 startup previously published the API, database and Studio on all interfaces. The standard project config has no general host-bind setting. Use [local.sh](local.sh) instead of bare start. It creates or checks a project-specific [Docker bridge](https://docs.docker.com/engine/network/drivers/bridge/#default-host-binding-address) with `com.docker.network.bridge.host_binding_ipv4=127.0.0.1` and passes the supported `--network-id` to the CLI. It changes no daemon defaults. The empty bridge can remain across restarts.

On Docker Desktop engine 28.0.4 both Docker and macOS showed only loopback for ports 54321 (API), 54322 (PostgreSQL) and 54323 (Studio). Recheck after upgrades. The helper does not change an already running stack. Stop any earlier instance first. A plain start bypasses this protection. Use synthetic data. Never forward these ports to the internet.

A physical phone cannot reach the Mac's loopback address. Current sample screens need no database access. For future device tests, prefer USB forwarding of the API alone. No LAN mode is enabled. A future LAN session requires explicit approval and a separately verified API-only binding limited to a trusted private interface and test device. Keep Studio and PostgreSQL local. Remove temporary access immediately and verify the three listeners again. The Expo development tunnel must never carry database traffic.

## Start

```sh
cd /Users/monster/development/my-rpg-hoard
nvm use
docker desktop start
docker context show
docker info
```

Confirm the active engine is local before proceeding.

```sh
sh supabase/local.sh start
```

This starts PostgreSQL, REST, the gateway, metadata service and Studio. Authentication, realtime, object storage, mail, image processing, edge runtime, analytics and pooling are unnecessary for this check. The generated config uses PostgreSQL 17 with automatic API exposure of new tables and seeding disabled. There is no application schema yet.

The tested VM had about 7.65 GiB RAM.

## Verify

Run `docker ps --filter name=my-rpg-hoard --format '{{.Names}} {{.Ports}}'` and `lsof -nP -iTCP:54321-54323 -sTCP:LISTEN`. Expect only 127.0.0.1 for the three published ports. Stop immediately if any listener uses a wildcard or another interface.

- Open [local Studio](http://127.0.0.1:54323). The public schema should initially be empty.
- Run `sh supabase/local.sh status` privately for local connection details. Start and status output can contain credentials. Never paste their output into issues, commits or application configuration.
- Run `psql -X -h 127.0.0.1 -p 54322 -U postgres -d postgres -W -c 'select current_database(), version()'` and enter the local password when prompted. If psql is unavailable, use the same SELECT in Studio.
- Run `sh supabase/local.sh test`. Expect two passing checks in foundation.test.sql. The test verifies the target database and minimum PostgreSQL version in a transaction that rolls back. It does not validate any future business policies.

## Stop

```sh
sh supabase/local.sh stop
```

Normal stop retains local development data in Docker volumes. Avoid --no-backup, database reset, deleting volumes, volume pruning and Docker factory reset. Preserve the project ID. A retained volume is not a backup.

Check `docker ps` for unrelated containers. If nobody else needs Docker, run `docker desktop stop` or choose Quit Docker Desktop from the menu bar. Restart Desktop before the next database session.

Keep CLI state, local secrets and Studio scratch queries out of Git. If startup fails, check Docker memory, port conflicts and container health before retrying. Do not reset an existing database to troubleshoot startup. See [future database tests](../docs/architecture/database-operations.md#future-migration-test-plan).

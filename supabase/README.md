# Local database development

Run from the repository root with Docker Desktop running, the local Docker context selected, Node from `nvm use` and pnpm 10.25.0. The [Supabase CLI](https://supabase.com/docs/guides/local-development/cli/getting-started) is pinned to 3.7.0 through pnpm dlx. First use downloads the CLI and container images. No global install, Supabase sign-in or cloud link is needed.

Check `docker context show` and `docker info` first. Use only a local engine. The tested Docker Desktop VM had about 7.65 GiB RAM. Allow free ports 54321–54323. Docker on the development Mac published ports on all host interfaces. Use a trusted, isolated network with inbound connections restricted. Never expose this stack via a tunnel or port forwarding. Use synthetic data only.

## Start

```sh
cd /Users/monster/development/my-rpg-hoard
nvm use
pnpm dlx supabase@3.7.0 start -x gotrue,realtime,storage-api,imgproxy,mailpit,edge-runtime,logflare,vector,supavisor
```

This starts PostgreSQL, REST, the gateway, metadata service and Studio. Authentication, realtime, object storage, mail, image processing, edge runtime, analytics and pooling are unnecessary for this check. The generated config uses PostgreSQL 17 with automatic API exposure of new tables and seeding disabled. There is no application schema yet.

## Verify

- Open [local Studio](http://127.0.0.1:54323). The public schema should initially be empty.
- Run `pnpm dlx supabase@3.7.0 status` privately for local connection details. Start and status output can contain credentials. Never paste their output into issues, commits or application configuration.
- Run `psql -X -h 127.0.0.1 -p 54322 -U postgres -d postgres -W -c 'select current_database(), version()'` and enter the local password when prompted. If psql is unavailable, use the same SELECT in Studio.
- Run `pnpm dlx supabase@3.7.0 test db`. Expect two passing checks in foundation.test.sql. The test verifies the target database and minimum PostgreSQL version in a transaction that rolls back. It does not validate any future business policies.

## Stop

```sh
pnpm dlx supabase@3.7.0 stop
```

Normal stop retains local data. Keep CLI state, local secrets and Studio scratch queries out of Git. If startup fails, check Docker memory, port conflicts and container health before retrying. Do not reset an existing database to troubleshoot startup. See [future database tests](../docs/architecture/database-operations.md#future-migration-test-plan).

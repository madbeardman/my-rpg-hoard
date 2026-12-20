#!/bin/sh
# Run from any directory against the local Docker engine only.
set -eu
cd "$(dirname "$0")/.."
network=my-rpg-hoard-loopback
option=com.docker.network.bridge.host_binding_ipv4
case "${DOCKER_HOST:-$(docker context inspect --format '{{.Endpoints.docker.Host}}')}" in
  unix://*) ;;
  *) echo 'Select a local Unix socket Docker context first.' >&2; exit 1 ;;
esac
cli() { pnpm dlx supabase@3.7.0 "$@" --network-id "$network"; }
case "${1:-}" in
  start)
    docker info >/dev/null
    if ! docker network inspect "$network" >/dev/null 2>&1; then
      docker network create --driver bridge --opt "$option=127.0.0.1" "$network"
    fi
    if [ "$(docker network inspect --format '{{.Driver}} {{index .Options "com.docker.network.bridge.host_binding_ipv4"}}' "$network")" != 'bridge 127.0.0.1' ]; then
      echo 'Unexpected network configuration. Refusing to start.' >&2
      exit 1
    fi
    cli start -x gotrue,realtime,storage-api,imgproxy,mailpit,edge-runtime,logflare,vector,supavisor
    ;;
  stop) cli stop ;;
  test) cli test db ;;
  status) cli status ;;
  *) echo 'Usage: sh supabase/local.sh start|test|status|stop' >&2; exit 2 ;;
esac

#!/usr/bin/env bash
# Applies the migrations to a throwaway Postgres and runs the SQL tests.
set -euo pipefail
cd "$(dirname "$0")/.."
name=keepmefit-sql-test
docker run --rm -d --name "$name" -e POSTGRES_PASSWORD=test postgres:17 >/dev/null
trap 'docker rm -f "$name" >/dev/null' EXIT
# The image restarts once while initialising, so wait for the TCP listener.
until docker exec "$name" pg_isready -q -h 127.0.0.1; do sleep 1; done
cat tests/auth_stub.sql migrations/*.sql tests/records_test.sql |
  docker exec -i "$name" psql -q -h 127.0.0.1 -U postgres -v ON_ERROR_STOP=1

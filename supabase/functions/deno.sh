#!/usr/bin/env bash
# Type-checks and tests the Edge Functions without installing Deno.
set -euo pipefail
cd "$(dirname "$0")"
docker run --rm -v "$PWD:/src:ro" -w /tmp denoland/deno:latest sh -c \
  'cp -r /src/. . && deno check */*.ts && deno test --allow-env --allow-read estimate-recipe/'

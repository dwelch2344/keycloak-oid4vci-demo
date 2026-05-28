#!/usr/bin/env bash
set -euo pipefail
IFS=$'\n\t'

echo "Using alpine to initialize certs as needed"
docker run --rm \
  -v "$(pwd):/work" \
  -w /work \
  alpine \
  sh -c "apk add --no-cache bash openssl ca-certificates > /dev/null && mkdir -p .sensitive && bash scripts/in-container/certs.sh"

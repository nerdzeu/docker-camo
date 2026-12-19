#!/usr/bin/env bash
# Trivy's checks of the Dockerfile (misconfigurations), without building it. Needs Docker.
# Fails on HIGH or CRITICAL findings, except the ones .trivyignore accepts.
#
#   ci/trivy-config.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Pinned by digest: the trivy images and trivy-action were compromised in March 2026.
TRIVY=aquasec/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36
cache=${TRIVY_CACHE_DIR:-${XDG_CACHE_HOME:-$HOME/.cache}/trivy}
mkdir -p "$cache"
ignore=()
[[ -f .trivyignore ]] && ignore=(--ignorefile /src/.trivyignore)
docker run --rm -v "$PWD:/src:ro" -v "$cache:/root/.cache/trivy" "$TRIVY" config -q \
    --severity HIGH,CRITICAL --exit-code 1 "${ignore[@]}" /src
echo "ok"

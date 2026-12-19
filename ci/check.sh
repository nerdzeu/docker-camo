#!/usr/bin/env bash
# The checks the CI runs, also runnable locally (needs Docker). Exits non-zero on the first failure.
#
#   ci/check.sh
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

step() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

step "Dockerfile: hadolint (errors)"
docker run --rm -i hadolint/hadolint:v2.17.0 hadolint --failure-threshold error - < Dockerfile
echo "ok"

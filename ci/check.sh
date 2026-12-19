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

# The image, run as nerdzeu/docker runs it: a signed URL (the site's Camo::url,
# /<hmac-sha1 hex>/<hex of the url>) is proxied, a wrongly signed one refused.
step "image: build and proxy a signed URL"
docker build -q -t docker-camo-ci . >/dev/null
name=docker-camo-ci-$$
docker run -d --rm --name "$name" -p 127.0.0.1::8081 -e GOCAMO_HMAC=ci-key docker-camo-ci >/dev/null
trap 'docker rm -f "$name" >/dev/null 2>&1 || true' EXIT
port=$(docker port "$name" 8081/tcp | head -n1 | sed 's/.*://')
url=https://www.nerdz.eu/static/images/N.png
hex=$(printf %s "$url" | od -An -tx1 | tr -d ' \n')
get() { # key -> "<http code> <content type>"
    local sig
    sig=$(printf %s "$url" | openssl dgst -sha1 -hmac "$1" -r | cut -d' ' -f1)
    curl -s -o /dev/null --retry 5 --retry-connrefused --retry-delay 1 \
        -w '%{http_code} %{content_type}' "http://127.0.0.1:$port/$sig/$hex"
}
got=$(get ci-key)
[[ $got == "200 image/png" ]] || { echo "signed URL: got '$got', want '200 image/png'"; docker logs "$name"; exit 1; }
got=$(get other-key)
[[ $got == 403* ]] || { echo "wrong signature: got '$got', want 403"; exit 1; }
echo "ok"

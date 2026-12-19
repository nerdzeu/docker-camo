#!/usr/bin/env bash
# The test of a built image, before the release pushes it. Also runnable locally:
#
#   docker build -t docker-camo-local . && ci/image-test.sh docker-camo-local
set -euo pipefail
image=${1:?usage: ci/image-test.sh IMAGE}

step() { printf '\n\033[1;32m==> %s\033[0m\n' "$*"; }

# The image, run as nerdzeu/docker runs it: a signed URL (the site's Camo::url,
# /<hmac-sha1 hex>/<hex of the url>) is proxied, a wrongly signed one refused.
step "image: proxy a signed URL ($image)"
name=docker-camo-ci-$$
docker run -d --rm --name "$name" -p 127.0.0.1::8081 -e GOCAMO_HMAC=ci-key "$image" >/dev/null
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

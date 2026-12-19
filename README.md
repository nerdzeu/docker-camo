# nerdzeu/docker-camo

This repo is part of the docker environment for nerdz (`nerdzeu/docker`).

It is the image proxy of the site (`media.nerdz.eu/camo/`): [go-camo](https://github.com/cactus/go-camo)
listening on port 8081. Until 2.0.0 it was [atmos/camo](https://github.com/atmos/camo) on Node 14.
Since 2.0.1 go-camo is built from source (its pinned release, `GO_CAMO_COMMIT`) with the current
Go and `golang.org/x/net`, on Alpine with its packages upgraded.

## Configuration

| Variable | |
|---|---|
| `GOCAMO_HMAC` | **required**: the HMAC key. It must be the site's `CAMO_KEY` (config.json): the site signs every URL with it. |

The image also sets the limits of atmos/camo (5 MiB, 4 redirects, 10 s timeout) and a user agent
that says who is fetching: every `GOCAMO_*` variable can be overridden (`docker run ghcr.io/cactus/go-camo --help`).

URLs have the form `/<hmac-sha1 hex of the url>/<hex of the url>`. go-camo has no `?url=` form
(atmos/camo had both): the site signs the hex form.

## Usage

Use it as part of nerdzeu/docker, which sets `GOCAMO_HMAC` from `CAMO_KEY` in its `.env`.

```sh
docker run -e GOCAMO_HMAC=<key> -p 8081:8081 nerdzeu/docker-camo
docker build -t <name> .
```

## Checks

- `ci/check.sh`, on every pull request: hadolint and `trivy config` (the Dockerfile, not built).
- `ci/image-test.sh IMAGE`: the built image proxies a signed URL and refuses a wrongly signed one.
- `ci/scan.sh IMAGE`: trivy, the image's vulnerabilities; fails on a CRITICAL one that has a fix.

All need Docker and run locally too.

## Release

Push a tag `vX.Y.Z`: the Release workflow builds the image, runs `ci/image-test.sh` and `ci/scan.sh`,
then pushes `nerdzeu/docker-camo:X.Y.Z` and `latest`. It refuses a version already on Docker Hub.
Then bump the tag in nerdzeu/docker's `docker-compose.yml`.

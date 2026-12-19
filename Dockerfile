# go-camo (https://github.com/cactus/go-camo): maintained, and it understands the
# URLs the site signs (/<hmac-sha1 hex>/<hex of the url>). atmos/camo, which this
# image ran before 2.0.0, stopped in 2017 and needed Node 6 (it ran on Node 14).
#
# Built from source, not taken from go-camo's image: with the current Go and
# golang.org/x/net, which its release binaries lag behind (ci/scan.sh finds them).
FROM golang:1.27.5-alpine AS build
ARG GO_CAMO_VERSION=v3.1
ARG GO_CAMO_COMMIT=7d8ea4ececf7f7e5fdb8f3a0d976deb4fd359d21
ARG X_NET_VERSION=v0.64.0
# hadolint ignore=DL3018
RUN apk add --no-cache git
WORKDIR /src
RUN git init -q . && git remote add origin https://github.com/cactus/go-camo \
    && git fetch -q --depth 1 origin "$GO_CAMO_COMMIT" && git checkout -q FETCH_HEAD
ENV CGO_ENABLED=0 GOTOOLCHAIN=local
RUN go get "golang.org/x/net@$X_NET_VERSION" && go mod tidy && go mod vendor \
    && go build -mod=vendor -tags netgo,production -trimpath \
        -ldflags "-s -w -X main.ServerVersion=${GO_CAMO_VERSION#v}" -o /go-camo ./cmd/go-camo

FROM alpine:3.24
LABEL maintainer="Paolo Galeone <nessuno@nerdz.eu>"
# hadolint ignore=DL3017,DL3018
RUN apk upgrade --no-cache && apk add --no-cache ca-certificates
COPY --from=build /go-camo /bin/go-camo
USER nobody

# The key comes from the environment: GOCAMO_HMAC (docker-compose sets it from
# CAMO_KEY in its .env file). It must match CAMO_KEY in the site's config.json.
# The limits are the ones atmos/camo had: 5 MiB, 4 redirects, 10 s. Some hosts
# (Wikimedia) refuse the default user agent, go-camo: this one says who we are.
ENV GOCAMO_LISTEN=0.0.0.0:8081 \
    GOCAMO_USER_AGENT="NERDZ image proxy (+https://www.nerdz.eu)" \
    GOCAMO_MAX_SIZE=5120 \
    GOCAMO_MAX_REDIRECTS=4 \
    GOCAMO_TIMEOUT=10s

EXPOSE 8081
ENTRYPOINT ["/bin/go-camo"]

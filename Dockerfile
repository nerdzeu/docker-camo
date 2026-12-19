# go-camo (https://github.com/cactus/go-camo): maintained, and it understands the
# URLs the site signs (/<hmac-sha1 hex>/<hex of the url>). atmos/camo, which this
# image ran before, stopped in 2017 and needed Node 6 (it ran on Node 14).
FROM ghcr.io/cactus/go-camo:v3.1
LABEL maintainer="Paolo Galeone <nessuno@nerdz.eu>"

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

# syntax=docker/dockerfile:1
ARG BUILDER=caddy:2-builder-alpine
ARG RUNTIME=caddy:2-alpine
FROM --platform=$BUILDPLATFORM ${BUILDER} AS builder
ARG TARGETOS
ARG TARGETARCH
ARG CF_VERSION=v0.2.4
RUN --mount=type=cache,target=/go/pkg/mod \
    --mount=type=cache,target=/root/.cache/go-build \
    CGO_ENABLED=0 GOOS="$TARGETOS" GOARCH="$TARGETARCH" \
    xcaddy build "$CADDY_VERSION" --with "github.com/caddy-dns/cloudflare@${CF_VERSION}"

FROM ${RUNTIME}
COPY --from=builder /usr/bin/caddy /usr/bin/caddy
ARG CF_VERSION=v0.2.4
ARG EXPECT_CADDY
RUN set -eu; \
    actual="$(caddy version)"; echo "$actual"; \
    test -z "$EXPECT_CADDY" || test "${actual%% *}" = "$EXPECT_CADDY"; \
    caddy list-modules --versions | grep -Fx "dns.providers.cloudflare $CF_VERSION"

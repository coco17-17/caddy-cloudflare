#!/usr/bin/env bash
set -euo pipefail

latest() {
    curl -fsSL --retry 3 --max-time 45 "https://proxy.golang.org/$1/@latest" |
        jq -er '.Version | select(test("^v[0-9]+[.][0-9]+[.][0-9]+$"))'
}

# Lock both official image indexes so a republished base also triggers a build.
resolve() {
    local digest
    digest=$(docker buildx imagetools inspect "$1" | awk '$1=="Digest:" && !seen++ {print $2}')
    [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]] || { echo "Missing digest for $1" >&2; return 1; }
    printf '%s@%s\n' "$1" "$digest"
}

plan() {
    local caddy cf builder runtime key previous image
    caddy=$(latest github.com/caddyserver/caddy/v2)
    cf=$(latest github.com/caddy-dns/cloudflare)
    [[ $caddy == v2.* ]] || exit 1
    builder=$(resolve "docker.io/library/caddy:${caddy#v}-builder-alpine")
    runtime=$(resolve "docker.io/library/caddy:${caddy#v}-alpine")
    key=$({ printf '%s\n' "$builder" "$runtime" "$cf"; sha256sum Dockerfile .dockerignore LICENSE THIRD_PARTY.md collect-licenses.sh release.sh .github/workflows/publish.yml; } | sha256sum | cut -c1-12)
    previous=$(gh release list --repo "$GITHUB_REPOSITORY" --exclude-drafts --exclude-pre-releases --limit 1 --json tagName --jq '.[0].tagName // ""')
    image="ghcr.io/${GITHUB_REPOSITORY,,}"
    local prefix="${caddy}-cf.${cf#v}-$key"
    printf 'Caddy %s · Cloudflare %s · %s\n' "$caddy" "$cf" "$key" | tee -a "$GITHUB_STEP_SUMMARY"
    if [[ "$previous" == "$prefix"-r* && "$GITHUB_EVENT_NAME" != workflow_dispatch ]]; then
        echo 'No changes. Skipped publishing.' | tee -a "$GITHUB_STEP_SUMMARY"
        echo 'build=false' >> "$GITHUB_OUTPUT"
        return
    fi
    {
        echo "CADDY=$caddy"
        echo "CLOUDFLARE=$cf"
        echo "BUILDER=$builder"
        echo "RUNTIME=$runtime"
        echo "IMAGE=$image"
        echo "RELEASE_TAG=$prefix-r$GITHUB_RUN_ID.$GITHUB_RUN_ATTEMPT"
    } >> "$GITHUB_ENV"
    echo 'build=true' >> "$GITHUB_OUTPUT"
}

publish() {
    local version="${CADDY#v}" digest
    local meta="$RUNNER_TEMP/image.json" notes="$RUNNER_TEMP/release.md"
    printf '%s' "$GH_TOKEN" | docker login ghcr.io --username "$GITHUB_ACTOR" --password-stdin
    trap 'docker logout ghcr.io >/dev/null || true' EXIT
    docker buildx build --platform linux/amd64,linux/arm64 --pull --push \
        --build-arg "BUILDER=$BUILDER" --build-arg "RUNTIME=$RUNTIME" \
        --build-arg "CF_VERSION=$CLOUDFLARE" --build-arg "EXPECT_CADDY=$CADDY" \
        --label "org.opencontainers.image.source=$GITHUB_SERVER_URL/$GITHUB_REPOSITORY" \
        --label "org.opencontainers.image.revision=$GITHUB_SHA" \
        --label "org.opencontainers.image.version=$RELEASE_TAG" \
        --label "org.opencontainers.image.description=Caddy $CADDY with Cloudflare DNS $CLOUDFLARE" \
        --tag "$IMAGE:$RELEASE_TAG" --metadata-file "$meta" .
    digest=$(jq -er '."containerimage.digest" | select(test("^sha256:[0-9a-f]{64}$"))' "$meta")
    docker buildx imagetools inspect --raw "$IMAGE@$digest" |
        jq -e '[.manifests[].platform | select(.os=="linux") | .architecture] | contains(["amd64","arm64"])'
    # Never promote a stale run after a newer push.
    [[ "$(gh api "repos/$GITHUB_REPOSITORY/commits/main" --jq .sha)" == "$GITHUB_SHA" ]] || {
        echo 'main has changed. Run the workflow again on main.' >&2
        exit 1
    }
    docker buildx imagetools create --tag "$IMAGE:latest" --tag "$IMAGE:2" \
        --tag "$IMAGE:${version%.*}" --tag "$IMAGE:$version" "$IMAGE@$digest"
    {
        printf 'Caddy **%s** · Cloudflare DNS **%s** · linux/amd64, linux/arm64\n\n' "$CADDY" "$CLOUDFLARE"
        printf '~~~sh\ndocker pull %s:%s\ndocker pull %s@%s\n~~~\n\n' "$IMAGE" "$RELEASE_TAG" "$IMAGE" "$digest"
        printf 'Builder: %s\n\nRuntime: %s\n' "$BUILDER" "$RUNTIME"
    } > "$notes"
    gh release create "$RELEASE_TAG" --repo "$GITHUB_REPOSITORY" --target "$GITHUB_SHA" \
        --title "Caddy $CADDY + Cloudflare DNS $CLOUDFLARE" --notes-file "$notes" --latest
    cat "$notes" >> "$GITHUB_STEP_SUMMARY"
}

case "${1:-}" in
    plan) plan ;;
    publish) publish ;;
    *) echo 'Usage: bash release.sh plan|publish' >&2; exit 2 ;;
esac

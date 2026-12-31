#!/bin/sh
# Run in the builder while the same Go module cache is mounted.
set -eu
dest=/out/licenses
mkdir -p "$dest"
go version -m /usr/bin/caddy > /tmp/build-info.txt
cp "$(go env GOROOT)/LICENSE" "$dest/Go-LICENSE"
cache=$(go env GOMODCACHE)

# Go escapes uppercase letters in module paths as ! followed by lowercase.
awk '$1=="dep" {
    path = $2 "@" $3
    escaped = ""
    for (i=1; i<=length(path); i++) {
        c=substr(path,i,1)
        escaped=escaped (c ~ /[A-Z]/ ? "!" tolower(c) : c)
    }
    print path, escaped
}' /tmp/build-info.txt > /tmp/modules.txt

while read -r dep escaped; do
    dir="$cache/$escaped"
    printf '%s\n' "$dep" >> "$dest/modules.txt"
    for f in "$dir"/LICENSE* "$dir"/LICENCE* "$dir"/NOTICE* "$dir"/COPYING* "$dir"/COPYRIGHT* "$dir"/[Ll]icense* "$dir"/[Nn]otice*; do
        [ -f "$f" ] && [ ! -L "$f" ] || continue
        mkdir -p "$dest/modules/$dep"
        cp "$f" "$dest/modules/$dep/"
    done
    if [ ! -d "$dest/modules/$dep" ]; then
        echo "No root license file found: $dep" >&2
        echo "$dep" >> "$dest/review.txt"
    fi
done < /tmp/modules.txt

# Do not publish if the principal upstream licenses are missing.
for module in github.com/caddyserver/caddy/v2 github.com/caddy-dns/cloudflare github.com/libdns/cloudflare github.com/libdns/libdns; do
    test -s "$dest/modules/$module"@*/LICENSE || exit 1
done

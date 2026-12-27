#!/bin/sh
set -eu
script=$(dirname "$0")/../version_web.sh
web=$(mktemp -d)
trap 'rm -rf "$web"' EXIT

build() {
    echo '<script src="flutter_bootstrap.js" async></script>' > "$web/index.html"
    echo '{"mainJsPath":"main.dart.js"}' > "$web/flutter_bootstrap.js"
    echo "$1" > "$web/main.dart.js"
    sh "$script" "$web"
    loader=$(cut -d '"' -f 2 "$web/index.html")
    main=$(cut -d '"' -f 4 "$web/$loader")
    test "$loader" != flutter_bootstrap.js
    test "$main" != main.dart.js
    cmp "$web/$main" "$web/main.dart.js"
}

build first
old_loader=$loader
old_main=$main
build second
test "$old_loader" != "$loader"
test "$old_main" != "$main"

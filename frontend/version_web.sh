#!/bin/sh
# Older releases cached the unversioned scripts for 30 days. Give both
# entry points content-specific names while retaining the original files.
set -eu
cd "$1"
grep -Fq '"main.dart.js"' flutter_bootstrap.js
grep -Fq 'src="flutter_bootstrap.js"' index.html
main=$(sha256sum main.dart.js | cut -d ' ' -f 1)
ln -f main.dart.js "main.$main.dart.js"
sed "s/\"main\.dart\.js\"/\"main.$main.dart.js\"/g" flutter_bootstrap.js > loader.tmp
loader=$(sha256sum loader.tmp | cut -d ' ' -f 1)
mv loader.tmp "flutter_bootstrap.$loader.js"
sed -i "s/src=\"flutter_bootstrap\.js\"/src=\"flutter_bootstrap.$loader.js\"/" index.html

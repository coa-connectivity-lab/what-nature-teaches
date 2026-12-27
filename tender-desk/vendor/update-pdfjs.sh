#!/usr/bin/env bash
# Remakes pdf.js and pdf.worker.js in this folder from Mozilla's official pdfjs-dist package (its "legacy" build, for older browsers).
#     bash tender-desk/vendor/update-pdfjs.sh
# PDF.js now comes only as JavaScript modules, which browsers refuse to load when index.html is opened from the disk.
# esbuild turns them into ordinary scripts. The code is otherwise Mozilla's.
# To update: change VERSION and SHA512 (`npm view pdfjs-dist@VERSION dist.integrity`), run this, then change the
# ?v= numbers in ../index.html and the version in ../../codemeta.json, and run the three checks in ../examples.
set -euo pipefail
VERSION=6.5.438
SHA512="sha512-vg8Pw1x+AFKy4AMDvhuWl5cOYV8d698UoEANoFFhc79hqXDnZQqnOXoxw3HG907WHOg1JYOvLhP756boddFxpA=="
ESBUILD=0.25.12
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT
cd "$TMP"
curl -fsSLO "https://registry.npmjs.org/pdfjs-dist/-/pdfjs-dist-$VERSION.tgz"
[ "sha512-$(openssl dgst -sha512 -binary "pdfjs-dist-$VERSION.tgz" | base64 -w0)" = "$SHA512" ] || { echo "Checksum does not match: nothing changed." >&2; exit 1; }
tar xzf "pdfjs-dist-$VERSION.tgz"
npm install --silent --no-save --ignore-scripts --prefix "$TMP/tool" "esbuild@$ESBUILD"
build() { "$TMP"/tool/node_modules/@esbuild/*/bin/esbuild "package/legacy/build/$1.min.mjs" --bundle --format=iife --minify --legal-comments=inline --target=chrome92,safari15,firefox90 '--define:import.meta.url=""' '--external:node:*' --external:@napi-rs/canvas --log-level=warning "--outfile=$1.js" "${@:2}"; }
build pdf.worker
# The last line is for the checks in ../examples, which run in Node
build pdf '--footer:js=if(typeof module==="object"&&module.exports){require("./pdf.worker.js");module.exports=globalThis.pdfjsLib}'
cp pdf.js pdf.worker.js "$HERE/"
cp package/LICENSE "$HERE/LICENSE-pdfjs"
echo "PDF.js $VERSION is in $HERE"

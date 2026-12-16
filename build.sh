#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
build_arch="${BUILD_ARCH:-$(uname -m)}"
case "$build_arch" in x86_64|arm64) ;; *) echo "Unsupported architecture" >&2; exit 1 ;; esac
mkdir -p .build/module-cache ../KamalsMacApp.app/Contents/MacOS
cp Resources/Info.plist ../KamalsMacApp.app/Contents/Info.plist
module_cache="$(cd .build/module-cache && pwd -P)"
clang -target "${build_arch}-apple-macos14.0" -c Sources/MacHealthCore/Core.c -I Sources/MacHealthCore/include -o .build/Core.o
CLANG_MODULE_CACHE_PATH="$module_cache" swiftc -target "${build_arch}-apple-macos14.0" -O -whole-module-optimization -swift-version 5 -module-cache-path "$module_cache" -I Sources/MacHealthCore/include Sources/KamalsMacApp/*.swift .build/Core.o -o ../KamalsMacApp.app/Contents/MacOS/KamalsMacApp -framework SwiftUI -framework Charts -framework AppKit -framework IOKit -lcups -lsqlite3

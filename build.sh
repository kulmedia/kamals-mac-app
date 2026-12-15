#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/module-cache ../KamalsMacApp.app/Contents/MacOS
cp Resources/Info.plist ../KamalsMacApp.app/Contents/Info.plist
module_cache="$(cd .build/module-cache && pwd -P)"
clang -c Sources/MacHealthCore/Core.c -I Sources/MacHealthCore/include -o .build/Core.o
CLANG_MODULE_CACHE_PATH="$module_cache" swiftc -swift-version 5 -module-cache-path "$module_cache" -I Sources/MacHealthCore/include Sources/KamalsMacApp/*.swift .build/Core.o -o ../KamalsMacApp.app/Contents/MacOS/KamalsMacApp -framework SwiftUI -framework Charts -framework AppKit -framework IOKit

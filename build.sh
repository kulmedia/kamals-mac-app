#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/module-cache ../KamalsMacApp.app/Contents/MacOS
cp Resources/Info.plist ../KamalsMacApp.app/Contents/Info.plist
clang -c Sources/MacHealthCore/Core.c -I Sources/MacHealthCore/include -o .build/Core.o
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swiftc -swift-version 5 -module-cache-path "$PWD/.build/module-cache" -I Sources/MacHealthCore/include Sources/KamalsMacApp/*.swift .build/Core.o -o ../KamalsMacApp.app/Contents/MacOS/KamalsMacApp -framework SwiftUI -framework Charts -framework AppKit -framework IOKit

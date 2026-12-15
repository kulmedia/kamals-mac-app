#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/module-cache
clang -Wall -Wextra -Werror -c Sources/MacHealthCore/Core.c -I Sources/MacHealthCore/include -o .build/Core.o
CLANG_MODULE_CACHE_PATH="$PWD/.build/module-cache" swiftc -swift-version 5 -module-cache-path "$PWD/.build/module-cache" -I Sources/MacHealthCore/include Sources/KamalsMacApp/Monitoring.swift Tests/main.swift .build/Core.o -o .build/monitor-tests -framework IOKit
.build/monitor-tests

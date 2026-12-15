#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/module-cache
module_cache="$(cd .build/module-cache && pwd -P)"
clang -Wall -Wextra -Werror -c Sources/MacHealthCore/Core.c -I Sources/MacHealthCore/include -o .build/Core.o
CLANG_MODULE_CACHE_PATH="$module_cache" swiftc -swift-version 5 -module-cache-path "$module_cache" -I Sources/MacHealthCore/include Sources/KamalsMacApp/Monitoring.swift Tests/main.swift .build/Core.o -o .build/monitor-tests -framework IOKit
.build/monitor-tests

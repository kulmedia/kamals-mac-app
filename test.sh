#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .build/module-cache
module_cache="$(cd .build/module-cache && pwd -P)"
clang -Wall -Wextra -Werror -c Sources/MacHealthCore/Core.c -I Sources/MacHealthCore/include -o .build/TestCore.o
CLANG_MODULE_CACHE_PATH="$module_cache" swiftc -swift-version 5 -module-cache-path "$module_cache" -I Sources/MacHealthCore/include Sources/KamalsMacApp/AppFootprint.swift Sources/KamalsMacApp/HardwareCore.swift Sources/KamalsMacApp/HistoryCore.swift Sources/KamalsMacApp/AlertCore.swift Sources/KamalsMacApp/UpdateCore.swift Sources/KamalsMacApp/MaintenanceCore.swift Sources/KamalsMacApp/SpeedTestCore.swift Sources/KamalsMacApp/MCP.swift Sources/KamalsMacApp/Monitoring.swift Sources/KamalsMacApp/Network.swift Sources/KamalsMacApp/Storage.swift Sources/KamalsMacApp/Insights.swift Sources/KamalsMacApp/StressSafety.swift Sources/KamalsMacApp/Inventory.swift Tests/main.swift .build/TestCore.o -o .build/monitor-tests -framework IOKit -lcups -lsqlite3
.build/monitor-tests

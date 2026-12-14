#!/bin/zsh
set -e
cd "${0:A:h}"
export CLANG_MODULE_CACHE_PATH="$PWD/.build/clang-cache"
export SWIFT_MODULE_CACHE_PATH="$PWD/.build/swift-cache"
mkdir -p .build
clang -O2 -c Thermal.c -o .build/Thermal-test.o
clang -O2 -c Power.c -o .build/Power-test.o
swiftc -framework AppKit -framework CoreLocation -framework IOKit .build/Thermal-test.o .build/Power-test.o Appearance.swift WeatherService.swift Telemetry.swift Tests/main.swift -o .build/noir-tests
.build/noir-tests

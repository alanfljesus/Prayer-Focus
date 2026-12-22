#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
swiftc Shared/PrayerDay.swift Tests/main.swift -o build/check-day
build/check-day

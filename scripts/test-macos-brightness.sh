#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
control=macos/AndroLaunch/Data/Services/ADB/DeviceBrightness.swift
views=macos/AndroLaunch/Presentation/MenuBar/Components/Views
swiftc "$control" macos/Tests/BrightnessTests.swift -o "$out/logic"
"$out/logic"
swiftc "$control" macos/AndroLaunch/Core/Localization/L10n.swift \
    "$views/ToggleMenuItemView.swift" "$views/BrightnessMenuItemView.swift" \
    macos/Tests/BrightnessDragTests.swift -o "$out/drag"
"$out/drag"

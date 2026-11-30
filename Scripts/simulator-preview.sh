#!/usr/bin/env bash
set -euo pipefail
device=$(xcrun simctl list devices available -j | python3 -c '
import json,sys
runtimes=json.load(sys.stdin)["devices"]
for runtime, devices in sorted(runtimes.items(), reverse=True):
    if "iOS-" not in runtime or int(runtime.split("iOS-")[1].split("-")[0]) < 26: continue
    pads=[d for d in devices if "iPad" in d["name"]]
    if pads:
        selected=next((d for d in pads if "13-inch" in d["name"]),pads[0])
        print(selected["udid"])
        break')
test -n "$device"
xcrun simctl bootstatus "$device" -b
xcodebuild -quiet -scheme IslandKit -configuration Debug -destination "id=$device" -derivedDataPath build-sim build
xcrun simctl install "$device" build-sim/Build/Products/Debug-iphonesimulator/IslandKit.app
xcrun simctl status_bar "$device" override --time 9:41
xcrun simctl launch "$device" org.islandkit.editor -AppleLanguages '(zh-Hans)' -AppleLocale zh_CN
sleep 5
mkdir -p output
xcrun simctl io "$device" screenshot output/ipad.png

#!/usr/bin/env bash
set -euo pipefail

runtime=com.apple.CoreSimulator.SimRuntime.iOS-27-0
device_type=com.apple.CoreSimulator.SimDeviceType.iPhone-17
device=$(xcrun simctl create "Weatherglass launch check" "$device_type" "$runtime")
trap 'xcrun simctl delete "$device" || true' EXIT

derived_data="$CM_BUILD_DIR/build/ios/launch-check"
xcodebuild -workspace "$XCODE_WORKSPACE" -scheme "$XCODE_SCHEME" \
  -configuration Release -destination "platform=iOS Simulator,id=$device" \
  -derivedDataPath "$derived_data" CODE_SIGNING_ALLOWED=NO TARGETED_DEVICE_FAMILY=1 \
  -quiet build

xcrun simctl boot "$device"
xcrun simctl bootstatus "$device" -b
xcrun simctl install "$device" "$derived_data/Build/Products/Release-iphonesimulator/App.app"
launch=$(xcrun simctl launch "$device" "$BUNDLE_ID")
echo "$launch"
pid=${launch##*: }
if [[ ! "$pid" =~ ^[0-9]+$ ]]; then
  echo "Simulator launch did not return an app process ID" >&2
  exit 1
fi

for second in {1..30}; do
  sleep 1
  if ! kill -0 "$pid" 2>/dev/null; then
    echo "Weatherglass exited within ${second}s on the iOS 27.0 simulator" >&2
    xcrun simctl spawn "$device" log show --last 1m --predicate 'process == "App"' --style compact || true
    exit 1
  fi
done
xcrun simctl io "$device" screenshot "$CM_BUILD_DIR/build/ios/ios-27-launch.png"
echo "Weatherglass stayed running for 30 seconds on the iOS 27.0 simulator"

---
name: ios-tools
description: >
  Build, run, and manage an Xcode iOS project using Xcode CLI tools (xcodebuild,
  xcrun simctl). Use when the user says "run the app", "build the app", "launch
  the simulator", "install on device", "stop the app", or after making code
  changes when the app should be restarted. Also use when the user wants to list
  available simulators or connected real devices, select a target device, or
  check build errors. Triggers on any request to compile, build, run, deploy,
  restart, or relaunch an iOS app even if not explicitly using those words.
---

# iOS Tools — Build, Run & Device Management

Use Xcode CLI tools to build and run the iOS project on simulators or real devices.
This skill is active whenever the user wants to build, run, stop, restart, or deploy the app.

## Quick Start

1. **Find the project** — locate the `.xcodeproj` or `.xcworkspace` in the repo
2. **List devices** — show available simulators and connected real devices
3. **Select a device** — ask the user if no device is stored in config
4. **Build & run** — build the project and launch it on the chosen device
5. **After code changes** — stop the running app, rebuild, and relaunch automatically

## Step-by-Step Instructions

### 1. Locate the Xcode Project

```bash
find . -name "*.xcworkspace" -not -path "*/Pods/*" | head -5
find . -name "*.xcodeproj" -not -path "*/Pods/*" | head -5
```

Prefer `.xcworkspace` over `.xcodeproj` (CocoaPods or SPM workspaces take precedence).

### 2. List Available Devices

Run the list-devices script to show all options:

```bash
bash .builder/skills/ios-tools/scripts/list-devices.sh
```

This outputs:
- Booted simulators (ready to use immediately)
- All available simulators grouped by iOS version
- Connected real devices (via USB or network)

### 3. Select a Device

- Check `config.json` for a previously saved device selection
- If no config exists, or the saved device is unavailable, ask the user to pick one
- Save the chosen device to `config.json` so future runs skip this step

```json
{
  "deviceId": "UDID-or-simulator-id",
  "deviceName": "iPhone 16 Pro",
  "deviceType": "simulator",
  "scheme": "MyApp",
  "bundleId": "com.example.myapp"
}
```

### 4. Discover Scheme and Bundle ID

```bash
# List schemes
xcodebuild -list -project path/to/App.xcodeproj

# Get bundle ID from project
xcodebuild -showBuildSettings -scheme <scheme> -project path/to/App.xcodeproj | grep PRODUCT_BUNDLE_IDENTIFIER
```

### 5. Boot the Simulator (if needed)

```bash
# Check if already booted
xcrun simctl list devices booted

# Boot it
xcrun simctl boot <DEVICE_UDID>

# Open Simulator.app so the window appears
open -a Simulator
```

### 6. Build the App

```bash
# For simulator
xcodebuild \
  -project path/to/App.xcodeproj \
  -scheme <scheme> \
  -destination "platform=iOS Simulator,id=<DEVICE_UDID>" \
  -configuration Debug \
  build \
  | xcpretty || cat  # fall back to raw output if xcpretty not installed

# For real device
xcodebuild \
  -project path/to/App.xcodeproj \
  -scheme <scheme> \
  -destination "platform=iOS,id=<DEVICE_UDID>" \
  -configuration Debug \
  build
```

Capture and display build errors clearly. If the build fails, stop and show the errors to the user without launching.

### 7. Install and Launch on Simulator

```bash
# Find the built .app
APP_PATH=$(find ~/Library/Developer/Xcode/DerivedData -name "*.app" -path "*Debug-iphonesimulator*" | grep -v ".app/" | head -1)

# Install
xcrun simctl install <DEVICE_UDID> "$APP_PATH"

# Launch
xcrun simctl launch <DEVICE_UDID> <BUNDLE_ID>
```

### 8. Stop the Running App

```bash
# Terminate by bundle ID
xcrun simctl terminate <DEVICE_UDID> <BUNDLE_ID>
```

### 9. After Code Changes — Restart Workflow

When the user requests a code change AND the app is currently running:
1. Apply the code change
2. Terminate the running app: `xcrun simctl terminate <UDID> <BUNDLE_ID>`
3. Rebuild using Step 6
4. Reinstall and relaunch using Step 7
5. Confirm to the user that the app has been restarted

## Device Listing Reference

### Simulators

```bash
# All simulators with their UDIDs
xcrun simctl list devices available --json

# Just booted ones
xcrun simctl list devices booted
```

### Real Devices

```bash
# Lists all connected real devices and simulators
xcrun xctrace list devices
```

Look for lines that do NOT say `Simulator` — those are physical devices.

## Gotchas

- **Workspace vs project**: If a `.xcworkspace` exists (CocoaPods/SPM), always use `-workspace` flag instead of `-project`, otherwise the build will fail with missing dependencies.
- **DerivedData location**: The built `.app` lives in `~/Library/Developer/Xcode/DerivedData`. The path includes a hash — always use `find` rather than hardcoding the path.
- **Simulator must be booted before install**: `xcrun simctl install` fails if the simulator is not yet booted. Always boot first and wait a second.
- **xcpretty optional**: `xcpretty` gives nicer output but may not be installed. Pipe with `|| cat` as fallback.
- **Real device requires signing**: Building for a real device needs a valid provisioning profile and signing identity. If the build fails with signing errors, inform the user they need to configure signing in Xcode.
- **Bundle ID discovery**: If you can't find the bundle ID from build settings, look in `Info.plist` or the `project.pbxproj` file.
- **Multiple schemes**: Large projects have multiple schemes. If there's ambiguity, ask the user which scheme to use and save it to `config.json`.
- **Simulator window**: After booting, open the Simulator app with `open -a Simulator` so the user can see the running app.
- **xcodebuild output is verbose**: Always pipe through `xcpretty` when available. If not, filter for `error:` and `warning:` lines on failure.
- **Stop before rebuild**: Always terminate the app before rebuilding to avoid "app already running" issues.

## Config File

The skill stores state in `.builder/skills/ios-tools/config.json`. If it doesn't exist, prompt the user for the required values and create it before proceeding.

Required fields:
- `deviceId` — simulator UDID or real device UDID
- `deviceName` — human-readable name (for display)
- `deviceType` — `"simulator"` or `"device"`
- `scheme` — Xcode scheme name
- `bundleId` — app bundle identifier

Optional fields:
- `projectPath` — relative path to `.xcodeproj` or `.xcworkspace`
- `configuration` — `"Debug"` (default) or `"Release"`

## Helper Scripts

Use the bundled scripts for common operations:

- `scripts/list-devices.sh` — formatted list of all simulators and real devices

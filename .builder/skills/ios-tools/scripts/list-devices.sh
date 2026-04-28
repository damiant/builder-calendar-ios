#!/bin/bash
# list-devices.sh — List all available iOS simulators and connected real devices

echo ""
echo "=== iOS Simulators ==="
echo ""

# Show booted simulators first
BOOTED=$(xcrun simctl list devices booted 2>/dev/null)
if echo "$BOOTED" | grep -q "iPhone\|iPad"; then
  echo "--- Booted (ready to use) ---"
  echo "$BOOTED" | grep -E "iPhone|iPad" | sed 's/^ *//'
  echo ""
fi

# Show all available simulators grouped by OS
echo "--- All Available Simulators ---"
xcrun simctl list devices available 2>/dev/null | grep -E "-- iOS|iPhone|iPad" | sed 's/^ *//'

echo ""
echo "=== Connected Real Devices ==="
echo ""

# Use xctrace to list real devices (non-simulator lines)
xcrun xctrace list devices 2>/dev/null | grep -v "^=\|Simulator\|^$" | grep -E "\([0-9A-F-]{36}\)" || echo "No real devices connected."

echo ""
echo "Tip: Use the UDID shown in parentheses () when selecting a device."
echo ""

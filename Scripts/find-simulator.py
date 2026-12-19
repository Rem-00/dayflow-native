#!/usr/bin/env python3
"""Print the UDID of the first available iPhone simulator, for CI."""

import json
import subprocess
import sys


def main() -> int:
    raw = subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"])
    data = json.loads(raw)
    for runtime in sorted(data.get("devices", {})):
        for device in data["devices"][runtime]:
            if device.get("isAvailable") and "iPhone" in device.get("name", ""):
                print(device["udid"])
                return 0
    print("No available iPhone simulator found", file=sys.stderr)
    return 1


if __name__ == "__main__":
    sys.exit(main())

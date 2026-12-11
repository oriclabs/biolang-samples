#!/usr/bin/env bash
# Boots the first iPhone simulator of the runner, waits until it is ready,
# and writes udid=<id> to GITHUB_OUTPUT.
set -euo pipefail
udid=$(xcrun simctl list devices available -j |
  python3 -c "import json,sys; d=json.load(sys.stdin)['devices']; print(next(x['udid'] for r,v in d.items() if 'iOS' in r for x in v if x['name'].startswith('iPhone')))")
xcrun simctl boot "$udid"
# Returns when the simulator has finished starting, not only when it was asked to.
xcrun simctl bootstatus "$udid" -b
echo "udid=$udid" >> "$GITHUB_OUTPUT"

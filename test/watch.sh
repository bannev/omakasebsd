#!/bin/sh
#
# Follow the serial console of a running (or the next) test VM.
#
# usage: watch.sh
#
# Run it in a second terminal next to test/run.sh. On macOS,
# "open -a Terminal test/watch.sh" opens it in a new window.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

mkdir -p "$WORK/test"
cd "$WORK/test"
exec tail -n +1 -F install.log boot.log

#!/bin/sh
#
# Follow the serial consoles of the test VM, for runs in progress and later
# ones.
#
# usage: watch.sh
#
# Run it in a second terminal next to test/run.sh.

ROOT=$(cd "$(dirname "$0")/.." && pwd)
. "$ROOT/scripts/lib.sh"

mkdir -p "$WORK/test"
cd "$WORK"
exec tail -n 20 -F test/install.log test/boot.log test/boot-degraded.log

#!/bin/sh
# Follow the ports VM console.
cd "$(dirname "$0")/.." && mkdir -p work/portvm && exec tail -n +1 -F work/portvm/*/install.log work/portvm/*/console.log

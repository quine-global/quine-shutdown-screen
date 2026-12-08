#!/usr/bin/env bash
# Tests the shutdown screen without logging anything out: in a container, on
# a private D-Bus (bus.conf: no service directories, so nothing can be
# activated, plasma-shutdown least of all) and a headless KWin. A stand-in
# editor (editor.py) refuses to close, and a stand-in plasma-shutdown
# (fake_shutdown.py) owns org.kde.Shutdown until it's killed, the way the
# real one quits on a cancel. Screenshots and logs go to test/out/.
#
#   test/run.sh          the editor in a window
#   FS=1 test/run.sh     the editor fullscreen
#
# Needs podman and a GPU at /dev/dri (KWin's screenshots need EGL).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
repo=$(dirname "$here")
podman build -q -t localhost/quine-shutdown-screen-test "$here" >/dev/null
mkdir -p "$here/out"
# SYS_NICE: kwin_wayland carries that file capability, and won't start
# without it.
podman run --rm --cap-add=SYS_NICE --device /dev/dri --security-opt label=disable \
  -e FS="${FS:-}" -v "$repo:/repo:ro" -v "$here/out:/out" \
  localhost/quine-shutdown-screen-test /repo/test/in-container.sh

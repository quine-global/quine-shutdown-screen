#!/usr/bin/env bash
# test/run.sh's container side: the private bus, a headless KWin, the editor
# and the shutdown screen, then a logout that the editor's question
# interrupts and a cancel. Fails if the screen didn't see the logout and the
# cancel, or a window kept keep-above after it.
set -u
T=/repo/test O=/out
rm -f $O/*
export XDG_RUNTIME_DIR=/run/qtest HOME=/tmp/home
mkdir -p -m 700 $XDG_RUNTIME_DIR; mkdir -p $HOME
dbus-daemon --config-file=$T/bus.conf --nofork --nopidfile >$O/bus.log 2>&1 &
sleep 0.5
export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
# KWin is the display, not a client of one.
QT_FORCE_STDERR_LOGGING=1 kwin_wayland --virtual --no-lockscreen --width 1600 --height 900 \
  --socket wl-test >$O/kwin.log 2>&1 &
for _ in $(seq 100); do [ -S $XDG_RUNTIME_DIR/wl-test ] && break; sleep 0.1; done
export WAYLAND_DISPLAY=wl-test QT_QPA_PLATFORM=wayland
shot() { spectacle -b -n -f -o $O/$1.png >/dev/null 2>&1; echo "screenshot: out/$1.png"; }
busctl() { command busctl --user "$@"; }

python3 $T/editor.py >$O/editor.log 2>&1 &
QUINE_SHUTDOWN_SCREEN_DATA=/repo/qml python3 /repo/libexec/shutdown-screen >$O/screen.log 2>&1 &
sleep 3; shot 0-before

python3 $T/fake_shutdown.py >$O/fake.log 2>&1 & fake=$!
sleep 1
# To the stand-in only: never activate (the bus can't anyway).
busctl call --auto-start=no --expect-reply=no org.kde.Shutdown /Shutdown org.kde.Shutdown logoutAndShutdown
sleep 1.5; shot 1-dimmed
# What plasma-shutdown does next: KWin asks the windows to close.
busctl call --timeout=60 org.kde.KWin /Session org.kde.KWin.Session closeWaylandWindows >/dev/null 2>&1 &
sleep 1.5; shot 2-prompt          # the editor's question, above the dim
sleep 5; shot 3-overdue           # the editor itself, still open, above too
kill $fake                        # plasma-shutdown quits: cancelled
sleep 2; shot 4-cancelled

echo 'for (const w of workspace.windowList()) if (w.normalWindow || w.dialog) console.warn("WIN", w.caption, "keepAbove=" + w.keepAbove);' >$O/query.js
busctl call org.kde.KWin /Scripting org.kde.kwin.Scripting loadScript ss $O/query.js query >/dev/null
busctl call org.kde.KWin /Scripting org.kde.kwin.Scripting start
sleep 1

fail=0
grep -q 'logout started: shutdown' $O/screen.log || { echo "FAIL: the screen didn't see the logout"; fail=1; }
grep -q 'logout cancelled' $O/screen.log || { echo "FAIL: the screen didn't see the cancel"; fail=1; }
wins=$(grep -a 'WIN' $O/kwin.log || true)
echo "$wins"
[ -n "$wins" ] || { echo "FAIL: no windows to check"; fail=1; }
! grep -q 'keepAbove=true' <<<"$wins" || { echo "FAIL: a window kept keep-above"; fail=1; }
[ $fail = 0 ] && echo "PASS (look at the screenshots too)"
exit $fail

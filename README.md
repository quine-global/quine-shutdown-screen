# quine-shutdown-screen

Quine Linux's shutdown screen. From Shut Down, Restart or Log Out until the
session ends, every screen dims and shows a spinner with "Shutting down"
(or "Restarting", "Logging out") while apps close, and "Waiting for apps
to close" after 5 seconds. Packaged as one noarch RPM,
`quine-shutdown-screen`, which
[quine-linux](https://forge.in.quineglobal.com/quine-global/quine-linux)'s
image installs.

## Layout

| Here | Installed as |
|---|---|
| `libexec/shutdown-screen` | `/usr/libexec/quine-linux/shutdown-screen` |
| `qml/ShutdownScreen.qml`, `qml/bring-up-prompts.js` | `/usr/share/quine-linux/shutdown-screen/` |
| `systemd/quine-shutdown-screen.service` | `/usr/lib/systemd/user/` (enabled for every user by a preset) |
| `packaging/quine-shutdown-screen.spec` | the RPM |
| `test/` | the test (below); not installed |

## How it works

`quine-shutdown-screen.service` runs `shutdown-screen` (PyQt6, Fedora's)
from login. It has no window until a logout starts.

- **How it knows:** every logout is a call to `org.kde.Shutdown`, however
  it's asked for (the confirmation screen, Kickoff, the power button). D-Bus
  starts `plasma-shutdown` for it. `busctl monitor` shows the helper those
  calls, and which one it was.
- **The screen:** a layer-shell surface on the top layer of every screen
  (`ShutdownScreen.qml`). That's above windows and panels, and below
  notifications, so KWin's "did not close" notification (Cancel Logout /
  Log Out Anyway, after 10 seconds) shows over it. It takes the keyboard,
  and the active window with it, so a fullscreen app drops below it too.
- **Cancelled logouts:** an app can refuse to close, or the user can press
  Cancel Logout. Then `plasma-shutdown` quits, its name goes away, and the
  screen fades out.
- **App prompts stay visible:** a KWin script loaded for the logout
  (`bring-up-prompts.js`) puts what apps ask while closing ("Save
  changes?") above the dim. It asks the helper how far the logout is
  (`com.quineglobal.ShutdownScreen` `Phase`, every half second):
  - `logout`: windows that appear (an app's dialog) come up at once.
  - `closing`: 3 seconds after KWin was asked to close the windows
    (`org.kde.KWin.Session.closeWaylandWindows`, from `plasma-shutdown`),
    windows still open come up too, for apps that ask inside their own
    window (Firefox, libadwaita apps). Windows kept out of the taskbar
    stay put.
  - `idle`, or no answer: the logout was cancelled. The windows lose
    keep-above again, and the script stops.

## Try it

- Without logging out: `/usr/libexec/quine-linux/shutdown-screen --preview
  [shutdown|reboot|logout]`. Esc or a click ends it.
- Turn it off: `systemctl --user mask --now quine-shutdown-screen.service`.
- Its log: `journalctl --user -u quine-shutdown-screen`.

## Testing

`test/run.sh` (`FS=1 test/run.sh` for a fullscreen app) runs the whole
story in a container, on a private D-Bus and a headless KWin, so nothing
in your session is touched. The bus has no service directories, so a call
to `org.kde.Shutdown` can never start the real `plasma-shutdown`:
- A stand-in editor refuses to close.
- A stand-in `plasma-shutdown` owns `org.kde.Shutdown` until it's killed.
- The test calls `logoutAndShutdown`, then has KWin close the windows,
  then cancels.

It fails if the screen didn't see the logout or the cancel, or a window
kept keep-above after the cancel. Screenshots of each step go to
`test/out/`. Look at those too. It needs podman and a GPU at `/dev/dri`.

## Building

`.forgejo/workflows/rpm.yml`, on each push to `main`: the shared
[app-build](https://forge.in.quineglobal.com/quine-global/app-build) action
(kind `noarch`) packages it and uploads it to the forge's `quine` RPM group,
which quine-linux's image installs it from. Nothing to compile.

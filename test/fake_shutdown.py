# test/run.sh's stand-in for plasma-shutdown: owns org.kde.Shutdown on the
# test's private bus until it's killed, as plasma-shutdown does until the
# session ends or the logout is cancelled.
import signal
import sys

from PyQt6.QtCore import QCoreApplication, QTimer
from PyQt6.QtDBus import QDBusConnection

app = QCoreApplication(sys.argv)
if not QDBusConnection.sessionBus().registerService("org.kde.Shutdown"):
    sys.exit("couldn't own org.kde.Shutdown")
print("owning org.kde.Shutdown", flush=True)
signal.signal(signal.SIGTERM, lambda *_: app.quit())
tick = QTimer(interval=200)  # lets Python see SIGTERM
tick.timeout.connect(lambda: None)
tick.start()
app.exec()

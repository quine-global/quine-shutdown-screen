# test/run.sh's stand-in for an app with unsaved changes: closing it asks
# "Save changes?", and it stays open unless told Discard. FS=1: fullscreen.
import os
import sys

from PyQt6.QtWidgets import QApplication, QMainWindow, QMessageBox, QTextEdit


class Editor(QMainWindow):
    def closeEvent(self, event):
        buttons = QMessageBox.StandardButton
        answer = QMessageBox.question(self, "Editor", "Save changes to notes.txt before closing?",
                                      buttons.Save | buttons.Discard | buttons.Cancel)
        event.accept() if answer == buttons.Discard else event.ignore()


app = QApplication(sys.argv)
app.setDesktopFileName("editor")
window = Editor()
window.setWindowTitle("notes.txt - Editor")
window.setCentralWidget(QTextEdit("Unsaved text…"))
window.resize(900, 600)
window.showFullScreen() if os.environ.get("FS") else window.show()
app.exec()

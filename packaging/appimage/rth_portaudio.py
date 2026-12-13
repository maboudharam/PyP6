# PyInstaller runtime hook: sounddevice looks for PortAudio with
# ctypes.util.find_library, which never searches the bundle on Linux.
import ctypes.util
import os
import sys

_bundled = os.path.join(sys._MEIPASS, "libportaudio.so.2")
_find_library = ctypes.util.find_library


def find_library(name):
    if name == "portaudio" and os.path.exists(_bundled):
        return _bundled
    return _find_library(name)


ctypes.util.find_library = find_library

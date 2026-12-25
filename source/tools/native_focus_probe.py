"""Optional Linux Xvfb integration helper for tests/v64_window_journal.gd.

Use only on the isolated loopback display started by the QA launcher. A
small empty fixture window briefly takes focus and gives it back. No key
or mouse events are synthesized and no desktop state is read beyond focus.
"""
from ctypes import CDLL, POINTER, byref, c_char_p, c_int, c_ulong, c_void_p
import os
import re
import sys
from time import sleep

if len(sys.argv) != 2 or not re.fullmatch(r"127\.0\.0\.1:\d+(?:\.\d+)?", os.getenv("DISPLAY", "")):
    raise SystemExit("This fixture requires an isolated loopback Xvfb display and game window ID.")
try:
    target = int(sys.argv[1])
    assert target > 1
except (ValueError, AssertionError):
    raise SystemExit("Invalid game window ID.")

x = CDLL("libX11.so.6")
def bind(name, args, result=c_int):
    proc = getattr(x, name)
    proc.argtypes = args
    proc.restype = result
    return proc

open_display = bind("XOpenDisplay", [c_char_p], c_void_p)
root_window = bind("XDefaultRootWindow", [c_void_p], c_ulong)
create = bind("XCreateSimpleWindow",
              [c_void_p, c_ulong, c_int, c_int, c_int, c_int, c_int, c_ulong, c_ulong], c_ulong)
map_window = bind("XMapWindow", [c_void_p, c_ulong])
set_focus = bind("XSetInputFocus", [c_void_p, c_ulong, c_int, c_ulong])
get_focus = bind("XGetInputFocus", [c_void_p, POINTER(c_ulong), POINTER(c_int)])
sync = bind("XSync", [c_void_p, c_int])
destroy = bind("XDestroyWindow", [c_void_p, c_ulong])
close = bind("XCloseDisplay", [c_void_p])

dpy = open_display(None)
if not dpy:
    raise SystemExit("Could not reach Xvfb.")
other = create(dpy, root_window(dpy), 8, 8, 36, 24, 0, 0, 0)
if not other:
    close(dpy)
    raise SystemExit("Could not create the isolated focus fixture.")

def take(window):
    set_focus(dpy, window, 1, 0)
    sync(dpy, 0)
    current = c_ulong()
    revert = c_int()
    get_focus(dpy, byref(current), byref(revert))
    return current.value == window

try:
    map_window(dpy, other)
    sync(dpy, 0)
    assert take(target), "The game window did not receive focus."
    sleep(.35)
    assert take(other), "X11 did not transfer focus to the fixture window."
    sleep(.7)
    assert take(target), "X11 did not return focus to the game."
finally:
    destroy(dpy, other)
    close(dpy)

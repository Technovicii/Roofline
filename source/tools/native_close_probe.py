"""Send the normal close event to this QA run's isolated X11 game window."""
from ctypes import CDLL, POINTER, Structure, Union, byref, c_char_p, c_int, c_long, c_short, c_ubyte, c_ulong, c_void_p
import os
import re
import sys

if len(sys.argv) != 2 or not re.fullmatch(r"127\.0\.0\.1:\d+(?:\.\d+)?", os.getenv("DISPLAY", "")):
    raise SystemExit("Use the isolated loopback display started by the native QA launcher.")
window = int(sys.argv[1])
if window <= 1:
    raise SystemExit("Invalid game window.")


class MessageData(Union):
    _fields_ = [("b", c_ubyte * 20), ("s", c_short * 10), ("l", c_long * 5)]


class XClientMessage(Structure):
    _fields_ = [
        ("type", c_int), ("serial", c_ulong), ("send_event", c_int),
        ("display", c_void_p), ("window", c_ulong), ("message_type", c_ulong),
        ("format", c_int), ("data", MessageData),
    ]


class XEvent(Union):
    _fields_ = [("client", XClientMessage), ("pad", c_long * 24)]


x = CDLL("libX11.so.6")


def bind(name, args, result=c_int):
    proc = getattr(x, name)
    proc.argtypes = args
    proc.restype = result
    return proc


open_display = bind("XOpenDisplay", [c_char_p], c_void_p)
atom = bind("XInternAtom", [c_void_p, c_char_p, c_int], c_ulong)
protocols = bind("XGetWMProtocols", [c_void_p, c_ulong, POINTER(POINTER(c_ulong)), POINTER(c_int)])
free = bind("XFree", [c_void_p])
send = bind("XSendEvent", [c_void_p, c_ulong, c_int, c_long, POINTER(XEvent)])
sync = bind("XSync", [c_void_p, c_int])
close = bind("XCloseDisplay", [c_void_p])
dpy = open_display(None)
if not dpy:
    raise SystemExit("Failed to reach the isolated QA window.")
try:
    delete_window = atom(dpy, b"WM_DELETE_WINDOW", 1)
    wm_protocols = atom(dpy, b"WM_PROTOCOLS", 1)
    found = POINTER(c_ulong)()
    count = c_int()
    if not (delete_window and wm_protocols and protocols(dpy, window, byref(found), byref(count))):
        raise SystemExit("Game window lacks the expected normal close protocol.")
    try:
        if all(found[i] != delete_window for i in range(count.value)):
            raise SystemExit("The game window explicitly advertised different protocols.")
    finally:
        free(found)
    event = XEvent()
    event.client.type = 33  # ClientMessage
    event.client.display = dpy
    event.client.window = window
    event.client.message_type = wm_protocols
    event.client.format = 32
    event.client.data.l[0] = delete_window
    if not send(dpy, window, 0, 0, byref(event)):
        raise SystemExit("The X11 close event was not dispatched.")
    sync(dpy, 0)
finally:
    close(dpy)

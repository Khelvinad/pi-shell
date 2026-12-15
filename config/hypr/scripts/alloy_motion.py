"""Optional native kernel input batches and canvas inertia with Python fallback."""
import ctypes
import math
import struct
from alloy_query import _NATIVE

EVENT = struct.Struct("llHHi")
MAX_BATCH = 64

class Event(ctypes.Structure):
    _fields_ = [("kind", ctypes.c_uint16), ("code", ctypes.c_uint16), ("value", ctypes.c_int32)]

_batch = _step = None
if _NATIVE is not None:
    try:
        _batch = _NATIVE.pi_input_batch
        _batch.argtypes = [ctypes.c_int, ctypes.POINTER(Event), ctypes.c_size_t]
        _batch.restype = ctypes.c_ssize_t
    except AttributeError:
        _batch = None
    try:
        _step = _NATIVE.pi_glide_step
        _step.argtypes = [ctypes.c_double] * 4 + [ctypes.POINTER(ctypes.c_double)]
        _step.restype = ctypes.c_int
    except AttributeError:
        _step = None

def input_events(fd, native=True):
    if native and _batch is not None and EVENT.size == 24:
        buf = (Event * MAX_BATCH)()
        while True:
            count = _batch(fd.fileno(), buf, len(buf))
            if count == -2:
                break  # unsupported ABI; nothing consumed
            if count <= 0 or count > len(buf):
                return  # removed device, EOF, or invalid read; rediscovery handles it
            for i in range(count):
                event = buf[i]
                yield event.kind, event.code, event.value
    # Retain the original event-sized Python buffered read.
    while True:
        try:
            data = fd.read(EVENT.size)
        except OSError:
            return
        if not data or len(data) != EVENT.size:
            return
        _, _, kind, code, value = EVENT.unpack(data)
        yield kind, code, value

def glide_step(vx, vy, friction, dt, native=True):
    if native and _step is not None:
        out = (ctypes.c_double * 4)()
        if _step(vx, vy, friction, dt, out) == 0:
            return tuple(out)
    f = math.exp(-friction * dt)
    return vx * (1 - f) / friction, vy * (1 - f) / friction, vx * f, vy * f

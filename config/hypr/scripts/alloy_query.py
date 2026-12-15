"""Bounded read-only Hyprland IPC, with optional Rust implementation.

No shell commands, no mutation retries. The original hyprctl query is the
fallback if native or direct socket access fails.
"""
import ctypes
import json
import os
import socket
import subprocess
import threading
from pathlib import Path

COMMANDS = frozenset(("monitors", "clients", "activewindow", "activeworkspace", "cursorpos"))
LIMIT = 4 * 1024 * 1024
NATIVE_LIMIT = 256 * 1024
_LOCAL = threading.local()
_NATIVE = None
def native_library_path():
    override = os.environ.get("PI_CORE_LIB")
    if override == "off":
        return None
    if override:
        return Path(override).expanduser().resolve()
    # Only use the explicit build output in this checkout, not a search path.
    root = Path(__file__).resolve().parents[3]
    candidate = root / "core/target/release/libpi_core.so"
    return candidate if (root / "core/Cargo.toml").is_file() and candidate.is_file() else None

if (native_path := native_library_path()) is not None:
    try:
        lib = ctypes.CDLL(str(native_path))
        lib.pi_hypr_query.argtypes = [ctypes.c_char_p, ctypes.c_char_p, ctypes.c_void_p, ctypes.c_size_t]
        lib.pi_hypr_query.restype = ctypes.c_ssize_t
        _NATIVE = lib
    except (OSError, AttributeError):
        pass

def socket_path():
    root = os.environ.get("XDG_RUNTIME_DIR") or f"/run/user/{os.getuid()}"
    signature = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if not signature or "/" in signature or signature in (".", ".."):
        raise OSError("missing or invalid Hyprland instance signature")
    return str(Path(root) / "hypr" / signature / ".socket.sock")

def _native_query(path, command):
    if _NATIVE is None:
        raise OSError("native core not enabled")
    buf = getattr(_LOCAL, "buf", None)
    if buf is None:
        buf = _LOCAL.buf = ctypes.create_string_buffer(NATIVE_LIMIT)
    length = _NATIVE.pi_hypr_query(os.fsencode(path), command.encode(), buf, len(buf))
    if length < 0 or length > len(buf):
        raise OSError("native query failed")
    return json.loads(buf.raw[:length])

def _socket_query(path, command):
    chunks = []
    size = 0
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as sock:
        sock.settimeout(0.1)
        sock.connect(path)
        sock.sendall(("j/" + command).encode())
        while True:
            data = sock.recv(65536)
            if not data:
                break
            size += len(data)
            if size > LIMIT:
                raise OSError("oversized Hyprland response")
            chunks.append(data)
    return json.loads(b"".join(chunks))

def direct_json(command):
    if command not in COMMANDS:
        raise ValueError("unsupported read-only query")
    path = socket_path()
    if _NATIVE is not None:
        try:
            return _native_query(path, command)
        except (OSError, ValueError):
            pass
    return _socket_query(path, command)

def query_json(command):
    if command not in COMMANDS:
        raise ValueError("unsupported read-only query")
    try:
        return direct_json(command)
    except (OSError, ValueError):
        result = subprocess.run(["hyprctl", command, "-j"], capture_output=True, timeout=0.1, check=True)
        return json.loads(result.stdout)

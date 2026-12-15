"""Unit tests for read-only query fallback; no running compositor required."""
import json
from pathlib import Path
import sys
import unittest
from unittest.mock import patch, MagicMock

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/hypr/scripts"))
import alloy_query as q
import hypr_ipc as ipc

class QueryTests(unittest.TestCase):
    def test_native_disabled(self):
        import os
        with patch.dict(os.environ, {"PI_CORE_LIB": "off"}):
            self.assertIsNone(q.native_library_path())

    @patch.object(ipc, "direct_json", return_value={"x":1, "y":2})
    def test_shared_helper_direct(self, direct):
        self.assertEqual(ipc.hyprctl_json(["cursorpos"]), {"x":1,"y":2})
        direct.assert_called_once_with("cursorpos")

    @patch.object(ipc, "direct_json", side_effect=OSError)
    @patch.object(ipc, "_run")
    def test_shared_helper_preserves_fallback(self, run, direct):
        run.return_value = MagicMock(stdout="")
        self.assertIsNone(ipc.hyprctl_json(["monitors"], timeout=2))
        run.assert_called_once_with(["monitors","-j"], timeout=2)

    def test_rejects_mutation(self):
        with self.assertRaises(ValueError):
            q.query_json("dispatch")

    @patch.object(q, "socket_path", return_value="/tmp/pi-test")
    @patch.object(q, "_socket_query", return_value=[{"id": 1}])
    def test_direct(self, direct, _path):
        with patch.object(q, "_NATIVE", None):
            self.assertEqual(q.query_json("clients"), [{"id": 1}])
        direct.assert_called_once_with("/tmp/pi-test", "clients")

    @patch.object(q, "socket_path", return_value="/tmp/pi-test")
    @patch.object(q, "_socket_query", side_effect=OSError)
    @patch.object(q.subprocess, "run")
    def test_fallback(self, run, _direct, _path):
        run.return_value = MagicMock(stdout=b'{"id": 2}')
        with patch.object(q, "_NATIVE", None):
            self.assertEqual(q.query_json("activeworkspace"), {"id": 2})
        self.assertEqual(run.call_args.args[0], ["hyprctl", "activeworkspace", "-j"])

if __name__ == "__main__":
    unittest.main()

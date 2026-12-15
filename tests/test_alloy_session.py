from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/hypr/scripts"))
import alloy_session as s

def client(**overrides):
    return dict({"initialClass": "test", "initialTitle": "doc", "workspace": {"id": 1},
                 "at": [10, 20], "size": [300, 200], "floating": True, "address": "0xabc"}, **overrides)

class SessionTests(unittest.TestCase):
    def test_roundtrip_plan(self):
        saved = s.make_snapshot([client()])
        self.assertEqual(len(s.plan(saved, [client()])), 2)
    def test_no_guess_for_duplicate(self):
        saved = s.make_snapshot([client()])
        self.assertEqual(s.plan(saved, [client(), client(address="0xdef")]), [])
    def test_rejects_special(self):
        self.assertEqual(s.make_snapshot([client(workspace={"id": -99})]), [])
    def test_workspace_opt_in(self):
        saved = s.make_snapshot([client(workspace={"id": 2})])
        self.assertEqual(s.plan(saved, [client()]), [])
        self.assertEqual(len(s.plan(saved, [client()], True)), 3)
    def test_bad_address(self):
        self.assertEqual(s.plan(s.make_snapshot([client()]), [client(address='0xabc"; bad')]), [])
    def test_bad_record(self):
        saved = s.make_snapshot([client()])
        saved[0]["size"] = [-1, 5]
        self.assertEqual(s.plan(saved, [client()]), [])

if __name__ == "__main__":
    unittest.main()

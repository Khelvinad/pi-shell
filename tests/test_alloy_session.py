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
    def test_invalid_layout_names(self):
        for name in ("../escape", "/tmp/escape", "a/b", "a" * 49, ".hidden"):
            with self.subTest(name=name), self.assertRaises(ValueError):
                s.location(name)

    def test_named_layout_isolated(self):
        import os
        import tempfile
        from unittest.mock import patch
        with tempfile.TemporaryDirectory() as tmp, patch.dict(os.environ, {"XDG_STATE_HOME": tmp}):
            self.assertEqual(s.location().name, "layout.json")
            self.assertEqual(s.location("development"), Path(tmp) / "pi-shell/layouts/development.json")
            self.assertNotEqual(s.location("development"), s.location("gaming"))

    def test_reopened_title_changes(self):
        saved = s.make_snapshot([client()])
        new = client(address="0xdef", initialTitle="new document")
        matched = s.new_window_matches(saved, [], [new], {"test":{"test"}})
        self.assertEqual(matched, {"test":{"0xdef"}})
        self.assertEqual(len(s.plan(saved,[new],reopened=matched)),2)
        self.assertEqual(s.new_window_matches(saved,[new],[new],{"test":{"test"}}),{})
        self.assertEqual(s.new_window_matches(saved,[],[new,client(address="0xaaa")],{"test":{"test"}}),{})

    def test_reopened_class_alias(self):
        saved = s.make_snapshot([client()])
        new = client(address="0xdef",initialClass="alias",initialTitle="blank")
        matched = s.new_window_matches(saved,[],[new],{"test":{"test","alias"}})
        self.assertEqual(len(s.plan(saved,[new],reopened=matched)),2)

    def test_bad_record(self):
        saved = s.make_snapshot([client()])
        saved[0]["size"] = [-1, 5]
        self.assertEqual(s.plan(saved, [client()]), [])

if __name__ == "__main__":
    unittest.main()

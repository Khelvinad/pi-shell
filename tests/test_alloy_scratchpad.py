from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/hypr/scripts"))
import alloy_scratchpad as s

def client(address="0xabc", workspace=1, name="1", **overrides):
    return dict({"address": address, "workspace": {"id": workspace, "name": name},
                 "title": "Editor", "mapped": True}, **overrides)

class ScratchpadTests(unittest.TestCase):
    def test_store(self):
        result = s.expression("store", "notes", "0xabc", [client()])
        self.assertIn('workspace = "special:pi-alloy-notes"', result)
        self.assertIn('address:0xabc', result)

    def test_toggle_requires_nonempty(self):
        with self.assertRaises(ValueError):
            s.expression("toggle", "notes", "", [client()])
        self.assertEqual(s.expression("toggle", "notes", "", [
            client(workspace=-99, name="special:pi-alloy-notes")]),
            'hl.dsp.workspace.toggle_special("pi-alloy-notes")')

    def test_release(self):
        clients = [client(workspace=-99, name="special:pi-alloy-notes")]
        self.assertIn("workspace = 2", s.expression("release", "notes", "0xabc", clients, 2))
        with self.assertRaises(ValueError):
            s.expression("release", "other", "0xabc", clients, 2)

    def test_validation(self):
        for name in ('../oops', 'a"b', '', 'a'*33):
            with self.subTest(name=name), self.assertRaises(ValueError):
                s.pad_name(name)
        with self.assertRaises(ValueError):
            s.expression("store", "notes", '0xabc";oops', [client()])
        with self.assertRaises(ValueError):
            s.expression("store", "notes", "0xabc", [client(pinned=True)])

    def test_candidates_exclude_default_special(self):
        self.assertEqual(len(s.candidates([client(), client("0xdef", -99, "special")])), 1)

if __name__ == "__main__":
    unittest.main()

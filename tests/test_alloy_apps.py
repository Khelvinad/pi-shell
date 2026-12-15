from pathlib import Path
import sys
import tempfile
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/hypr/scripts"))
import alloy_apps as a

class AppRestoreTests(unittest.TestCase):
    def test_unique_and_running(self):
        p = Path("/usr/share/applications/editor.desktop")
        cat = [(p, {"editor", "example.editor"})]
        self.assertEqual(a.launch_plan([{"app": "Editor"}], [], cat), [p])
        self.assertEqual(a.launch_plan([{"app": "Editor"}], [{"class":"example.editor"}], cat), [])
        self.assertEqual(a.launch_plan([{"app": "Editor"}], [], cat + [(Path("/other.desktop"), {"editor"})]), [])

    def test_user_hidden_overrides_system(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            user, system = root / "user", root / "system"
            user.mkdir(); system.mkdir()
            (user / "editor.desktop").write_text("[Desktop Entry]\nHidden=true\n")
            (system / "editor.desktop").write_text("[Desktop Entry]\nType=Application\nExec=editor\n")
            self.assertEqual(a.desktop_catalog([user, system]), [])

    def test_catalog_has_exact_class(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "editor.desktop"
            p.write_text("[Desktop Entry]\nType=Application\nExec=editor %F\nStartupWMClass=ExampleEditor\n")
            self.assertEqual(a.desktop_catalog([Path(d)]), [(p, {"editor", "exampleeditor"})])

if __name__ == "__main__":
    unittest.main()

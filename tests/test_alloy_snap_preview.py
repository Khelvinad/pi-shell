import sys
import unittest
from pathlib import Path
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"config/hypr/scripts"))
from alloy_snap_preview import preview_rect

class SnapPreviewTests(unittest.TestCase):
    def test_monitor_local_clip(self):
        m={"name":"external","x":-1920,"y":0,"width":1920,"height":1080,"scale":1}
        self.assertEqual(preview_rect([m],{"x":-20,"y":100},(-200,50,300,100)),("external",1720,50,200,100))
    def test_outside(self):
        m={"name":"internal","x":0,"y":0,"width":1920,"height":1080,"scale":2}
        self.assertIsNone(preview_rect([m],{"x":1000,"y":100},(0,0,100,100)))
    def test_invalid_monitor(self):
        self.assertIsNone(preview_rect([{}],{"x":0,"y":0},(0,0,100,100)))

if __name__=="__main__": unittest.main()

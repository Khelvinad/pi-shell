import sys
import unittest
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/hypr/scripts"))
from alloy_zones import geometry, rows, workarea, edge_zone

class ZoneTests(unittest.TestCase):
    def setUp(self):
        self.monitor = {"id": 0, "name": "test", "scale": 1, "x": -1920, "y": 0,
                        "width": 1920, "height": 1080, "reserved":[0,32,0,48]}

    def test_halves_and_reserved_area(self):
        self.assertEqual(workarea(self.monitor), (-1920,32,1920,1000))
        self.assertEqual(geometry(self.monitor,"left",8), (-1912,40,944,984))
        self.assertEqual(geometry(self.monitor,"right",8), (-952,40,944,984))

    def test_fractional_and_rotated(self):
        m = dict(self.monitor, width=1920, height=1080, transform=1, scale=1.5, reserved=[0,0,0,0])
        self.assertEqual(workarea(m),(-1920,0,720,1280))

    def test_edge_zones(self):
        for cursor, zone in [((-1919,1),"topLeft"),((-1,500),"right"),((-1900,500),"left"),
                             ((-960,0),"full"),((-1,1079),"bottomRight")]:
            self.assertEqual(edge_zone([self.monitor], {"x":cursor[0],"y":cursor[1]})[1],zone)
        self.assertIsNone(edge_zone([self.monitor],{"x":-960,"y":500}))
        self.assertIsNone(edge_zone([self.monitor],{"x":0,"y":0}))

    def test_reject_invalid(self):
        with self.assertRaises(ValueError): geometry(self.monitor,"bad")
        with self.assertRaises(ValueError): geometry(self.monitor,"left",-1)

    def test_only_eligible_floating_windows(self):
        c = {"address":"0xabc","workspace":{"id":1},"floating":True,"monitor":0}
        self.assertEqual(len(rows([c,dict(c,floating=False),dict(c,fullscreen=True)], [self.monitor])),1)

if __name__ == "__main__":
    unittest.main()

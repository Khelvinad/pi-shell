import os
import sys
import unittest
import math
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/hypr/scripts"))
import alloy_motion as m

class NativeTests(unittest.TestCase):
    def setUp(self):
        if m._batch is None or m._step is None:
            if os.environ.get("PI_CORE_REQUIRE_NATIVE") == "1":
                self.fail("compiled native motion functions unavailable")
            self.skipTest("native library not built or enabled")

    def test_native_input_batch_matches_fallback(self):
        expected = [(1,125,1),(2,0,-17),(2,1,4),(0,0,0),(1,125,0)]
        raw = b"".join(m.EVENT.pack(1,2,*event) for event in expected)
        for native in (False,True):
            read, write = os.pipe()
            with os.fdopen(write,"wb") as out:
                out.write(raw)
            with os.fdopen(read,"rb") as fd:
                self.assertEqual(list(m.input_events(fd,native=native)),expected)

    def test_inertia_parity(self):
        for vx,vy in ((1200,-800),(0,0),(-5,3000)):
            for friction in (1.0,4.0,15.0):
                for dt in (.001,.016,.05):
                    old=m.glide_step(vx,vy,friction,dt,native=False)
                    new=m.glide_step(vx,vy,friction,dt,native=True)
                    for x,y in zip(old,new):
                        self.assertTrue(math.isclose(x,y,abs_tol=1e-10,rel_tol=1e-12))

if __name__ == "__main__":
    unittest.main()

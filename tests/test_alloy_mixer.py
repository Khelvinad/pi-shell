from pathlib import Path
import sys
import unittest
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "config/quickshell/scripts"))
import alloy_mixer as m

class MixerTests(unittest.TestCase):
    def test_average_and_identity(self):
        row = {"index":4, "properties":{"application.name":"Editor","object.serial":"8"},
               "mute":False,"volume":{"left":{"value_percent":"40%"},"right":{"value_percent":"60%"}}}
        streams = m.stream_rows([row])
        self.assertEqual(streams[0]["volume"],50)
        token = streams[0]["token"]
        self.assertEqual(m.set_stream(streams,4,token,"volume",75),["set-sink-input-volume","4","75%"])
        self.assertEqual(m.set_stream(streams,4,token,"mute",1),["set-sink-input-mute","4","1"])
        with self.assertRaises(ValueError): m.set_stream(streams,4,"different","volume",75)
        with self.assertRaises(ValueError): m.set_stream(streams,4,token,"volume",101)

    def test_invalid_stream(self):
        self.assertEqual(m.stream_rows([{},{"index":1,"volume":{"x":{"value_percent":"oops"}}}]),[])

if __name__ == "__main__":
    unittest.main()

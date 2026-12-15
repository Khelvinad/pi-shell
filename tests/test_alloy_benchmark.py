from pathlib import Path
import sys
import unittest
sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"benchmarks"))
import compare

class BenchmarkTests(unittest.TestCase):
    def test_concurrent_and_missing(self):
        rows=[{"name":"quickshell","elapsed_s":"1","cpu_percent":"5","rss_kib":"1024","pss_kib":"800","swap_pss_kib":"100"},
              {"name":"quickshell","elapsed_s":"1","cpu_percent":"","rss_kib":"512","pss_kib":"400","swap_pss_kib":""},
              {"name":"quickshell","elapsed_s":"2","cpu_percent":"10","rss_kib":"1024","pss_kib":"800","swap_pss_kib":"200"}]
        out=compare.summarize(rows)["quickshell"]
        self.assertEqual(out["cpu_percent"]["known"],1)
        self.assertEqual(out["rss_kib"]["mean"],1280)
        self.assertEqual(out["pss_plus_swap_kib"]["known"],1)
        self.assertEqual(out["pss_plus_swap_kib"]["mean"],1000)

if __name__ == "__main__":
    unittest.main()

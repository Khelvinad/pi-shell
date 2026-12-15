#!/usr/bin/env python3
"""Compare two matched sampler CSVs. Missing values are never treated as zero."""
import argparse
import csv
import math
from collections import defaultdict
from statistics import mean

METRICS = ("cpu_percent", "rss_kib", "pss_kib", "swap_pss_kib", "pss_plus_swap_kib")

def numeric(raw):
    try:
        v = float(raw)
        return v if math.isfinite(v) and v >= 0 else None
    except (TypeError, ValueError):
        return None

def summarize(rows):
    grouped = defaultdict(list)
    for r in rows:
        name, elapsed = r.get("name"), numeric(r.get("elapsed_s"))
        if not name or elapsed is None:
            continue
        values = {m:numeric(r.get(m)) for m in METRICS[:-1]}
        pss, swap = values["pss_kib"], values["swap_pss_kib"]
        values["pss_plus_swap_kib"] = pss + swap if pss is not None and swap is not None else None
        grouped[(name, elapsed)].append(values)
    # Sum concurrent processes of the same name per sample; omit an aggregate
    # when any contributing process has inaccessible values for that metric.
    per_name = defaultdict(lambda: defaultdict(list))
    for (name, _), values in grouped.items():
        for m in METRICS:
            parts = [v[m] for v in values]
            per_name[name][m].append(sum(parts) if all(v is not None for v in parts) else None)
    result = {}
    for name, metrics in per_name.items():
        result[name] = {}
        for m, samples in metrics.items():
            known = [v for v in samples if v is not None]
            result[name][m] = {"mean":mean(known) if known else None, "peak":max(known) if known else None,
                               "known":len(known), "total":len(samples)}
    return result

def load(path):
    with open(path, newline="", encoding="utf-8") as f:
        rows = csv.DictReader(f)
        if not {"name","elapsed_s","cpu_percent","rss_kib","pss_kib","swap_pss_kib"} <= set(rows.fieldnames or []):
            raise ValueError("not an Alloy sampler CSV")
        return summarize(rows)

def fmt(d, metric):
    if not d or d["mean"] is None:
        return "n/a"
    div = 1 if metric == "cpu_percent" else 1024
    return f'{d["mean"]/div:.2f}/{d["peak"]/div:.2f} ({d["known"]}/{d["total"]})'

def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("baseline"); p.add_argument("candidate")
    args = p.parse_args()
    try:
        a,b = load(args.baseline),load(args.candidate)
    except (OSError, ValueError) as exc:
        p.error(str(exc))
    print("Mean/peak (valid samples/total); CPU = % of one core, memory = MiB.")
    print("PSS+SwapPss is a logical footprint, not physical RAM. Compare matched workloads only.")
    for name in sorted(set(a)|set(b)):
        print(f"\n{name}")
        for m in METRICS:
            left,right = a.get(name,{}).get(m),b.get(name,{}).get(m)
            delta = "n/a"
            if left and right and left["mean"] is not None and right["mean"] is not None and left["mean"] != 0:
                delta = f'{100*(right["mean"]-left["mean"])/left["mean"]:+.1f}%'
            print(f"  {m:<19} {fmt(left,m):>24} -> {fmt(right,m):>24}  {delta}")
if __name__ == "__main__":
    main()

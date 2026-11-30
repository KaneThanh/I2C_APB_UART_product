"""Validate each seed's xUnit inventory before writing the combined CSV."""
import csv
import sys
import xml.etree.ElementTree as ET
from pathlib import Path


def main(seeds):
    expected = ["test_" + p.lower().replace(".", "_") for p in
                Path("../../pub_hid_tb/suites/public.txt").read_text().split()]
    rows = []
    for seed in seeds:
        cases = ET.parse(f"results/{seed}/results.xml").findall(".//testcase")
        if sorted(c.get("name") for c in cases) != sorted(expected):
            raise ValueError(f"Seed {seed} has an incomplete or duplicate test inventory")
        for case in cases:
            props = {p.get("name"): p.get("value") for p in case.findall("properties/property")}
            if props.get("random_seed") != seed or props["sim_time_unit"] != "ns":
                raise ValueError(f"Unexpected seed or time unit in {case.attrib}")
            failed = any(case.find(tag) is not None for tag in ("error", "failure", "skipped"))
            sim_ns = float(props["sim_time_duration"])
            rows.append((seed, case.get("name"), "FAIL" if failed else "PASS", f"{sim_ns:.3f}"))
    with Path("results/summary.csv").open("w", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(("seed", "test", "status", "sim_time_ns"))
        writer.writerows(rows)
    return int(any(row[2] == "FAIL" for row in rows))


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))

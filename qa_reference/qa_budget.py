"""Measures how far generation can overrun its time budget (QA-owned).

Runs generate() with small limits for every level and records
overrun = wall time - limit for every timed-out call. Seeds are
derive_seed(0xB0D6E700 + level_index, k). Writes reports/budget_report.json.
"""
import json
import statistics
import time

from sudoku_ref import LEVELS, GenStats, derive_seed, generate

LIMITS_MS = [1, 2, 5, 10, 25, 50, 100]
PER = 40


def main():
    out = {"limits_ms": LIMITS_MS, "per_level_and_limit": PER, "levels": {}}
    all_over = []
    for li, lvl in enumerate(LEVELS):
        over, timeouts, finished = [], 0, 0
        for lim in LIMITS_MS:
            for k in range(PER):
                st = GenStats()
                t0 = time.perf_counter()
                r = generate(derive_seed(0xB0D6E700 + li, k * 31 + lim), lvl,
                             stats=st, time_limit=lim / 1000)
                el = (time.perf_counter() - t0) * 1000
                if r is None:
                    assert st.timed_out, "None without timeout"
                    timeouts += 1
                    over.append(el - lim)
                else:
                    finished += 1
                    assert el <= lim + 1000, "finished far beyond limit"
        all_over += over
        out["levels"][lvl] = {
            "timeouts": timeouts, "finished_in_time": finished,
            "overrun_ms_mean": round(statistics.mean(over), 3) if over else None,
            "overrun_ms_p99": round(sorted(over)[int(0.99 * (len(over) - 1))], 3) if over else None,
            "overrun_ms_max": round(max(over), 3) if over else None,
        }
        print(lvl, out["levels"][lvl], flush=True)
    out["overrun_ms_max_all"] = round(max(all_over), 3)
    out["implementation"] = "Python oracle (CPython), solver poll every 256 nodes, grader poll per finder"
    json.dump(out, open("reports/budget_report.json", "w"), indent=1)
    print("MAX overrun ms", out["overrun_ms_max_all"])


if __name__ == "__main__":
    main()

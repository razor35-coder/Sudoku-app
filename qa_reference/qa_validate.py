"""Independent QA validation of the generator (QA & Test Engineer).

Uses an independently written set-based solver (no bitmasks, different
search order) as the uniqueness oracle, and the reference grader in
check mode as the soundness oracle. Writes qa_report.json.

Run: python3 qa_validate.py [per_level]
"""
import json
import statistics
import sys
import time

from sudoku_ref import (LEVELS, LEVEL_CFG, MEDIUM_MAX_GIVENS, GenStats,
                        classify, generate, grade)


def independent_count(grid, limit=2):
    """Set-based DFS choosing the cell with fewest options (ties: last cell)."""
    cells = list(grid)
    rows = [set(cells[r * 9:(r + 1) * 9]) - {0} for r in range(9)]
    cols = [set(cells[c::9]) - {0} for c in range(9)]
    boxes = [set() for _ in range(9)]
    for i, v in enumerate(cells):
        if v:
            boxes[(i // 27) * 3 + (i % 9) // 3].add(v)
    found = 0

    def dfs():
        nonlocal found
        best = None
        for i in range(80, -1, -1):
            if cells[i] == 0:
                b = (i // 27) * 3 + (i % 9) // 3
                opts = set(range(1, 10)) - rows[i // 9] - cols[i % 9] - boxes[b]
                if best is None or len(opts) < len(best[1]):
                    best = (i, opts)
                    if not opts:
                        return
        if best is None:
            found += 1
            return
        i, opts = best
        b = (i // 27) * 3 + (i % 9) // 3
        for v in sorted(opts, reverse=True):
            cells[i] = v
            rows[i // 9].add(v); cols[i % 9].add(v); boxes[b].add(v)
            dfs()
            rows[i // 9].discard(v); cols[i % 9].discard(v); boxes[b].discard(v)
            cells[i] = 0
            if found >= limit:
                return

    dfs()
    return found


def main():
    per_level = int(sys.argv[1]) if len(sys.argv) > 1 else 25
    report = {"per_level": per_level, "levels": {}, "failures": []}
    for lvl in LEVELS:
        times, attempts, scores, givens = [], [], [], []
        for k in range(per_level):
            seed = (k * 2654435761 + 12345) & 0xFFFFFFFF
            st = GenStats()
            t = time.time()
            r = generate(seed, lvl, stats=st)
            times.append(time.time() - t)
            attempts.append(st.attempts)
            if r is None:
                report["failures"].append([lvl, seed, "generation failed"])
                continue
            g, sol = r["givens"], r["solution"]
            errs = []
            if independent_count(g) != 1:
                errs.append("not unique (independent oracle)")
            if any(g[i] and g[i] != sol[i] for i in range(81)):
                errs.append("givens disagree with solution")
            if any((g[i] == 0) != (g[80 - i] == 0) for i in range(81)):
                errs.append("not symmetric")
            try:
                gr = grade(g, sol, check=True)
            except AssertionError as e:
                errs.append(f"unsound step {e}")
                gr = None
            cnt = r["givens_count"]
            if gr is not None and classify(gr, cnt) != lvl:
                errs.append("misclassified")
            _, lo, hi = LEVEL_CFG[lvl]
            if hi and not lo <= cnt <= hi:
                errs.append("givens out of bounds")
            if lvl == "medium" and cnt > MEDIUM_MAX_GIVENS:
                errs.append("medium too many givens")
            r2 = generate(seed, lvl)
            if r2["givens"] != g:
                errs.append("non-deterministic")
            if errs:
                report["failures"].append([lvl, seed, errs])
            scores.append(r["score"])
            givens.append(cnt)
        report["levels"][lvl] = {
            "mean_attempts": round(statistics.mean(attempts), 1),
            "max_attempts": max(attempts),
            "py_mean_ms": round(statistics.mean(times) * 1000),
            "py_max_ms": round(max(times) * 1000),
            "givens_min_median_max": [min(givens), statistics.median(givens), max(givens)],
            "score_min_median_max": [min(scores), statistics.median(scores), max(scores)],
        }
        print(lvl, report["levels"][lvl], flush=True)
    report["verdict"] = "PASS" if not report["failures"] else "FAIL"
    json.dump(report, open("qa_report.json", "w"), indent=1)
    print("VERDICT", report["verdict"], report["failures"][:5])


if __name__ == "__main__":
    main()

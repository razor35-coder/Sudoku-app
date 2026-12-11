"""Phase 0 acceptance: large-scale, reproducible engine validation (QA-owned).

Runs >= 100,000 generator attempts across all six levels with fixed,
derivable seeds and checks every produced puzzle:

  * uniqueness with the engine solver AND an independent set-based solver,
  * independent-solver solution == engine solution,
  * soundness of every logical step (solution-checked grading),
  * classification == requested level, givens bounds, 180 deg symmetry,
  * no backtracking needed (technique set solves it),
  * deterministic reproduction (2 % sample re-generated),
  * puzzle-ID collisions (same id, different givens) and duplicate puzzles,
  * generation timeout protection (per-puzzle wall-clock budget).

Also: hint audit on simulated play, unconstrained control group, memory.
Failing cases are written to reports/failing_seeds.json with everything
needed to reproduce them: (level, k, seed).

Usage:  python3 qa_scale.py [--scale 1.0] [--workers 2]
Seed of puzzle k for level L:  derive_seed(0x5EED0000 + level_index, k)
"""
from __future__ import annotations

import argparse
import collections
import json
import os
import random
import resource
import statistics
import time
from multiprocessing import Pool

from qa_validate import independent_count
from sudoku_ref import (ENGINE_VERSION, LEVEL_CFG, LEVELS, MEDIUM_MAX_GIVENS, TECH, GenStats,
                        Rng, Solver, classify, derive_seed, generate, grade,
                        hint, puzzle_id, test_attempt_streams_injective, to_str)

# Puzzles per level chosen so that the expected attempt total is >= 100k
# (pilot means: hard 6.5, expert 12.9, master 15.1 attempts per puzzle).
PLAN = {"beginner": 16700, "easy": 16700, "medium": 16700,
        "hard": 2700, "expert": 1350, "master": 1150}
TIME_LIMIT_S = 30.0
CHUNK = 100
HINT_AUDIT_EVERY = 40        # every 40th puzzle gets a full hint-play audit
DETERMINISM_EVERY = 50       # every 50th puzzle is regenerated and compared


def seed_for(level: str, k: int) -> int:
    return derive_seed(0x5EED0000 + LEVELS.index(level), k)


def audit_hints(givens, solution, rnd: random.Random):
    """Plays the puzzle using only hints. Injects wrong entries and wrong
    notes to exercise those branches. Returns (per_technique_counts, errors)."""
    values = list(givens)
    notes = [0] * 81
    counts = collections.Counter()
    errors = []
    for _ in range(400):
        # occasionally inject a wrong entry or a wrong note
        r = rnd.random()
        empties = [i for i in range(81) if values[i] == 0]
        if not empties:
            break
        injected = None
        if r < 0.05:
            c = rnd.choice(empties)
            values[c] = solution[c] % 9 + 1
            injected = ("entry", c)
        elif r < 0.10:
            c = rnd.choice(empties)
            notes[c] = 0x1FF & ~(1 << (solution[c] - 1))
            injected = ("notes", c)
        h = hint(solution, values, notes)
        if h is None:
            errors.append("hint None on unsolved board")
            break
        k = h["kind"]
        counts[k if k in ("incorrectEntry", "incorrectNotes", "reveal") else h["tech"]] += 1
        if injected and injected[0] == "entry":
            if k != "incorrectEntry" or values[h["cell"]] == solution[h["cell"]]:
                errors.append(f"wrong entry not flagged {injected}")
            values[h["cell"]] = 0  # player fixes it
            continue
        if k == "incorrectEntry":
            errors.append("incorrectEntry without wrong entry")
            break
        if k == "incorrectNotes":
            c = h["cell"]
            if injected != ("notes", c) or (notes[c] >> (solution[c] - 1)) & 1:
                errors.append(f"bad incorrectNotes {c}")
            notes[c] = 0
            continue
        if injected and injected[0] == "notes":
            errors.append(f"wrong notes not flagged {injected}")
            notes[injected[1]] = 0
        if k == "reveal":
            errors.append("reveal needed on generated puzzle")
            values[h["cell"]] = h["digit"]
            continue
        cands = h["cands"]
        if h["place"]:
            c, d = h["place"]
            if givens[c] or values[c] or d != solution[c] or not (cands[c] >> (d - 1)) & 1:
                errors.append(f"bad placement {h['tech']} {c} {d}")
        for c, d in h["elim"]:
            if values[c] or d == solution[c] or not (cands[c] >> (d - 1)) & 1:
                errors.append(f"bad elimination {h['tech']} {c} {d}")
            # independent check: placing d must make the puzzle unsolvable
            trial = list(values)
            trial[c] = d
            if independent_count(trial, 1) != 0:
                errors.append(f"elimination not independently refuted {c} {d}")
        lt = h["leads_to"]
        if lt is None:
            errors.append("logical step leads nowhere")
            break
        c, d = lt
        if d != solution[c] or values[c]:
            errors.append(f"bad leads_to {c} {d}")
        values[c] = d
        notes[c] = 0
        if errors:
            break
    if any(v == 0 for v in values) and not errors:
        errors.append("hint play did not finish")
    return counts, errors


def run_chunk(task):
    level, ks = task
    solver = Solver()
    recs, fails, ids = [], [], []
    hint_counts = collections.Counter()
    hint_audits = 0
    for k in ks:
        seed = seed_for(level, k)
        st = GenStats()
        t0 = time.perf_counter()
        r = generate(seed, level, stats=st, time_limit=TIME_LIMIT_S)
        gen_ms = (time.perf_counter() - t0) * 1000
        if r is None:
            fails.append({"level": level, "k": k, "seed": seed,
                          "errors": ["timeout" if st.timed_out else "budget exhausted"],
                          "attempts": st.attempts})
            recs.append({"level": level, "attempts": st.attempts, "ok": False, "gen_ms": gen_ms})
            continue
        g, sol = r["givens"], r["solution"]
        errs = []
        # uniqueness: engine + independent
        if solver.count_solutions(g, 2) != 1:
            errs.append("engine: not unique")
        if independent_count(g, 2) != 1:
            errs.append("independent: not unique")
        t1 = time.perf_counter()
        es = solver.solve(g)
        solve_ms = (time.perf_counter() - t1) * 1000
        if es != sol:
            errs.append("engine solution != generator solution")
        if any(g[i] and g[i] != sol[i] for i in range(81)):
            errs.append("givens disagree with solution")
        if any((g[i] == 0) != (g[80 - i] == 0) for i in range(81)):
            errs.append("not symmetric")
        t2 = time.perf_counter()
        try:
            gr = grade(g, sol, check=True)
        except AssertionError as e:
            errs.append(f"unsound step {e}")
            gr = None
        grade_ms = (time.perf_counter() - t2) * 1000
        cnt = r["givens_count"]
        needs_bt = gr is None or not gr.solved
        if needs_bt:
            errs.append("requires backtracking")
        elif classify(gr, cnt) != level:
            errs.append(f"misclassified as {classify(gr, cnt)}")
        _, lo, hi = LEVEL_CFG[level]
        if hi and not lo <= cnt <= hi:
            errs.append("givens out of bounds")
        if level == "medium" and cnt > MEDIUM_MAX_GIVENS:
            errs.append("medium givens > 31")
        if k % DETERMINISM_EVERY == 0:
            r2 = generate(seed, level)
            if r2 is None or r2["givens"] != g:
                errs.append("non-deterministic")
        if k % HINT_AUDIT_EVERY == 0:
            hc, he = audit_hints(g, sol, random.Random(seed))
            hint_counts.update(hc)
            hint_audits += 1
            errs += [f"hint: {e}" for e in he]
        if errs:
            fails.append({"level": level, "k": k, "seed": seed, "errors": errs})
        pid = puzzle_id(g)
        ids.append((pid, to_str(g)))
        recs.append({
            "level": level, "ok": True, "attempts": st.attempts, "gen_ms": gen_ms,
            "solve_ms": solve_ms, "grade_ms": grade_ms, "empties": 81 - cnt,
            "score": r["score"], "hardest": r["hardest"],
            "steps": len(gr.steps) if gr else 0,
            "techs": dict(gr.counts) if gr else {},
            "max_tier": gr.max_tier if gr else None,
            "tier3_steps": gr.tier_count(3) if gr else 0,
            "tier1_steps": gr.tier_count(1) if gr else 0,
            "tier2_steps": gr.tier_count(2) if gr else 0,
            "hidden_singles": gr.counts.get("hiddenSingle", 0) if gr else 0,
            "backtracking": needs_bt,
        })
    rss_kb = resource.getrusage(resource.RUSAGE_SELF).ru_maxrss
    return level, recs, fails, ids, dict(hint_counts), hint_audits, rss_kb


def control_group(n=3000):
    """Unconstrained minimal symmetric puzzles: how many need backtracking."""
    s = Solver()
    tiers = collections.Counter()
    for k in range(n):
        rng = Rng(derive_seed(0xC0117201, k))
        sol = s.random_solution(rng)
        g = list(sol)
        order = list(range(41))
        rng.shuffle(order)
        for i in order:
            rem = [i] if i == 80 - i else [i, 80 - i]
            sv = [g[x] for x in rem]
            for x in rem:
                g[x] = 0
            if s.count_solutions(g, 2) != 1:
                for x, v in zip(rem, sv):
                    g[x] = v
        gr = grade(g, sol, check=True)
        tiers["backtracking" if not gr.solved else f"tier{gr.max_tier}"] += 1
    return {"n": n, "distribution": dict(tiers),
            "pct_backtracking": round(100 * tiers["backtracking"] / n, 2)}


def pct(xs, p):
    xs = sorted(xs)
    return xs[min(len(xs) - 1, int(round((len(xs) - 1) * p)))] if xs else 0


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--scale", type=float, default=1.0)
    ap.add_argument("--workers", type=int, default=os.cpu_count() or 2)
    a = ap.parse_args()
    os.makedirs("reports", exist_ok=True)
    assert test_attempt_streams_injective()  # REG-001 guard
    tasks = []
    for lvl in LEVELS:
        n = max(1, int(PLAN[lvl] * a.scale))
        for s in range(0, n, CHUNK):
            tasks.append((lvl, list(range(s, min(n, s + CHUNK)))))
    random.Random(1).shuffle(tasks)  # balance cost across workers
    t0 = time.time()
    recs, fails, ids = [], [], []
    hint_counts, hint_audits, max_rss = collections.Counter(), 0, 0
    with Pool(a.workers) as pool:
        for i, (lvl, r, f, d, hc, ha, rss) in enumerate(pool.imap_unordered(run_chunk, tasks), 1):
            recs += r; fails += f; ids += d
            hint_counts.update(hc); hint_audits += ha; max_rss = max(max_rss, rss)
            if i % 20 == 0 or i == len(tasks):
                att = sum(x["attempts"] for x in recs)
                print(f"[{time.time() - t0:7.0f}s] chunks {i}/{len(tasks)} puzzles {len(recs)} "
                      f"attempts {att} failures {len(fails)}", flush=True)
                json.dump(fails, open("reports/failing_seeds.json", "w"), indent=1)

    # ID collisions / duplicates
    by_id = collections.defaultdict(set)
    for pid, gs in ids:
        by_id[pid].add(gs)
    collisions = {k: sorted(v) for k, v in by_id.items() if len(v) > 1}
    dup_puzzles = sum(1 for pid, gs in ids) - len(by_id)

    levels = {}
    for lvl in LEVELS:
        R = [x for x in recs if x["level"] == lvl]
        ok = [x for x in R if x["ok"]]
        techs = collections.Counter()
        uses = collections.Counter()
        for x in ok:
            techs.update(x["techs"])
            uses.update({t: 1 for t in x["techs"]})
        hardest = collections.Counter(x["hardest"] for x in ok)
        e = [x["empties"] for x in ok]
        def dist(key, src=ok, nd=1):
            xs = [x[key] for x in src]
            return {"mean": round(statistics.mean(xs), nd), "p10": round(pct(xs, .1), nd),
                    "p50": round(pct(xs, .5), nd), "p90": round(pct(xs, .9), nd),
                    "min": round(min(xs), nd), "max": round(max(xs), nd)}
        levels[lvl] = {
            "dist": {"logical_steps": dist("steps"), "score": dist("score"),
                     "empty_cells": dist("empties"), "hidden_singles": dist("hidden_singles"),
                     "tier1_steps": dist("tier1_steps", nd=2), "tier2_steps": dist("tier2_steps", nd=2),
                     "tier3_steps": dist("tier3_steps", nd=2),
                     "logical_solve_ms": dist("grade_ms", nd=2), "exact_solve_ms": dist("solve_ms", nd=3),
                     "generation_ms": dist("gen_ms", src=R)},
            "rejected_attempts": sum(x["attempts"] for x in R) - len(ok),
            "puzzles": len(ok),
            "attempts": sum(x["attempts"] for x in R),
            "attempts_mean": round(statistics.mean(x["attempts"] for x in R), 2),
            "attempts_max": max(x["attempts"] for x in R),
            "empty_cells_mean": round(statistics.mean(e), 2),
            "empty_cells_min": min(e), "empty_cells_max": max(e),
            "logical_steps_mean": round(statistics.mean(x["steps"] for x in ok), 2),
            "score_mean": round(statistics.mean(x["score"] for x in ok), 1),
            "score_min": min(x["score"] for x in ok), "score_max": max(x["score"] for x in ok),
            "tier3_steps_mean": round(statistics.mean(x["tier3_steps"] for x in ok), 2),
            "pct_requiring_backtracking": round(100 * sum(x["backtracking"] for x in ok) / len(ok), 3),
            "gen_ms_mean": round(statistics.mean(x["gen_ms"] for x in R), 1),
            "gen_ms_p95": round(pct([x["gen_ms"] for x in R], 0.95), 1),
            "gen_ms_max": round(max(x["gen_ms"] for x in R), 1),
            "logical_solve_ms_mean": round(statistics.mean(x["grade_ms"] for x in ok), 2),
            "exact_solve_ms_mean": round(statistics.mean(x["solve_ms"] for x in ok), 3),
            "hardest_technique_pct": {t: round(100 * c / len(ok), 2) for t, c in hardest.most_common()},
            "technique_use_pct_of_puzzles": {t: round(100 * c / len(ok), 2)
                                             for t, c in sorted(uses.items(), key=lambda kv: TECH[kv[0]])},
            "technique_steps_per_puzzle": {t: round(c / len(ok), 3)
                                           for t, c in sorted(techs.items(), key=lambda kv: TECH[kv[0]])},
        }
    t_ctrl = time.time()
    ctrl = control_group(int(3000 * min(1.0, a.scale * 10)))
    report = {
        "engine_version": ENGINE_VERSION,
        "generated_utc": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
        "implementation": "Python oracle (CPython %s)" % os.sys.version.split()[0],
        "seed_formula": "derive_seed(0x5EED0000 + level_index, k)",
        "time_limit_s": TIME_LIMIT_S,
        "total_attempts": sum(x["attempts"] for x in recs),
        "total_puzzles": sum(1 for x in recs if x["ok"]),
        "rejected_attempts": sum(x["attempts"] for x in recs) - sum(1 for x in recs if x["ok"]),
        "independent_solver": {"checked": sum(1 for x in recs if x["ok"]),
                               "not_unique": sum(1 for f in fails for e in f["errors"] if e.startswith("independent"))},
        "failures": len(fails),
        "id_collisions": collisions,
        "duplicate_puzzles": dup_puzzles,
        "hint_audit": {"puzzles_played": hint_audits, "hints_by_kind": dict(hint_counts.most_common())},
        "control_group_unconstrained": ctrl,
        "max_rss_mb_per_worker": round(max_rss / 1024, 1),
        "wall_time_s": round(time.time() - t0),
        "control_group_s": round(time.time() - t_ctrl),
        "levels": levels,
        "verdict": "PASS" if not fails and not collisions and dup_puzzles == 0 else "FAIL",
    }
    json.dump(report, open("reports/scale_report.json", "w"), indent=1)
    json.dump(fails, open("reports/failing_seeds.json", "w"), indent=1)
    print(json.dumps({k: v for k, v in report.items() if k != "levels"}, indent=1))
    for lvl, v in levels.items():
        print(lvl, {k: v[k] for k in ("puzzles", "attempts", "empty_cells_mean",
                                      "logical_steps_mean", "gen_ms_mean", "pct_requiring_backtracking")})


if __name__ == "__main__":
    main()

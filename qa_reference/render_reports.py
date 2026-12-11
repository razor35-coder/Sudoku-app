"""Renders calibration/performance tables from reports/scale_report.json into
docs between <!-- BEGIN:x --> / <!-- END:x --> markers, so the numbers in
the docs are never typed by hand."""
import json
import re

R = json.load(open("reports/scale_report.json"))
L = R["levels"]
ORDER = ["beginner", "easy", "medium", "hard", "expert", "master"]
NAMES = {"fullHouse": "Full House", "nakedSingle": "Naked Single", "hiddenSingle": "Hidden Single",
         "lockedPointing": "Pointing", "lockedClaiming": "Claiming", "nakedPair": "Naked Pair",
         "hiddenPair": "Hidden Pair", "nakedTriple": "Naked Triple", "xWing": "X-Wing",
         "hiddenTriple": "Hidden Triple", "nakedQuad": "Naked Quad", "hiddenQuad": "Hidden Quad",
         "skyscraper": "Skyscraper", "twoStringKite": "2-String Kite", "xyWing": "XY-Wing",
         "swordfish": "Swordfish", "xyzWing": "XYZ-Wing", "jellyfish": "Jellyfish"}


def calibration():
    rows = ["| Level | Puzzles | Attempts | Empty cells avg (min–max) | Logical steps avg | Tier-3 steps avg | Score avg (min–max) | Logical solve ms avg | Requiring backtracking |",
            "|---|---|---|---|---|---|---|---|---|"]
    for l in ORDER:
        v = L[l]
        rows.append(f"| {l.title()} | {v['puzzles']:,} | {v['attempts']:,} | {v['empty_cells_mean']} ({v['empty_cells_min']}–{v['empty_cells_max']}) | "
                    f"{v['logical_steps_mean']} | {v['tier3_steps_mean']} | {v['score_mean']} ({v['score_min']}–{v['score_max']}) | "
                    f"{v['logical_solve_ms_mean']} | {v['pct_requiring_backtracking']} % |")
    return "\n".join(rows)


def techniques():
    techs = list(NAMES)
    head = "| Technique | " + " | ".join(l.title() for l in ORDER) + " |"
    rows = [head, "|---|" + "---|" * len(ORDER)]
    for t in techs:
        cells = []
        for l in ORDER:
            u = L[l]["technique_use_pct_of_puzzles"].get(t)
            cells.append("—" if u is None else f"{u} %")
        rows.append(f"| {NAMES[t]} | " + " | ".join(cells) + " |")
    return "\n".join(rows)


def hardest():
    rows = ["| Level | Hardest technique required (share of puzzles) |", "|---|---|"]
    for l in ORDER:
        h = L[l]["hardest_technique_pct"]
        rows.append(f"| {l.title()} | " + ", ".join(f"{NAMES[t]} {p} %" for t, p in h.items()) + " |")
    return "\n".join(rows)


def performance():
    rows = ["| Level | Attempts/puzzle avg (max) | Generation ms avg | p95 | max | Exact solve ms avg | Logical solve ms avg |",
            "|---|---|---|---|---|---|---|"]
    for l in ORDER:
        v = L[l]
        rows.append(f"| {l.title()} | {v['attempts_mean']} ({v['attempts_max']}) | {v['gen_ms_mean']} | {v['gen_ms_p95']} | {v['gen_ms_max']} | "
                    f"{v['exact_solve_ms_mean']} | {v['logical_solve_ms_mean']} |")
    return "\n".join(rows)


def summary():
    c = R["control_group_unconstrained"]
    h = R["hint_audit"]
    return "\n".join([
        f"- Generated: **{R['total_attempts']:,} attempts → {R['total_puzzles']:,} puzzles** ({R['implementation']}, {R['generated_utc']}).",
        f"- Failures: **{R['failures']}**; ID collisions: **{len(R['id_collisions'])}**; duplicate puzzles: **{R['duplicate_puzzles']}**; verdict **{R['verdict']}**.",
        f"- Hint audit: {h['puzzles_played']:,} puzzles played to completion with hints only (with injected wrong entries/notes); hints by kind: "
        + ", ".join(f"{k} {v:,}" for k, v in h["hints_by_kind"].items()) + ".",
        f"- Control group (unconstrained minimal symmetric puzzles, n={c['n']:,}): {c['pct_backtracking']} % need techniques beyond the set (would require backtracking); distribution {c['distribution']}.",
        f"- Peak RSS per worker process: {R['max_rss_mb_per_worker']} MB; wall time {R['wall_time_s']} s on 2 cores.",
    ])


def distribution():
    rows = ["| Level | Metric | mean | p10 | p50 | p90 | min | max |", "|---|---|---|---|---|---|---|---|"]
    labels = [("logical_steps", "Logical solving steps"), ("score", "Technique-weighted score"),
              ("empty_cells", "Empty cells"), ("hidden_singles", "Hidden singles required"),
              ("tier1_steps", "Tier-1 steps"), ("tier2_steps", "Tier-2 steps"), ("tier3_steps", "Tier-3 steps"),
              ("logical_solve_ms", "Logical solve ms (oracle)"), ("generation_ms", "Generation ms (oracle)")]
    for l in ORDER:
        d = L[l]["dist"]
        for k, name in labels:
            v = d[k]
            rows.append(f"| {l.title()} | {name} | {v['mean']} | {v['p10']} | {v['p50']} | {v['p90']} | {v['min']} | {v['max']} |")
    return "\n".join(rows)


def final_numbers():
    ind = R["independent_solver"]
    return "\n".join([
        "| Item | Value |", "|---|---|",
        f"| Final engine version | {R['engine_version']} |",
        f"| Total generator attempts | {R['total_attempts']:,} |",
        f"| Accepted puzzles | {R['total_puzzles']:,} |",
        f"| Rejected attempts (did not meet the requested level) | {R['rejected_attempts']:,} |",
        f"| Validation failures | {R['failures']} |",
        f"| Duplicate puzzles | {R['duplicate_puzzles']} |",
        f"| Puzzle-ID collisions | {len(R['id_collisions'])} |",
        f"| Independent solver | {ind['checked']:,} puzzles checked, {ind['not_unique']} not unique |",
        f"| Verdict | {R['verdict']} |",
        f"| Run | {R['implementation']}, {R['generated_utc']}, wall {R['wall_time_s']} s |",
    ])


def budget():
    try:
        b = json.load(open("reports/budget_report.json"))
    except FileNotFoundError:
        return "_budget report not generated_"
    rows = [f"Limits tested: {b['limits_ms']} ms, {b['per_level_and_limit']} calls per level and limit ({b['implementation']}).", "",
            "| Level | Timed out | Finished in time | Overrun mean ms | p99 ms | max ms |", "|---|---|---|---|---|---|"]
    for l in ORDER:
        v = b["levels"][l]
        rows.append(f"| {l.title()} | {v['timeouts']} | {v['finished_in_time']} | {v['overrun_ms_mean']} | {v['overrun_ms_p99']} | {v['overrun_ms_max']} |")
    rows.append(f"\n**Maximum overrun over all timed-out calls: {b['overrun_ms_max_all']} ms.**")
    return "\n".join(rows)


BLOCKS = {"budget": budget,"distribution": distribution, "final_numbers": final_numbers,"calibration": calibration, "techniques": techniques, "hardest": hardest,
          "performance": performance, "summary": summary}

for path in ["../docs/architecture/DIFFICULTY_MODEL.md", "../docs/architecture/PERFORMANCE_REPORT.md",
             "../docs/process/PHASE0_ACCEPTANCE_REPORT.md"]:
    try:
        s = open(path).read()
    except FileNotFoundError:
        continue
    for name, fn in BLOCKS.items():
        s = re.sub(rf"(<!-- BEGIN:{name} -->)\n.*?\n?(<!-- END:{name} -->)",
                   lambda m, fn=fn: m.group(1) + "\n" + fn() + "\n" + m.group(2), s, flags=re.S)
    open(path, "w").write(s)
    print("rendered", path)

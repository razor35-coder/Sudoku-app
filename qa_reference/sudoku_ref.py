"""Reference implementation of the Sudoku engine (QA oracle).

This file mirrors lib/src/engine/*.dart algorithm-for-algorithm, including
PRNG, iteration order and tie-breaking, so that both implementations produce
bit-identical puzzles for the same (seed, difficulty). It is used to:
  * validate algorithms empirically (soundness, uniqueness, determinism),
  * calibrate difficulty thresholds,
  * emit golden vectors consumed by test/engine/golden_vectors_test.dart.
"""
from __future__ import annotations

ENGINE_VERSION = 3
ALL = 0x1FF
MASK32 = 0xFFFFFFFF

# ---------------------------------------------------------------- geometry
ROW = [i // 9 for i in range(81)]
COL = [i % 9 for i in range(81)]
BOX = [(i // 27) * 3 + (i % 9) // 3 for i in range(81)]
UNITS = []
for r in range(9):
    UNITS.append([r * 9 + c for c in range(9)])
for c in range(9):
    UNITS.append([r * 9 + c for r in range(9)])
for b in range(9):
    br, bc = (b // 3) * 3, (b % 3) * 3
    UNITS.append([(br + i) * 9 + bc + j for i in range(3) for j in range(3)])
PEERS = []
for i in range(81):
    s = set(UNITS[ROW[i]]) | set(UNITS[9 + COL[i]]) | set(UNITS[18 + BOX[i]])
    s.discard(i)
    PEERS.append(sorted(s))
PEER_SET = [set(p) for p in PEERS]


def popcount(m: int) -> int:
    return bin(m).count("1")


def digits_of(m: int):
    return [d + 1 for d in range(9) if m >> d & 1]


def sees(a: int, b: int) -> bool:
    return a != b and (ROW[a] == ROW[b] or COL[a] == COL[b] or BOX[a] == BOX[b])


# ---------------------------------------------------------------- PRNG
def imul32(a: int, b: int) -> int:
    return (a * b) & MASK32


def fmix32(h: int) -> int:
    """MurmurHash3 finalizer: a bijection on 32-bit integers."""
    h &= MASK32
    h ^= h >> 16
    h = imul32(h, 0x85EBCA6B)
    h ^= h >> 13
    h = imul32(h, 0xC2B2AE35)
    h ^= h >> 16
    return h


def _rotl(x: int, k: int) -> int:
    return ((x << k) | (x >> (32 - k))) & MASK32


class Rng:
    """xoshiro128** (4 x 32-bit state). Portable 32-bit arithmetic.

    Rng(seed)                -> general purpose stream for one seed.
    Rng.for_attempt(s, a)    -> generator attempt stream; the state is an
                                injective function of (s, a), so distinct
                                pairs never share a stream (REG-001).
    """

    def __init__(self, seed: int, salt: int = 0):
        seed &= MASK32
        salt &= MASK32
        self.s = [fmix32(seed ^ 0x9E3779B9), fmix32(seed ^ 0x7F4A7C15),
                  fmix32(salt ^ 0x85EBCA6B), fmix32(salt ^ 0xC2B2AE35)]
        if not any(self.s):
            self.s[0] = 1

    @classmethod
    def for_attempt(cls, seed: int, attempt: int) -> "Rng":
        return cls(seed, attempt + 1)

    def next_u32(self) -> int:
        s = self.s
        result = imul32(_rotl(imul32(s[1], 5), 7), 9)
        t = (s[1] << 9) & MASK32
        s[2] ^= s[0]
        s[3] ^= s[1]
        s[1] ^= s[2]
        s[0] ^= s[3]
        s[2] ^= t
        s[3] = _rotl(s[3], 11)
        return result

    def next_int(self, n: int) -> int:
        return (self.next_u32() * n) >> 32

    def shuffle(self, lst: list) -> None:
        for i in range(len(lst) - 1, 0, -1):
            j = self.next_int(i + 1)
            lst[i], lst[j] = lst[j], lst[i]


def derive_seed(seed: int, salt: int) -> int:
    """Non-linear 32-bit seed derivation (used for seed schedules such as
    daily challenges and QA plans, not for attempt streams)."""
    return fmix32((seed ^ fmix32((salt + 0x632BE5AB) & MASK32)) & MASK32)


# ---------------------------------------------------------------- solver
class SolverBudgetExceeded(Exception):
    """Raised when a single search exceeds its node budget."""


class Cancelled(Exception):
    """Cooperative cancellation (mirror of OperationCancelled)."""


POLL = 256  # solver polls cancel every POLL nodes (power of two)


class Solver:
    """Bitmask backtracking with MRV."""

    def __init__(self):
        self.nodes = 0
        self.cancel = None

    def _poll(self):
        if self.cancel is not None and (self.nodes & (POLL - 1)) == 0 and self.cancel():
            raise Cancelled()

    def _setup(self, grid):
        rows = [0] * 9
        cols = [0] * 9
        boxes = [0] * 9
        for i, v in enumerate(grid):
            if v:
                bit = 1 << (v - 1)
                if rows[ROW[i]] & bit or cols[COL[i]] & bit or boxes[BOX[i]] & bit:
                    return None
                rows[ROW[i]] |= bit
                cols[COL[i]] |= bit
                boxes[BOX[i]] |= bit
        return rows, cols, boxes

    def count_solutions(self, grid, limit=2, out=None, node_limit=None):
        g = list(grid)
        st = self._setup(g)
        if st is None:
            return 0
        rows, cols, boxes = st
        count = [0]
        start_nodes = self.nodes

        def rec():
            self.nodes += 1
            self._poll()
            if node_limit is not None and self.nodes - start_nodes > node_limit:
                raise SolverBudgetExceeded()
            best, best_mask, best_n = -1, 0, 10
            for i in range(81):
                if g[i] == 0:
                    m = ~(rows[ROW[i]] | cols[COL[i]] | boxes[BOX[i]]) & ALL
                    n = popcount(m)
                    if n < best_n:
                        best, best_mask, best_n = i, m, n
                        if n == 0:
                            return False
                        if n == 1:
                            break
            if best == -1:
                count[0] += 1
                if out is not None and count[0] == 1:
                    out[:] = g
                return count[0] >= limit
            r, c, b = ROW[best], COL[best], BOX[best]
            for d in range(9):
                bit = 1 << d
                if best_mask & bit:
                    g[best] = d + 1
                    rows[r] |= bit; cols[c] |= bit; boxes[b] |= bit
                    stop = rec()
                    rows[r] &= ~bit; cols[c] &= ~bit; boxes[b] &= ~bit
                    g[best] = 0
                    if stop:
                        return True
            return False

        rec()
        return count[0]

    def solve(self, grid):
        out = [0] * 81
        n = self.count_solutions(grid, 1, out)
        return out if n >= 1 else None

    def random_solution(self, rng: Rng):
        g = [0] * 81
        rows = [0] * 9; cols = [0] * 9; boxes = [0] * 9

        def rec():
            self.nodes += 1
            self._poll()
            best, best_mask, best_n = -1, 0, 10
            for i in range(81):
                if g[i] == 0:
                    m = ~(rows[ROW[i]] | cols[COL[i]] | boxes[BOX[i]]) & ALL
                    n = popcount(m)
                    if n < best_n:
                        best, best_mask, best_n = i, m, n
                        if n == 0:
                            return False
                        if n == 1:
                            break
            if best == -1:
                return True
            ds = digits_of(best_mask)
            rng.shuffle(ds)
            r, c, b = ROW[best], COL[best], BOX[best]
            for d in ds:
                bit = 1 << (d - 1)
                g[best] = d
                rows[r] |= bit; cols[c] |= bit; boxes[b] |= bit
                if rec():
                    return True
                rows[r] &= ~bit; cols[c] &= ~bit; boxes[b] &= ~bit
                g[best] = 0
            return False

        rec()
        return g


# ---------------------------------------------------------------- techniques
# name, tier, score
TECH = {
    "fullHouse": (0, 4),
    "nakedSingle": (0, 4),
    "hiddenSingle": (0, 14),
    "lockedPointing": (1, 50),
    "lockedClaiming": (1, 50),
    "nakedPair": (1, 60),
    "hiddenPair": (1, 70),
    "nakedTriple": (2, 80),
    "xWing": (2, 100),
    "hiddenTriple": (2, 100),
    "nakedQuad": (2, 120),
    "hiddenQuad": (2, 150),
    "skyscraper": (3, 130),
    "twoStringKite": (3, 150),
    "xyWing": (3, 160),
    "swordfish": (3, 160),
    "xyzWing": (3, 180),
    "jellyfish": (3, 200),
}


class Step:
    __slots__ = ("tech", "place", "elim")

    def __init__(self, tech, place=None, elim=None):
        self.tech = tech
        self.place = place  # (cell, digit) or None
        self.elim = elim or []  # list of (cell, digit)


class Board:
    def __init__(self, givens):
        self.v = list(givens)
        self.c = [0] * 81
        for i in range(81):
            if self.v[i] == 0:
                used = 0
                for p in PEERS[i]:
                    if self.v[p]:
                        used |= 1 << (self.v[p] - 1)
                self.c[i] = ~used & ALL

    def place(self, i, d):
        self.v[i] = d
        self.c[i] = 0
        bit = 1 << (d - 1)
        for p in PEERS[i]:
            self.c[p] &= ~bit

    def apply(self, st: Step):
        if st.place:
            self.place(*st.place)
        for i, d in st.elim:
            self.c[i] &= ~(1 << (d - 1))

    def solved(self):
        return all(self.v)

    def broken(self):
        return any(self.v[i] == 0 and self.c[i] == 0 for i in range(81))


def _combos(items, k, start=0):
    if k == 0:
        yield []
        return
    for i in range(start, len(items) - k + 1):
        for rest in _combos(items, k - 1, i + 1):
            yield [items[i]] + rest


def find_full_house(b):
    for u in UNITS:
        empty = [i for i in u if b.v[i] == 0]
        if len(empty) == 1 and popcount(b.c[empty[0]]) == 1:
            i = empty[0]
            return Step("fullHouse", (i, digits_of(b.c[i])[0]))
    return None


def find_naked_single(b):
    for i in range(81):
        if b.v[i] == 0 and popcount(b.c[i]) == 1:
            return Step("nakedSingle", (i, digits_of(b.c[i])[0]))
    return None


def find_hidden_single(b):
    for u in UNITS:
        for d in range(9):
            bit = 1 << d
            pos = [i for i in u if b.v[i] == 0 and b.c[i] & bit]
            if len(pos) == 1:
                return Step("hiddenSingle", (pos[0], d + 1))
    return None


def find_locked(b):
    # pointing: box -> line
    for bx in range(9):
        u = UNITS[18 + bx]
        for d in range(9):
            bit = 1 << d
            pos = [i for i in u if b.v[i] == 0 and b.c[i] & bit]
            if len(pos) < 2:
                continue
            for line_of, base in ((ROW, 0), (COL, 9)):
                if all(line_of[p] == line_of[pos[0]] for p in pos):
                    line = UNITS[base + line_of[pos[0]]]
                    el = [(i, d + 1) for i in line
                          if BOX[i] != bx and b.v[i] == 0 and b.c[i] & bit]
                    if el:
                        return Step("lockedPointing", None, el)
    # claiming: line -> box
    for ui in range(18):
        u = UNITS[ui]
        for d in range(9):
            bit = 1 << d
            pos = [i for i in u if b.v[i] == 0 and b.c[i] & bit]
            if len(pos) < 2:
                continue
            if all(BOX[p] == BOX[pos[0]] for p in pos):
                pset = set(u)
                el = [(i, d + 1) for i in UNITS[18 + BOX[pos[0]]]
                      if i not in pset and b.v[i] == 0 and b.c[i] & bit]
                if el:
                    return Step("lockedClaiming", None, el)
    return None


NAKED_NAMES = {2: "nakedPair", 3: "nakedTriple", 4: "nakedQuad"}
HIDDEN_NAMES = {2: "hiddenPair", 3: "hiddenTriple", 4: "hiddenQuad"}


def find_naked_subset(b, k):
    for u in UNITS:
        cells = [i for i in u if b.v[i] == 0 and 2 <= popcount(b.c[i]) <= k]
        if len(cells) < k:
            continue
        for combo in _combos(cells, k):
            m = 0
            for i in combo:
                m |= b.c[i]
            if popcount(m) != k:
                continue
            cs = set(combo)
            el = []
            for i in u:
                if i not in cs and b.v[i] == 0 and b.c[i] & m:
                    for d in digits_of(b.c[i] & m):
                        el.append((i, d))
            if el:
                return Step(NAKED_NAMES[k], None, el)
    return None


def find_hidden_subset(b, k):
    for u in UNITS:
        empties = [i for i in u if b.v[i] == 0]
        if len(empties) <= k:
            continue
        pos = {}
        for d in range(9):
            bit = 1 << d
            p = [i for i in empties if b.c[i] & bit]
            if 2 <= len(p) <= k:
                pos[d] = p
        ds = sorted(pos)
        if len(ds) < k:
            continue
        for combo in _combos(ds, k):
            cells = sorted(set().union(*[pos[d] for d in combo]))
            if len(cells) != k:
                continue
            keep = 0
            for d in combo:
                keep |= 1 << d
            el = []
            for i in cells:
                extra = b.c[i] & ~keep
                for d in digits_of(extra):
                    el.append((i, d))
            if el:
                return Step(HIDDEN_NAMES[k], None, el)
    return None


FISH_NAMES = {2: "xWing", 3: "swordfish", 4: "jellyfish"}


def find_fish(b, n):
    for d in range(9):
        bit = 1 << d
        for orient in (0, 1):  # 0: base rows / cover cols, 1: base cols / cover rows
            lines = []
            for li in range(9):
                u = UNITS[li if orient == 0 else 9 + li]
                pos = [i for i in u if b.v[i] == 0 and b.c[i] & bit]
                if 2 <= len(pos) <= n:
                    covers = 0
                    for i in pos:
                        covers |= 1 << (COL[i] if orient == 0 else ROW[i])
                    lines.append((li, covers))
            if len(lines) < n:
                continue
            for combo in _combos(lines, n):
                cov = 0
                for _, cm in combo:
                    cov |= cm
                if popcount(cov) != n:
                    continue
                base = {li for li, _ in combo}
                el = []
                for x in range(9):
                    if not cov >> x & 1:
                        continue
                    u = UNITS[9 + x] if orient == 0 else UNITS[x]
                    for i in u:
                        line = ROW[i] if orient == 0 else COL[i]
                        if line not in base and b.v[i] == 0 and b.c[i] & bit:
                            el.append((i, d + 1))
                if el:
                    return Step(FISH_NAMES[n], None, el)
    return None


def _common_peer_elims(b, ends, bit):
    el = []
    for i in range(81):
        if b.v[i] == 0 and b.c[i] & bit and i not in ends and all(sees(i, e) for e in ends):
            el.append(i)
    return el


def find_skyscraper(b):
    for d in range(9):
        bit = 1 << d
        for orient in (0, 1):
            pairs = []
            for li in range(9):
                u = UNITS[li if orient == 0 else 9 + li]
                pos = [i for i in u if b.v[i] == 0 and b.c[i] & bit]
                if len(pos) == 2:
                    pairs.append(pos)
            for a in range(len(pairs)):
                for c in range(a + 1, len(pairs)):
                    p, q = pairs[a], pairs[c]
                    cross = COL if orient == 0 else ROW
                    for x in range(2):
                        for y in range(2):
                            if cross[p[x]] == cross[q[y]] and cross[p[1 - x]] != cross[q[1 - y]]:
                                ends = [p[1 - x], q[1 - y]]
                                el = _common_peer_elims(b, ends, bit)
                                if el:
                                    return Step("skyscraper", None, [(i, d + 1) for i in el])
    return None


def find_two_string_kite(b):
    for d in range(9):
        bit = 1 << d
        rows, cols = [], []
        for li in range(9):
            pr = [i for i in UNITS[li] if b.v[i] == 0 and b.c[i] & bit]
            if len(pr) == 2:
                rows.append(pr)
            pc = [i for i in UNITS[9 + li] if b.v[i] == 0 and b.c[i] & bit]
            if len(pc) == 2:
                cols.append(pc)
        for r in rows:
            for c in cols:
                if set(r) & set(c):
                    continue
                for x in range(2):
                    for y in range(2):
                        if BOX[r[x]] == BOX[c[y]]:
                            ends = [r[1 - x], c[1 - y]]
                            el = _common_peer_elims(b, ends, bit)
                            if el:
                                return Step("twoStringKite", None, [(i, d + 1) for i in el])
    return None


def find_xy_wing(b):
    bivalue = [i for i in range(81) if b.v[i] == 0 and popcount(b.c[i]) == 2]
    for pv in bivalue:
        pm = b.c[pv]
        wings = [w for w in bivalue if w != pv and sees(pv, w)
                 and popcount(b.c[w] & pm) == 1]
        for a in range(len(wings)):
            for c in range(a + 1, len(wings)):
                w1, w2 = wings[a], wings[c]
                m1, m2 = b.c[w1], b.c[w2]
                if m1 == m2:
                    continue
                z = m1 & m2 & ~pm
                if popcount(z) != 1:
                    continue
                if (m1 & pm) == (m2 & pm):
                    continue
                el = _common_peer_elims(b, [w1, w2], z)
                el = [i for i in el if i != pv]
                if el:
                    dz = digits_of(z)[0]
                    return Step("xyWing", None, [(i, dz) for i in el])
    return None


def find_xyz_wing(b):
    for pv in range(81):
        if b.v[pv] != 0 or popcount(b.c[pv]) != 3:
            continue
        pm = b.c[pv]
        wings = [w for w in PEERS[pv] if b.v[w] == 0 and popcount(b.c[w]) == 2
                 and (b.c[w] & ~pm) == 0]
        for a in range(len(wings)):
            for c in range(a + 1, len(wings)):
                w1, w2 = wings[a], wings[c]
                if b.c[w1] == b.c[w2]:
                    continue
                z = b.c[w1] & b.c[w2]
                if popcount(z) != 1:
                    continue
                el = _common_peer_elims(b, [pv, w1, w2], z)
                if el:
                    dz = digits_of(z)[0]
                    return Step("xyzWing", None, [(i, dz) for i in el])
    return None


# (tier, finder) in fixed evaluation order; tiers are non-decreasing.
FINDERS = [
    (0, find_full_house),
    (0, find_naked_single),
    (0, find_hidden_single),
    (1, find_locked),
    (1, lambda b: find_naked_subset(b, 2)),
    (1, lambda b: find_hidden_subset(b, 2)),
    (2, lambda b: find_naked_subset(b, 3)),
    (2, lambda b: find_fish(b, 2)),
    (2, lambda b: find_hidden_subset(b, 3)),
    (2, lambda b: find_naked_subset(b, 4)),
    (2, lambda b: find_hidden_subset(b, 4)),
    (3, find_skyscraper),
    (3, find_two_string_kite),
    (3, find_xy_wing),
    (3, lambda b: find_fish(b, 3)),
    (3, find_xyz_wing),
    (3, lambda b: find_fish(b, 4)),
]


class Grade:
    def __init__(self):
        self.solved = False
        self.steps = []
        self.score = 0
        self.max_tier = -1
        self.hardest = None
        self.counts = {}

    def tier_count(self, tier):
        return sum(n for t, n in self.counts.items() if TECH[t][0] == tier)


def grade(givens, solution=None, check=False, max_tier=3, cancel=None):
    b = Board(givens)
    g = Grade()
    while not b.solved():
        if b.broken():
            raise AssertionError("contradiction")
        st = None
        for ft, f in FINDERS:
            if ft > max_tier:
                break
            if cancel is not None and cancel():
                raise Cancelled()
            st = f(b)
            if st is not None:
                break
        if st is None:
            return g
        tier, score = TECH[st.tech]
        if check and solution is not None:
            if st.place:
                assert solution[st.place[0]] == st.place[1], st.tech
            for i, d in st.elim:
                assert solution[i] != d, (st.tech, i, d)
        b.apply(st)
        g.steps.append(st.tech)
        g.counts[st.tech] = g.counts.get(st.tech, 0) + 1
        g.score += score
        if tier > g.max_tier or (tier == g.max_tier and score > TECH[g.hardest][1]):
            g.max_tier = tier
            g.hardest = st.tech
    g.solved = True
    return g


# ---------------------------------------------------------------- difficulty
LEVELS = ["beginner", "easy", "medium", "hard", "expert", "master"]
# level: (tier, givens_lo, givens_hi)  givens bounds are inclusive; 0 = none
LEVEL_CFG = {
    "beginner": (0, 40, 46),
    "easy": (0, 32, 39),
    "medium": (0, 0, 0),
    "hard": (2, 0, 0),
    "expert": (3, 0, 0),
    "master": (3, 0, 0),
}
MEDIUM_MAX_GIVENS = 31
EASY_MAX_GIVENS = 39
BEGINNER_MIN_GIVENS = 40
EASY_MIN_HIDDEN_SINGLES = 1
MEDIUM_MIN_HIDDEN_SINGLES = 5
BEGINNER_MAX_SCORE = 175   # exclusive
EASY_MAX_SCORE = 300       # exclusive
MEDIUM_MIN_SCORE = 300
MASTER_MIN_TIER3_STEPS = 2
MASTER_MIN_SCORE = 1000


def classify(g: Grade, givens_count: int):
    """Data-calibrated level rules, engine v3 (docs/architecture/DIFFICULTY_MODEL.md).

    Tier-0 levels combine three factors: required technique (hidden singles),
    technique-weighted score band, and givens (density) band.
    Returns None for puzzles that fit no level (generator retries).
    """
    if not g.solved:
        return None
    t = g.max_tier
    if t <= 0:
        hs = g.counts.get("hiddenSingle", 0)
        sc = g.score
        if (hs >= MEDIUM_MIN_HIDDEN_SINGLES and givens_count <= MEDIUM_MAX_GIVENS
                and sc >= MEDIUM_MIN_SCORE):
            return "medium"
        if (hs >= EASY_MIN_HIDDEN_SINGLES and givens_count <= EASY_MAX_GIVENS
                and sc < EASY_MAX_SCORE):
            return "easy"
        if hs == 0 and givens_count >= BEGINNER_MIN_GIVENS and sc < BEGINNER_MAX_SCORE:
            return "beginner"
        return None
    if t <= 2:
        return "hard"
    if g.tier_count(3) >= MASTER_MIN_TIER3_STEPS or g.score >= MASTER_MIN_SCORE:
        return "master"
    return "expert"


# ---------------------------------------------------------------- generator
class GenStats:
    def __init__(self):
        self.attempts = 0
        self.solver_nodes = 0
        self.grades = 0
        self.timed_out = False


def generate(seed: int, level: str, max_attempts: int = 400, stats: GenStats | None = None,
             time_limit: float | None = None):
    """time_limit (seconds) aborts with None and stats.timed_out = True."""
    import time as _time
    deadline = None if time_limit is None else _time.perf_counter() + time_limit
    stats = stats or GenStats()
    target_tier, lo, hi = LEVEL_CFG[level]
    solver = Solver()
    cancel = None
    if deadline is not None:
        def cancel():
            return _time.perf_counter() > deadline
        solver.cancel = cancel
    try:
        return _generate(seed, level, max_attempts, stats, deadline, solver, cancel,
                         target_tier, lo, hi, _time)
    except Cancelled:
        stats.timed_out = True
        return None


def _generate(seed, level, max_attempts, stats, deadline, solver, cancel,
              target_tier, lo, hi, _time):
    for attempt in range(max_attempts):
        if deadline is not None and _time.perf_counter() > deadline:
            stats.timed_out = True
            return None
        stats.attempts += 1
        rng = Rng.for_attempt(seed, attempt)
        sol = solver.random_solution(rng)
        target = rng.next_int(hi - lo + 1) + lo if hi else 0
        g = list(sol)
        order = list(range(41))
        rng.shuffle(order)
        givens = 81
        for i in order:
            if givens <= target:
                break
            if deadline is not None and _time.perf_counter() > deadline:
                stats.timed_out = True
                return None
            j = 80 - i
            removed = [i] if i == j else [i, j]
            if givens - len(removed) < lo:
                continue
            saved = [g[k] for k in removed]
            for k in removed:
                g[k] = 0
            ok = solver.count_solutions(g, 2) == 1
            if ok:
                stats.grades += 1
                gr = grade(g, max_tier=target_tier, cancel=cancel)
                ok = gr.solved and gr.max_tier <= target_tier
            if ok:
                givens -= len(removed)
            else:
                for k, v in zip(removed, saved):
                    g[k] = v
        gr = grade(g, max_tier=target_tier, cancel=cancel)
        stats.grades += 1
        stats.solver_nodes = solver.nodes
        if classify(gr, givens) == level:
            return {
                "givens": g,
                "solution": sol,
                "level": level,
                "score": gr.score,
                "hardest": gr.hardest,
                "givens_count": givens,
                "seed": seed,
                "attempt": attempt,
            }
    return None


# ---------------------------------------------------------------- id
def fnv1a32(data: bytes, basis: int) -> int:
    h = basis
    for byte in data:
        h ^= byte
        h = imul32(h, 0x01000193)
    return h


def puzzle_id(givens) -> str:
    s = "".join(str(v) for v in givens).encode()
    return "%08x%08x" % (fnv1a32(s, 0x811C9DC5), fnv1a32(s, 0x050C5D1F))


def to_str(g):
    return "".join(str(v) if v else "." for v in g)


def from_str(s):
    return [int(ch) if ch.isdigit() else 0 for ch in s]


# ---------------------------------------------------------------- validation
def validate_givens(grid, node_limit=200000):
    """Classifies an arbitrary input grid. Mirrors PuzzleValidator.validate."""
    if not isinstance(grid, (list, tuple)) or len(grid) != 81:
        return "wrongLength"
    if any((not isinstance(v, int)) or v < 0 or v > 9 for v in grid):
        return "badValue"
    for u in UNITS:
        seen = 0
        for i in u:
            if grid[i]:
                bit = 1 << (grid[i] - 1)
                if seen & bit:
                    return "conflict"
                seen |= bit
    try:
        n = Solver().count_solutions(grid, 2, node_limit=node_limit)
    except SolverBudgetExceeded:
        return "budgetExceeded"
    return {0: "unsolvable", 1: "unique"}.get(n, "multiple")


# ---------------------------------------------------------------- hints
def hint(solution, values, notes=None):
    """Mirror of HintEngine.next: returns a dict or None when solved.

    Order: incorrect entry -> incorrect notes -> logical step (with the first
    placement it leads to) -> reveal (no logical step available).
    """
    for i in range(81):
        if values[i] and values[i] != solution[i]:
            return {"kind": "incorrectEntry", "cell": i}
    if notes is not None:
        for i in range(81):
            if values[i] == 0 and notes[i] and not (notes[i] >> (solution[i] - 1)) & 1:
                return {"kind": "incorrectNotes", "cell": i}
    if all(values):
        return None
    b = Board(values)

    def reveal():
        best, bn = -1, 10
        for i in range(81):
            if values[i] == 0 and popcount(b.c[i]) < bn:
                best, bn = i, popcount(b.c[i])
        return {"kind": "reveal", "cell": best, "digit": solution[best]}

    st = None
    for _, f in FINDERS:
        st = f(b)
        if st is not None:
            break
    if st is None:
        return reveal()
    out = {"kind": "placement" if st.place else "elimination", "tech": st.tech,
           "place": st.place, "elim": list(st.elim), "cands": list(b.c)}
    if st.place:
        out["leads_to"] = st.place
        out["steps_to_placement"] = 0
        return out
    work = Board(values)
    steps = 0
    cur = st
    while cur is not None and cur.place is None:
        work.apply(cur)
        steps += 1
        cur = None
        for _, f in FINDERS:
            cur = f(work)
            if cur is not None:
                break
    if cur is None:
        return reveal()  # logic stalls before any placement: never loop
    out["leads_to"] = cur.place
    out["steps_to_placement"] = steps
    return out


def test_attempt_streams_injective(samples=20000):
    """REG-001: (seed, attempt) -> distinct first outputs; shifted streams of
    seeds differing by 0x9E3779B9 never coincide."""
    import random as _r
    rnd = _r.Random(1)
    firsts = set()
    for _ in range(samples):
        s = rnd.getrandbits(32)
        a = rnd.randrange(400)
        r1 = Rng.for_attempt(s, a + 1)
        r2 = Rng.for_attempt((s + 0x9E3779B9) & MASK32, a)
        v1 = [r1.next_u32() for _ in range(4)]
        v2 = [r2.next_u32() for _ in range(4)]
        assert v1 != v2
        firsts.add(tuple(Rng.for_attempt(s, a).s))
    assert len(firsts) == samples
    return True

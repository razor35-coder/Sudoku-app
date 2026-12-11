"""Emit golden vectors (seed, level) -> givens/solution/id/score/hardest."""
import json
from sudoku_ref import *
out=[]
for lvl in LEVELS:
    for seed in (1, 20261211, 0xDEADBEEF):
        r=generate(seed,lvl)
        out.append(dict(seed=seed, level=lvl, givens=to_str(r['givens']), solution=to_str(r['solution']),
                        id=puzzle_id(r['givens']), score=r['score'], hardest=r['hardest'], attempt=r['attempt']))
# primitive vectors
rng=Rng(42); att=Rng.for_attempt(7, 3)
prim=dict(rng42=[rng.next_u32() for _ in range(5)], derive=[derive_seed(7,i) for i in range(3)], attempt7_3=[att.next_u32() for _ in range(3)])
json.dump(dict(puzzles=out, primitives=prim), open('golden_vectors.json','w'), indent=1)
for o in out: print(o['level'], o['seed'], o['id'], o['hardest'], o['score'], o['attempt'])
print(prim)

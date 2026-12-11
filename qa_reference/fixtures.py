import json, time
from sudoku_ref import *
s=Solver(); found={}; t0=time.time(); seed=0
want=set(TECH)
MAX_SEEDS = 9000  # deterministic stop (no wall-clock dependence)
while want-set(found) and seed < MAX_SEEDS:
    seed+=1
    rng=Rng(derive_seed(99,seed)); sol=s.random_solution(rng); g=list(sol)
    order=list(range(81)); rng.shuffle(order)   # asymmetric minimal dig, no tier constraint
    for i in order:
        v=g[i]; g[i]=0
        if s.count_solutions(g,2)!=1: g[i]=v
    gr=grade(g,sol,check=True)
    if not gr.solved:
        continue  # fixtures must be fully solvable by the technique set
    for t in gr.counts:
        if t not in found: found[t]=to_str(g)
print(seed, round(time.time()-t0), sorted(set(TECH)-set(found)))
json.dump(found, open('technique_fixtures.json','w'), indent=1)

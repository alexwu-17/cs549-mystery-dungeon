import json, statistics, random
from pathlib import Path
files=[Path('docs/targeted_local_pursuit_results.json'),Path('docs/targeted_local_additional_20_results.json')]
parts=[json.loads(p.read_text()) for p in files]
keys=('engine','os','processor','enemies','phase_limit','warmups','repeats','order_seed','route_seed','movement_seed_base')
for key in keys: assert parts[0][key]==parts[1][key],key
cases=parts[0]['cases']+parts[1]['cases']
assert len(cases)==90 and len({(c['seed'],c['workload']) for c in cases})==90
assert sorted({c['seed'] for c in cases})==list(range(5492026,5492056))
for c in cases:
 assert len(c['local']['raw_run_totals_ms'])==len(c['targeted']['raw_run_totals_ms'])==6
 assert c['targeted']['departed_incorrect']==c['targeted']['departed_missing']==0
combined={k:parts[0][k] for k in keys}
combined.update(seed_start=5492026,maps=30,batches=[{'file':str(p),'maps':s['maps'],'seed_start':s['seed_start']} for p,s in zip(files,parts)],cases=cases)
Path('docs/targeted_local_final_30_results.json').write_text(json.dumps(combined,indent=2)+'\n')
fieldparts=[json.loads(Path(p).read_text()) for p in ['docs/targeted_refresh_timing_results.json','docs/targeted_refresh_additional_20_results.json']]
fieldcases=fieldparts[0]['cases']+fieldparts[1]['cases']
assert len(fieldcases)==90
Path('docs/targeted_refresh_final_30_results.json').write_text(json.dumps({'engine':fieldparts[0]['engine'],'maps':30,'repeats':6,'cases':fieldcases},indent=2)+'\n')
controlled=json.loads(Path('docs/targeted_fixed_route_30_results.json').read_text())
assert len(controlled['cases'])==90
mean=statistics.mean
names={'stationary_preferred':'Stationary','move_every_4':'Move every fourth phase','move_every_1':'Move every phase'}
def interval(values):
 rng=random.Random(20261203)
 n=len(values)
 samples=sorted(mean(rng.choices(values,k=n)) for _ in range(10000))
 return [samples[249],samples[9749]]
summary={}
for w in names:
 group=[c for c in cases if c['workload']==w]
 field=[c for c in fieldcases if c['workload']==w]
 fixed=[c for c in controlled['cases'] if c['workload']==w]
 paired=[(a,b) for c in group for a,b in zip(c['local']['arrival_phases'],c['targeted']['arrival_phases']) if a>=0 and b>=0]
 contact=[(c['original']['first_contact'],c['targeted']['first_contact']) for c in fixed]
 capped=[((a if a>=0 else 100),(b if b>=0 else 100)) for a,b in contact]
 diffs=[b-a for a,b in capped]
 s={
 'phase_ms_original':mean(c['local']['phase_timing']['mean_ms'] for c in group),
 'phase_ms_targeted':mean(c['targeted']['phase_timing']['mean_ms'] for c in group),
 'phase_ms_delta_ci':interval([c['targeted']['phase_timing']['mean_ms']-c['local']['phase_timing']['mean_ms'] for c in group]),
 'field_ms_original':mean(c['original']['mean_ms'] for c in field),
 'field_ms_targeted':mean(c['targeted']['mean_ms'] for c in field),
 'matched_arrivals':len(paired),'arrival_original':mean(a for a,b in paired),'arrival_targeted':mean(b for a,b in paired),
 'arrivals_original':sum(a>=0 for c in group for a in c['local']['arrival_phases']),
 'arrivals_targeted':sum(a>=0 for c in group for a in c['targeted']['arrival_phases']),
 'arrival_earlier':sum(b<a for a,b in paired),'arrival_later':sum(b>a for a,b in paired),'arrival_same':sum(b==a for a,b in paired),
 'controlled_capped_contact_original':mean(a for a,b in capped),'controlled_capped_contact_targeted':mean(b for a,b in capped),
 'controlled_delta':mean(diffs),'controlled_delta_ci':interval(diffs),
 'controlled_contacts_original':sum(a>=0 for a,b in contact),'controlled_contacts_targeted':sum(b>=0 for a,b in contact),
 'controlled_faster':sum(b<a for a,b in capped),'controlled_slower':sum(b>a for a,b in capped),'controlled_tied':sum(b==a for a,b in capped),
 'final_adjacent_original':mean(c['local']['final_adjacent'] for c in group),'final_adjacent_targeted':mean(c['targeted']['final_adjacent'] for c in group),
 'waits_original':mean(c['local']['waits_with_available_route'] for c in group),'waits_targeted':mean(c['targeted']['waits_with_available_route'] for c in group),
 'moves_original':mean(c['local']['moves'] for c in group),'moves_targeted':mean(c['targeted']['moves'] for c in group),
 'player_moves_original':mean(c['local']['player_moves'] for c in group),'player_moves_targeted':mean(c['targeted']['player_moves'] for c in group),
 }
 summary[w]=s
Path('.godot/final-30-summary.json').write_text(json.dumps(summary,indent=2))
print(json.dumps(summary,indent=2))
print('DECISION DATA: moving-target CPU is higher; controlled first contact is tied on 29 maps and five turns earlier on one, with no later cases.')
lines=['# Final 30-map local-pursuit comparison','','Final set: seeds **5492026-5492055**, five enemies per map, three workloads. The original ten-map batch is retained and combined with twenty additional maps. No maps were dropped or replaced based on outcomes.','','## Methods','','Original: cached distant values, new-square-only 5x5 refresh, periodic full rebuild, bounded local enemy search. Targeted: same enemy movement selection and periodic rebuilding, but BFS may explore outside the old/new 5x5 union to obtain real distances before writing only the requested local values. The faulty restricted-union implementation is removed and is not one of these methods.','','### Evolving encounters','','The existing experiment is extended unchanged: stationary preferred pursuit stops on a no-movement phase or after 100 phases; moving workloads run 100 phases and attempt player movement every fourth phase or every phase. Player navigation uses least-visited legal neighbors and avoids occupied cells. Enemy order and movement RNG are seeded independently. Within a pair the initial map, positions, seeds and rules match, but later player routes can diverge with occupancy. These trials measure complete simulated encounters, not pursuit against an identical moving target.','','One warmup and six alternating-order timing repetitions per method/case; replays must reproduce the same outcomes. Timers include field queries and enemy step selection, excluding generation, player routing, occupancy updates, shuffling, correctness checks, combat, animations and rendering. The repetitions are repeated states, not additional independent maps. Raw results include hashes, full trajectories, arrivals and timing samples.','','### Identical-target first contact','','A separate test generates one terrain-valid player route per map/workload without consulting enemies, then gives exactly that route to both methods. Each has five live sequentially moving enemies. A trial stops at the first cardinal contact, before it could force the player through an occupied tile. This ensures identical player-route prefixes and legal occupancy. It measures the first encounter, not how long all five enemies take to surround a continuously moving player. Initial adjacency is phase zero. No contact by phase 100 is censored. Each deterministic trial is replayed to verify the result.','','### Identical-target field-query timing','','Replay the original method\'s player position history into both field policies. No enemy searches are timed. One warmup and six alternating repetitions per method/case. The same map hashes are verified when regenerating floors. This isolates update work from different chase trajectories. Initial and periodic full rebuilds, cache hits and local queries are all included.','','Engine: **'+combined['engine']+'**, headless; CPU: **'+combined['processor']+'**, '+combined['os']+'. Existing-ten and additional-twenty timings were collected in separate batches on the same engine/host; comparisons remain paired within map. Godot 4.4.1 and GPU frame-rate performance are unverified.','','## Pathfinding cost','','Times are equal-weight means of 30 per-map means. Delta intervals are paired-map bootstrap 95% intervals (10,000 resamples, fixed seed 20261203), not independent-phase intervals. They describe variability in this selected finite set; they are not proof about every dungeon or a full-game FPS claim.','','| Workload | Mean phase ms original / targeted | Targeted-minus-original ms: 95% interval | Identical-target field-query ms original / targeted |','| --- | ---: | --- | ---: |']
for w,label in names.items():
 s=summary[w]
 lo,hi=s['phase_ms_delta_ci']
 lines.append(f"| {label} | {s['phase_ms_original']:.3f} / {s['phase_ms_targeted']:.3f} | [{lo:+.4f}, {hi:+.4f}] | {s['field_ms_original']:.4f} / {s['field_ms_targeted']:.4f} |")
lines += ['','## Controlled first-contact turns','','To retain censored trials, the primary summary caps no-contact trials at 100 phases. Contact counts are shown separately. Positive differences mean targeted pursuit took longer; zero does not imply identical paths. Faster/slower/tied counts compare capped per-map outcomes.','','| Workload | Capped first-contact turns original / targeted | Mean delta and 95% paired-map interval | Contact count original / targeted | Targeted faster / slower / tied |','| --- | ---: | --- | ---: | --- |']
for w,label in names.items():
 s=summary[w]
 lo,hi=s['controlled_delta_ci']
 lines.append(f"| {label} | {s['controlled_capped_contact_original']:.2f} / {s['controlled_capped_contact_targeted']:.2f} | {s['controlled_delta']:+.2f} [{lo:+.2f}, {hi:+.2f}] | {s['controlled_contacts_original']} / {s['controlled_contacts_targeted']} | {s['controlled_faster']} / {s['controlled_slower']} / {s['controlled_tied']} |")
lines += ['','## All-enemy arrivals in evolving encounters','','These match enemy identities that arrived under both methods. Counts expose omitted non-arrivals; there are 150 possible arrivals per workload. Moving player routes can differ, so this is a secondary descriptive comparison. Positive differences are not isolated causal evidence against an identical player route.','','| Workload | Matched enemies | Mean arrival turns original / targeted | Total arrivals original / targeted | Earlier / later / same among matched |','| --- | ---: | ---: | ---: | --- |']
for w,label in names.items():
 s=summary[w]
 lines.append(f"| {label} | {s['matched_arrivals']} | {s['arrival_original']:.2f} / {s['arrival_targeted']:.2f} | {s['arrivals_original']} / {s['arrivals_targeted']} | {s['arrival_earlier']} / {s['arrival_later']} / {s['arrival_same']} |")
lines += ['','## Additional encounter outcomes','','Means per map. Waits with an available BFS route exclude adjacent enemies but can include deliberate pursuit-pacing waits. Final adjacency is only the terminal snapshot. Four cardinal attack positions are available.','','| Workload | Moves original / targeted | Final adjacent original / targeted | Waits with route original / targeted | Player moves original / targeted |','| --- | ---: | ---: | ---: | ---: |']
for w,label in names.items():
 s=summary[w]
 lines.append(f"| {label} | {s['moves_original']:.1f} / {s['moves_targeted']:.1f} | {s['final_adjacent_original']:.2f} / {s['final_adjacent_targeted']:.2f} | {s['waits_original']:.1f} / {s['waits_targeted']:.1f} | {s['player_moves_original']:.1f} / {s['player_moves_targeted']:.1f} |")
lines += ['','## Controlled first contact by map','','-1 means no contact within 100 phases. Original / targeted pairs use identical predetermined routes up to the shorter observed prefix.','','| Seed | Stationary | Every fourth phase | Every phase |','| ---: | ---: | ---: | ---: |']
for seed in range(5492026,5492056):
 row=[]
 for w in names:
  c=next(c for c in controlled['cases'] if c['seed']==seed and c['workload']==w)
  row.append(f"{c['original']['first_contact']} / {c['targeted']['first_contact']}")
 lines.append(f"| {seed} | "+' | '.join(row)+' |')
lines += ['','## Final interpretation and accepted implementation','','The targeted method costs more CPU in the moving workloads. It did not produce slower controlled first contact on any map: stationary and every-fourth-phase trials tied on all 30, while every-phase trials tied on 29 maps and improved by five turns on seed 5492041. The resulting mean first-contact difference is only 0.17 phase, with a bootstrap interval reaching zero; this is not evidence of a universal pursuit improvement. Secondary all-enemy arrival averages also do not show the earlier ten-map slowdown after aggregation, but those target routes may diverge.','','Targeted local refresh is the sole standard gameplay implementation. All strategy and rollback toggles have been removed after acceptance. Frozen original-local and exact-route implementations live only under tests/fixtures/pathfinding/ to reproduce historical comparisons; gameplay does not reference them. The restricted-union implementation is removed. Across the 90 controlled map/workload pairs, 89 tied and one improved, with none later. This supports an edge-case guidance fix, not a general speedup or optimality claim. See [current pathfinding](pathfinding.md). This is the final 30-map set; no additional seeds were selected after inspecting results.','','## Artifacts and reproduction','','- [Aggregated 30-map encounter data](targeted_local_final_30_results.json), with references to both input batches.','- [Aggregated paired field timings](targeted_refresh_final_30_results.json).','- [Identical-route first-contact data](targeted_fixed_route_30_results.json).','- [Summary metrics and paired-map intervals](targeted_final_30_summary.json).','','```powershell','godot --headless --path . --script tests/compare_exact_local_pursuit.gd -- --targeted --seed-start=5492036 --maps=20 --output=res://docs/targeted_local_additional_20_results.json','godot --headless --path . --script tests/benchmark_local_refresh.gd -- --input=res://docs/targeted_local_additional_20_results.json --output=res://docs/targeted_refresh_additional_20_results.json','godot --headless --path . --script tests/compare_fixed_target_pursuit.gd','python tools/build_final_pursuit_report.py','```','','The original ten-map input files are preserved. Each batch requires its final PASS and no script/assertion failures. Correctness checks cover reachable refresh targets, the repaired 39-turn case, legal sequential occupancy, deterministic replays and unchanged generation RNG. Fixed-route trials also check identical target prefixes and map identity. Host certificate/cache diagnostics are separate from test failures. No full suite, exports or sustained FPS test was run.']
Path('docs/targeted_final_30_comparison.md').write_text('\n'.join(lines)+'\n',encoding='utf-8')
Path('docs/targeted_final_30_summary.json').write_text(json.dumps(summary,indent=2)+'\n')
print('PASS: validated 30-map aggregation and final comparison report')

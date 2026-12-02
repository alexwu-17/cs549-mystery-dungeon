"""Export the controlled gameplay simulation to PDF, HTML, CSV and summary JSON."""
from pathlib import Path
import base64
import csv
import html
import json
import statistics as stats
import textwrap

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.backends.backend_pdf import PdfPages
from matplotlib.colors import ListedColormap
import numpy as np

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "docs/reports"
OUT.mkdir(parents=True, exist_ok=True)
RAW = json.loads((ROOT / "docs/pursuit_simulation_raw.json").read_text())
RUNS, MAPS = RAW["runs"], RAW["maps"]
POLICIES = ["progressive", "finder_friendly"]
LABEL = {"progressive": "Progressive", "finder_friendly": "Finder-friendly"}
COLORS = ["#335c81", "#c16b2d"]
plt.rcParams.update({"font.family": "DejaVu Sans", "pdf.fonttype": 42})


def mean(values):
    values = list(values)
    return stats.mean(values) if values else None


def fmt(value, digits=2):
    return "n/a" if value is None else f"{value:.{digits}f}"


def summarize(rows):
    gaps = [gap for row in rows for gap in row["combat_gaps"]]
    sight_gaps = [gap for row in rows for gap in row["sight_gaps"]]
    return {
        "runs": len(rows),
        "mean_fought": mean(row["enemies_fought"] for row in rows),
        "mean_seen": mean(row["enemies_seen"] for row in rows),
        "combat_gap": mean(gaps),
        "combat_gap_count": len(gaps),
        "sight_gap": mean(sight_gaps),
        "same_room_runs": sum(row["multi_enemy_room_visits"] > 0 for row in rows),
        "simultaneous_room_runs": sum(row["simultaneous_multi_enemy_room_visits"] > 0 for row in rows),
        "mean_turns": mean(row["turns"] for row in rows),
        "stairs_reached": sum(row["reached_stairs"] for row in rows),
        "deaths": sum(row["died"] for row in rows),
        "mean_hp": mean(row["hp_remaining"] for row in rows),
        "respawns": sum(row["enemies_spawned_total"] - row["initial_enemy_count"] for row in rows),
        "mean_final_gap": mean(row["turns"] - row["combat_events"][-1]["turn"] for row in rows if row["combat_events"]),
    }


SUMMARY = {policy: summarize([r for r in RUNS if r["strategy"] == policy]) for policy in POLICIES}
assert len(RUNS) == 50 and len(MAPS) == 5
for entry in MAPS:
    rows = [r for r in RUNS if r["seed"] == entry["seed"]]
    assert len(rows) == 10 and all(r["roster"] == rows[0]["roster"] for r in rows)
    for row in rows:
        assert row["reached_stairs"] and not row["died"] and not row["failed_action"]
        assert sum(a["move"] == "walk" for a in row["actions"]) == entry["route_moves"]
        assert all(a["position"] == entry["route"][a["route_index"]] for a in row["actions"])
        assert len(row["combat_gaps"]) == max(0, row["enemies_fought"] - 1)

flat = []
for row in RUNS:
    flat.append({**{key: row[key] for key in ["seed", "floor", "initial_enemy_count", "strategy", "repetition", "turns", "enemies_seen", "enemies_fought", "enemies_defeated", "multi_enemy_room_visits", "simultaneous_multi_enemy_room_visits", "hp_remaining", "damage_taken", "reached_stairs", "died"]},
                 "average_turns_between_combat_encounters": mean(row["combat_gaps"]),
                 "average_turns_between_first_sightings": mean(row["sight_gaps"])})
with (OUT / "pursuit_strategy_runs.csv").open("w", newline="") as file:
    writer = csv.DictWriter(file, fieldnames=list(flat[0]))
    writer.writeheader()
    writer.writerows(flat)
(OUT / "pursuit_strategy_summary.json").write_text(json.dumps(SUMMARY, indent=2) + "\n")

overall_rows = []
for label, key in [("Enemies fought per run", "mean_fought"), ("Enemies seen per run", "mean_seen"),
                   ("Turns between combat encounters", "combat_gap"), ("Turns between first sightings", "sight_gap"),
                   ("Total player turns per run", "mean_turns"), ("Ending HP / 84", "mean_hp"),
                   ("Final contact to exit (combat runs only)", "mean_final_gap")]:
    overall_rows.append([label, *[fmt(SUMMARY[p][key]) for p in POLICIES]])
for label, key in [("Runs fighting 2+ enemies in one room visit", "same_room_runs"),
                   ("Runs seeing 2+ enemies together in a room", "simultaneous_room_runs"),
                   ("Reached stairs", "stairs_reached"), ("Deaths", "deaths")]:
    overall_rows.append([label, *[f"{SUMMARY[p][key]} / 25" for p in POLICIES]])

map_rows, route_rows, trial_rows = [], [], []
for index, entry in enumerate(MAPS, 1):
    route_rows.append([f"M{index}", str(entry["seed"]), str(entry["initial_enemy_count"]), str(entry["route_moves"]), str(entry["stairs_discovered_after_moves"])])
    for policy in POLICIES:
        rows = [r for r in RUNS if r["seed"] == entry["seed"] and r["strategy"] == policy]
        s = summarize(rows)
        map_rows.append([f"M{index}", LABEL[policy], fmt(s["mean_fought"], 1), fmt(s["mean_seen"], 1), fmt(s["combat_gap"], 1), f"{s['same_room_runs']}/5", f"{s['simultaneous_room_runs']}/5"])
    for repeat in range(1, 6):
        pair = [next(r for r in RUNS if r["seed"] == entry["seed"] and r["strategy"] == p and r["repetition"] == repeat) for p in POLICIES]
        trial_rows.append([f"M{index}", str(repeat), *[str(r["enemies_fought"]) for r in pair], *[fmt(mean(r["combat_gaps"]), 1) for r in pair], *[str(r["turns"]) for r in pair], "/".join("Yes" if r["multi_enemy_room_visits"] else "No" for r in pair)])

FINDINGS = [
    "No clear overall winner in this sample. Finder-friendly produced 3.08 enemies fought per run versus 3.00; both saw simultaneous room groups in 10/25 runs.",
    "Four maps had identical encounter counts under both strategies. On M5, the longest route, finder-friendly increased mean enemies fought from 3.0 to 3.4 and enemies seen from 3.0 to 3.8.",
    "Map M3 exposed its stairs immediately and needed only five moves. An enemy was visible, but none blocked the route or entered legal attack range. Both policies produced zero fights there.",
    "The proposals differ only at distances of 45+ tiles. Short routes and encounters already close to Turtwig therefore provide little opportunity for the policies to diverge.",
    "The small overall gap difference (7.76 versus 8.02 turns) is not evidence of worse pressure: additional late encounters can raise this conditional average. Five repetitions per map do not establish a robust balance ranking.",
]
METHOD = [
    "Design: five fixed maps, five paired stochastic repetitions per policy, 50 distinct runs. Three maps use Floor 1 rules with five enemies; two use Floor 3 rules with seven. The first five seeds from the preceding random sample were used without filtering by result.",
    "Explorer: nearest reachable exploration frontier over revealed walkable terrain, using the game's room/corridor fog discovery. The stairs are targeted only once their tile has been revealed. Ties use Right, Left, Down, Up. No enemy locations influence navigation.",
    "Route control: each map's first gameplay trial makes live fog-limited decisions, checked against an independent trace from the same explorer. Its completed walking route is reused for the other nine trials. All first trials survived and found the stairs; all 50 complete walking traces were checked for equality within each map.",
    "Player: actual level-20 Turtwig, 84 maximum HP, normal stats and damage. Floor 1 uses its starting Tackle/Withdraw moves; Floor 3 also learns Razor Leaf. At every action it chooses the strongest predicted-damage legal attack with available PP; an enemy blocking the next route tile takes priority. It never moves toward an enemy, waits to lure enemies, or uses status/healing moves. Normal passive recovery remains active.",
    "Combat: production Main/Player/Skeleton turn sequencing, shuffled order, species policies, type effectiveness, PP, stat stages, health and collision/projectile rules. Only the experiment's distant-step selector is overridden. The production local flow field remains enabled; its distant estimates may lag after player movement. The last enemy uses the production exact path exception.",
    "Controls: initial species/positions are fixed per map for all ten trials. Movement, attack and turn-order seeds are paired by repetition between policies and varied across the five repetitions. Strategies can subsequently consume their streams differently as the run diverges. Respawning remains enabled; no respawns occurred in this sample.",
    "Presentation: run headlessly in Godot 4.4.1, with terrain rendering omitted and existing test helpers finishing presentation waits. Combat callbacks and logical turn counts remain active. All 50 scenarios were replayed once and the entire exported dataset matched exactly; replays are not counted as extra independent samples.",
]
METRICS = [
    "Encounter (primary): a unique enemy that either receives a player attack or initiates an attack/status action against the player. Repeated attacks against it do not create new encounters. Enemies merely visible are counted separately as seen.",
    "Turns between encounters: difference in player-action turn numbers between consecutive first combat contacts. Simultaneous first contacts contribute zero. The summary pools valid within-run gaps; runs with fewer than two encounters contribute no gap, shown as n/a, not zero. Combat turns between contacts are included.",
    "Same-room fight: at least two distinct enemies engaged during one uninterrupted visit to the player's room. It may be sequential. Simultaneous group: at least two living, visible enemies share the player's room at the same observation. Corridor encounters are excluded from both room metrics.",
    "Total turns count walking and attacks, including the final stair step. Deaths and the 2,000-turn cap were monitored; neither occurred. Final contact to exit measures turns from the last enemy's first combat contact until stairs, including the rest of that fight. No-combat runs are excluded from this extra metric.",
]
LIMITS = [
    "This compares the two proposals only. The current production 80:20 distant rule was not simulated as a third arm, consistent with the requested ten runs per map.",
    "Five map seeds and five repetitions per policy are a pilot, not a statistically secure estimate across the generator. Fixed rosters improve isolation but do not measure species-roster uncertainty.",
    "The five- and seven-enemy maps also differ in floor-specific spawn pools and Turtwig's available moves. They cannot isolate the causal effect of adding two enemies. Use within-map paired comparisons.",
    "The navigator is a deterministic, fog-aware explorer rather than a human tester. It heads straight toward stairs once discovered, takes no optional detours and does not hunt. Results do not model idle J-holding, inexperienced route choices, deliberate healing or adversarial kiting.",
    "Balance interpretation: this sample supports testing either gentler proposal, but does not justify declaring one superior. For this stair-seeking play style, route length and early stair visibility explain more encounter variation than the difference between these two policies.",
]


def add_table(fig, rows, columns, box, widths=None, size=9):
    ax = fig.add_axes(box)
    ax.axis("off")
    table = ax.table(cellText=rows, colLabels=columns, colWidths=widths, cellLoc="left", bbox=[0, 0, 1, 1])
    table.auto_set_font_size(False)
    table.set_fontsize(size)
    for (row, col), cell in table.get_celld().items():
        cell.set_edgecolor("#dce3ea")
        if row == 0:
            cell.set_facecolor("#233e53")
            cell.set_text_props(color="white", weight="bold")
        elif row % 2:
            cell.set_facecolor("#f0f4f7")
    return table


def page(title, subtitle=""):
    fig = plt.figure(figsize=(8.27, 11.69), facecolor="white")
    fig.text(.07, .95, title, fontsize=18, weight="bold", color="#233e53")
    fig.text(.07, .922, subtitle, fontsize=9, color="#506577")
    return fig


def prose(fig, lines, y=.87, width=101, size=10):
    for text in lines:
        wrapped = textwrap.fill(text, width)
        fig.text(.07, y, wrapped, va="top", fontsize=size, linespacing=1.5, color="#283743")
        y -= (wrapped.count("\n") + 1) * .019 + .021
    return y


def save(pdf, fig, number):
    fig.text(.07, .035, "Pursuit comparison | Turtwig | 2 December 2026 | 50 paired-design runs", fontsize=8, color="#617687")
    fig.text(.91, .035, str(number), fontsize=8, color="#617687")
    pdf.savefig(fig)
    fig.savefig(ROOT / ".godot" / f"pursuit-report-page-{number}.png", dpi=110)
    plt.close(fig)


chart, ax = plt.subplots(figsize=(9, 3.4))
for p, policy in enumerate(POLICIES):
    centers = np.arange(5) + (p-.5)*.32
    groups = [[r["enemies_fought"] for r in RUNS if r["seed"] == m["seed"] and r["strategy"] == policy] for m in MAPS]
    avgs = [mean(g) for g in groups]
    ax.bar(centers, avgs, width=.30, color=COLORS[p], label=LABEL[policy], alpha=.88)
    for x, group in zip(centers, groups):
        ax.scatter([x]*len(group), group, color="black", s=15, zorder=5, alpha=.65)
ax.set_xticks(range(5), [f"M{i+1}\n{m['initial_enemy_count']} enemies" for i, m in enumerate(MAPS)])
ax.set_ylabel("Unique enemies fought")
ax.set_ylim(0, 7.5)
ax.spines[["top", "right"]].set_visible(False)
ax.legend(frameon=False, loc="upper left")
chart.tight_layout()
chart.savefig(OUT / "pursuit_encounters.png", dpi=160)

with PdfPages(OUT / "pursuit_strategy_comparison.pdf") as pdf:
    fig = page("Enemy pursuit: gameplay findings", "Five maps | Five runs per policy per map | Turtwig | Three maps with 5 enemies, two with 7")
    prose(fig, FINDINGS[:2], y=.885, width=105, size=10)
    add_table(fig, overall_rows, ["Metric", "Progressive", "Finder-friendly"], [.07,.29,.86,.40], [.61,.195,.195], 9)
    prose(fig, [FINDINGS[2], "No production gameplay rules were changed. All 50 runs reached the stairs; no deaths, action failures or respawns occurred."], y=.25, width=105, size=10)
    save(pdf, fig, 1)

    fig = page("Experiment and metric definitions", "Actual gameplay logic; fixed routes and rosters; paired stochastic repetitions")
    prose(fig, METHOD, y=.88, width=112, size=9)
    save(pdf, fig, 2)

    fig = page("Policies and route controls", "Percentages are optimal / non-optimal; the last enemy is always optimal")
    policy_rows = [["0-10", "100 / 0", "100 / 0"], ["11-19", "90 / 10", "90 / 10"], ["20-29", "80 / 20", "80 / 20"], ["30-44", "70 / 30", "70 / 30"], ["45-59", "60 / 40", "70 / 30"], ["60+", "50 / 50", "70 / 30"]]
    add_table(fig, policy_rows, ["Path tiles", "Progressive", "Finder-friendly"], [.07,.66,.86,.21], size=10)
    add_table(fig, route_rows, ["Map", "Seed", "Enemies", "Walk moves", "Stairs revealed at"], [.07,.405,.86,.20], [.09,.28,.14,.20,.29], 9)
    prose(fig, METRICS, y=.365, width=118, size=8.8)
    save(pdf, fig, 3)

    fig = page("Findings by map", "Five runs per row. n/a means fewer than two combat encounters per run.")
    add_table(fig, map_rows, ["Map", "Policy", "Fought", "Seen", "Gap turns", "Room fights", "Together"], [.07,.54,.86,.34], [.08,.24,.11,.10,.15,.17,.15], 8.2)
    chart_ax = fig.add_axes([.08,.20,.84,.27])
    chart_ax.imshow(plt.imread(OUT / "pursuit_encounters.png"))
    chart_ax.axis("off")
    prose(fig, ["Fought and Seen are per-run means; Gap turns pools within-run first-contact gaps. Room fights counts runs with at least one multi-enemy room visit. Together counts runs with simultaneous visible room groups. Dots on the chart show individual repetitions.", FINDINGS[3]], y=.165, width=114, size=9)
    save(pdf, fig, 4)

    fig = page("All paired repetitions", "P = Progressive; F = Finder-friendly. Room P/F indicates a multi-enemy room fight.")
    add_table(fig, trial_rows, ["Map", "Trial", "Fought P", "Fought F", "Gap P", "Gap F", "Turns P", "Turns F", "Room P/F"], [.06,.17,.88,.70], [.07,.07,.12,.12,.11,.11,.11,.11,.18], 8)
    prose(fig, ["CSV includes all 50 individual rows; raw JSON contains full events and actions. Every scenario was replayed once and exports matched exactly. Replays are verification, not additional independent samples."], y=.13, width=117, size=8.5)
    save(pdf, fig, 5)

    fig = page("Interpretation and limitations", "Use this pilot to guide playtesting, not to select a statistically proven winner")
    prose(fig, [FINDINGS[4], *LIMITS], y=.88, width=104, size=10)
    save(pdf, fig, 6)

    geometry_path = OUT / "pursuit_map_geometry.json"
    if geometry_path.exists():
        geometry = json.loads(geometry_path.read_text())
        fig, axes = plt.subplots(3, 2, figsize=(8.27, 11.69))
        fig.suptitle("The five fixed exploration routes", fontsize=17, weight="bold", color="#233e53", y=.97)
        cmap = ListedColormap(["#e6eef0", "#b5cbd8"])
        cmap.set_bad("white")
        for index, (entry, ax) in enumerate(zip(MAPS, axes.flat)):
            g = next(g for g in geometry if g["seed"] == entry["seed"])
            cells = np.full((32,42), np.nan)
            for x,y,elevation in g["walkable"]: cells[y,x] = elevation
            ax.imshow(cells, cmap=cmap, vmin=0, vmax=1, interpolation="nearest")
            path = np.array(entry["route"])
            ax.plot(path[:,0], path[:,1], color="#c16b2d", lw=1.4)
            roster = next(r["roster"] for r in RUNS if r["seed"] == entry["seed"])
            ax.scatter([e["tile"][0] for e in roster], [e["tile"][1] for e in roster], marker="x", color="#b73638", s=24)
            ax.scatter(*g["player"], marker="o", color="#254d75", s=38, zorder=5)
            ax.scatter(*g["stairs"], marker="*", color="#24754c", s=90, zorder=6)
            ax.set_title(f"M{index+1}: {entry['initial_enemy_count']} enemies | {entry['route_moves']} walk moves", fontsize=10)
            ax.tick_params(labelsize=7)
        axes.flat[-1].axis("off")
        axes.flat[-1].text(.05,.85,"Blue circle: player spawn\nGreen star: stairs\nRed crosses: initial enemies\nOrange: fixed walking route\n\nTerrain shown after the run.\nThe explorer did not see this\ncomplete map during navigation.", va="top", fontsize=11, linespacing=1.6)
        fig.tight_layout(rect=[.03,.06,.97,.94])
        fig.savefig(OUT / "pursuit_routes.png", dpi=160)
        save(pdf, fig, 7)


def table_html(rows, columns):
    header = "".join(f"<th>{html.escape(str(c))}</th>" for c in columns)
    body = "".join("<tr>"+"".join(f"<td>{html.escape(str(c))}</td>" for c in row)+"</tr>" for row in rows)
    return f"<table><thead><tr>{header}</tr></thead><tbody>{body}</tbody></table>"


def paragraphs(lines):
    return "".join(f"<p>{html.escape(line)}</p>" for line in lines)


def embedded_image(name):
    return f'<img alt="{name}" src="data:image/png;base64,{base64.b64encode((OUT/name).read_bytes()).decode()}">'


document = """<!doctype html><html lang="en"><meta charset="utf-8"><title>Enemy pursuit: gameplay findings</title>
<style>body{font:16px/1.6 system-ui,sans-serif;max-width:1120px;margin:40px auto;padding:0 24px;color:#283743}h1,h2{color:#233e53}table{border-collapse:collapse;width:100%;margin:24px 0;font-size:14px}th,td{padding:10px;border:1px solid #dce3ea;text-align:left}th{background:#233e53;color:white}tbody tr:nth-child(odd){background:#f0f4f7}img{max-width:100%;height:auto}small{color:#506577}@media print{h2{break-before:page}tr{break-inside:avoid}}</style>
<h1>Enemy pursuit: gameplay findings</h1><p>Turtwig · 5 maps · 5 repetitions per policy per map · 50 runs · 2 December 2026</p>"""
document += "<h2>Findings</h2>"+paragraphs(FINDINGS)
document += table_html(overall_rows,["Metric","Progressive","Finder-friendly"])
document += embedded_image("pursuit_encounters.png")
document += "<h2>Compared policies</h2><p>Percentages are optimal / non-optimal. The last enemy is always optimal.</p>"+table_html(policy_rows,["Path tiles","Progressive","Finder-friendly"])
document += "<h2>Methods</h2>"+paragraphs(METHOD)+"<h2>Metric definitions</h2>"+paragraphs(METRICS)
document += "<h2>Route controls</h2>"+table_html(route_rows,["Map","Seed","Initial enemies","Walking moves","Stairs revealed after moves"])
document += "<h2>Per-map results</h2>"+table_html(map_rows,["Map","Policy","Mean fought","Mean seen","Mean gap turns","Multi-enemy room fights","Simultaneous room groups"])
document += "<h2>Every paired repetition</h2>"+table_html(trial_rows,["Map","Trial","Fought P","Fought F","Gap P","Gap F","Turns P","Turns F","Room fight P/F"])
document += "<h2>Limitations</h2>"+paragraphs(LIMITS)
if (OUT / "pursuit_routes.png").exists(): document += "<h2>Fixed exploration routes</h2>"+embedded_image("pursuit_routes.png")
document += "<p>Source data: docs/pursuit_simulation_raw.json. Per-run data: pursuit_strategy_runs.csv. No production gameplay rules were changed.</p></html>"
(OUT / "pursuit_strategy_comparison.html").write_text(document, encoding="utf-8")
print("PASS: 50 runs audited; exported PDF, standalone HTML, CSV, summary JSON and charts")
print(OUT / "pursuit_strategy_comparison.pdf")

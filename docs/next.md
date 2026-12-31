# The workshop version (0.6): who builds what

Three threads work at the same time. Each one owns its files and only adds short hooks elsewhere. Branch from `claude/project-thread-x50ub2`, merge it often, and message the app thread when something is ready to join. Small, working merges beat one big one.

| Thread | Owns | Builds |
|---|---|---|
| App (`x50ub2`) | `main.gd`, `work.gd`, `phone.gd`, `perf.gd`, `acts.gd`, saving, release | Workshop with places for PCs, clients, jobs, money, buying, delivery, merging |
| Monitor (`r97h6d`) | `faults.gd`, `monitor.gd`, the "First start" step | A real-looking screen, benchmark, crashes, broken parts and replacing them by hand |
| Parts | `parts.gd`, `models.gd`, `names.json`, `screens.gd` (shop, options, info), part icons, cable kinds | Many more parts, cases, fans, cables, icons, an info page per part |

`build.gd`: the parts thread adds steps for new kinds of part and cable, the monitor thread adds only repair steps in `faults.gd`.

## Shared data

**A PC** is `{"pick": {role: part id}, "made": {mistakes}, "broken": {role: kind}, "step": n}`. `Parts.pick`, `faults.made` and `faults.broken` hold the one on the bench.

**Parts** in `Parts.LIST[role][id]` have, besides what is there today:
- `price` in euros, for every part. The guide price of a new one.
- `score` for `cpu` (about 1000 to 24000) and `gpu` (about 4000 to 32000). The benchmark points it can reach by itself.
- `noise` 1 (silent) to 10 for `cooler` and `fan`. `air` for `fan`, where 50 is normal. `open` for `case`, 0.5 (closed front) to 1.0 (mesh).
- New roles `fan` and `drive`. New roles go at the end of `Parts.ROLES`. A saved PC without a role gets the one in `Parts.READY`.

**Broken parts**, `faults.broken[role]`:
- `cpu`, `board`: `dead`
- `ram`: `dead` (light DRAM), `errors` (stop screen under load)
- `gpu`: `dead` (light VGA), `artifacts` (wrong colours and blocks, then black), `crash` (black screen under load), `worn` (hot and loud)
- `psu`: `dead` (nothing at all), `weak` (switches off under load)
- `cooler`: `dry` (old paste), `worn` (its fan barely turns)
- `drive`: `dead` (no system found), `slow`
- `fan`: `worn` (rattles, moves no air)

**How a PC behaves**: `Perf.of(pick, made, broken)`. The monitor shows these numbers and never works out its own, so clients, benchmark and parts list always agree.

## Hooks

- `g.buy(role, done)`: the monitor thread calls this when a broken part has to be replaced. The app opens the shop for that role, takes the money, sets `Parts.pick[role]` and calls `done.call(id)`, or `done.call("")` when the player backs out. Outside a job it is free.
- `Screens.options(g, pick, role, done, budget)`: the app calls this for `buy`. `done.call(id)`. A budget below 0 means no limit.
- `Icons.of(role, id) -> Texture2D`: a small picture of a part, made once and kept.
- `g.tested(result)`: the monitor calls this after every benchmark with `Perf.of(...)` plus `"done": true` when it ran to the end.
- `Faults.symptom()` keeps its form. Broken parts and mistakes can be there together; the first one the board would trip over shows first.

## Rules for everybody

- Drag, don't tap, for hand work. Parts drop right on their slot.
- Weak phones count: no engine lights, shadows or bloom. A finished PC stays under about 210 draws and 260k triangles. Full-screen pages should hide the 3D picture (`g.see(false)`) so it costs nothing.
- Everything must pass `TOUCH=1` (see README) before it is joined. Add your own play-through for what you build.
- Names only in `names.json`, sound-alikes, never a real brand.
- Words on screen: plain, short, real.

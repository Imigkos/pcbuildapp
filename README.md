# PC building game

A game that teaches you to build a real PC. You build a complete PC by hand in 26 steps in the real order: every screw, every cable, first start and closing up. You can choose the parts and check what fits, make real mistakes and find them at first start, practise without hints, or look for the fault in a broken PC.

**Try it:** open the [Phone test download](https://github.com/Imigkos/pcbuildapp/releases/tag/phone-test) on an Android phone and tap `pc-bench.apk`.

- `game/` is the Godot 4.8 project. Every model is made in code (`game/src/models.gd`); one unit is one centimetre.
- With a liquid cooler the radiator, pump and hoses come after the cables. The steps are data in `game/src/build.gd`. The kinds of hand movement they use (place, plug, screw, peel and so on) are in `game/src/acts.gd`.
- `game/src/parts.gd` lists the parts you can choose and the rules for what fits. It sets the measures that `models.gd` and `build.gd` use.
- `game/src/faults.gd` holds the mistakes a player may make, what the PC does because of them, and how each is found and fixed. `game/src/screens.gd` has the full pages.
- `game/src/catalog.gd` is the list of parts with a picture, the price and details on a tap. Its pictures are one sheet, `game/assets/icons.webp`, taken from the real models. After changing parts or models, draw it again: `ICONS=/some/folder godot --path game`, then copy `icons.webp` to `game/assets` and `icons.json` to `game/data`.
- `game/src/shop.gd` holds the rules of the workshop: clients, budgets, pay, ratings and what is saved. `game/src/workshop.gd` has its pages, and `game/src/swap.gd` changes one part of a finished PC by hand.
- `game/data/names.json` holds every maker and model name, with a second invented set. Names appear nowhere else.
- `tools/make_textures.py` draws the picture files, except `wood.png`, which has no script yet. `tools/test-key.p12` is a public key for test builds only.
- All lighting is in `game/shaders/light.gdshaderinc`: two lamps, one look into a blurred picture of the studio (`tools/make_lamps.py`), and a shadow picture that is redrawn only when a part moves. The engine's own lights, shadows and bloom are not used, so weak phones cope.
- `game/src/phone.gd` asks Android for the fastest screen speed and lowers the look in small steps if a phone can't keep up.
- `game/src/perf.gd` works out heat, noise, power, scores and crashes from the parts and faults. `tools/perf_check.gd` checks that it stays sensible.
- GitHub Actions builds the app on every push. Only a commit whose message starts with "Release" replaces the phone download.

Checks: `TOUCH=1 godot --headless --path game --fixed-fps 60` plays the whole build with a simulated thumb. `SHOT=/some/folder godot --path game` saves a picture of each step; `STEPS=3,7:2` picks some (counted from 0, with the action after the colon). With `TOUCH=1`: `PART=2` uses other parts (0 to 23; together they use every part), `SKIP=1` leaves out everything it can and then repairs it, `PRACTICE=1` plays without hints, `FAULT=1` finds every fault once. With `SHOT`, `STEPS` also takes pages and faults, such as `hunt=cpu:close`. `TOUCH=bends` measures how sharply the cables bend.

`WORK=1 TOUCH=1` checks the workshop: a thousand clients, every kind of part changed by hand, one PC built and sold (`ROLE=gpu` picks one part). `SHOP=/some/folder` with `--fixed-fps 60` saves pictures of its pages.

Not affiliated with any hardware maker.

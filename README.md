# PC building game

A game that teaches you to build a real PC. This version has one complete PC, built by hand in 25 steps in the real order: every screw, every cable, first start and closing up.

**Try it:** open the [Phone test download](https://github.com/Imigkos/pcbuildapp/releases/tag/phone-test) on an Android phone and tap `pc-bench.apk`.

- `game/` is the Godot 4.8 project. Every model is made in code (`game/src/models.gd`); one unit is one centimetre.
- The steps are data in `game/src/build.gd`. The kinds of hand movement they use (place, plug, screw, peel and so on) are in `game/src/acts.gd`.
- `game/data/names.json` holds every maker and model name, with a second invented set. Names appear nowhere else.
- `tools/make_textures.py` draws the picture files. `tools/test-key.p12` is a public key for test builds only.
- GitHub Actions builds the app on every push.

Checks: `TOUCH=1 godot --headless --path game --fixed-fps 60` plays the whole build with a simulated finger. `SHOT=/some/folder godot --path game` saves a picture of each step; `STEPS=3,7:2` picks some (counted from 0, with the action after the colon). `TOUCH=bends` measures how sharply the cables bend.

Not affiliated with any hardware maker.

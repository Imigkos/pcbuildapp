# PC building game

A game that teaches you to build a real PC. This is the phone test: slide a graphics card in, plug in its power, switch it on.

**Try it:** open the [Phone test download](https://github.com/Imigkos/pcbuildapp/releases/tag/phone-test) on an Android phone and tap `pc-bench.apk`.

- `game/` is the Godot 4.8 project. Every model is made in code (`game/src/models.gd`); one unit is one centimetre.
- `game/data/names.json` holds every maker and model name, with a second invented set. Names appear nowhere else.
- `tools/make_textures.py` draws the picture files. `tools/test-key.p12` is a public key for test builds only.
- GitHub Actions builds the app on every push.

Checks: `TOUCH=1 godot --headless --path game` plays the test with a simulated finger. `SHOT=/some/folder godot --path game` saves pictures of each step.

Not affiliated with any hardware maker.

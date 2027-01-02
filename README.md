# Weapon Evolution

Every piece is made by hand in three short moments: pour, hammer and cool. Good timing makes a masterpiece, and the best copy goes into your museum with a short true fact. Work through six ages and 18 pieces, from a flint knife to a star sword. Nobody is ever hurt: this is a game about making things.

A BanianTree Games project, made with Godot 4.7.2. See [IMPLEMENTATION_STATUS.md](IMPLEMENTATION_STATUS.md) for what is done and what is not.

## Play and change it
Open the folder in Godot 4.7.2 and press Play, or use a Codespace. Space does everything: press once to start pouring, again to stop, then in time with the rings. 1 to 4 switch tabs. A switches the autopilot, S changes the speed. Drag, or use the left and right arrows, to turn the 3D view.

```bash
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
godot --headless --path . res://tests/smoke.tscn
```

- Rules: `scripts/game.gd`. Picture area: `scripts/stage.gd`. Screen: `scripts/main.gd`.
- Numbers: `configurations/game.json`. Texts: `localization/en.json`.
- 3D models are made by `tools/build_models.py` (Blender, `-b --factory-startup -P`) into `assets/models.bin`. Pictures for cards are cut by `tools/build_art.py`, sounds are made by `tools/build_audio.py`.
- The shared code in `addons/bt_engine` is copied from [baniantree-game-engine](https://github.com/tgopinath1992/baniantree-game-engine) by `tools/sync_engine.sh`. Do not edit it here.

Every push is tested and built in the cloud. Code and art are all rights reserved, see [LICENSE](LICENSE) and [ASSET_LICENSES.md](ASSET_LICENSES.md).

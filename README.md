# LAN

![LAN](https://raw.githubusercontent.com/blazium-games/template_3d_lan/master/docs/media/header.png)

![LAN screenshot](https://raw.githubusercontent.com/blazium-games/template_3d_lan/master/docs/media/screenshot.png)

[Watch the preview (MP4)](https://github.com/blazium-games/template_3d_lan/blob/master/docs/media/preview.mp4)

Local ENet host and join, one spawn marker, and one hit. A port outside 1 to 65535 is rejected.

Follow-on scene: `scenes/pit.tscn`.

## What you get

- An opener (`scenes/opener.tscn`) on a small space base that hosts or joins a local ENet game. A host card shows the port, join host, and peer limit; the line under it shows the keys, or why a host or join was refused (red text, a card shake, and an error tone).
- A pit (`scenes/pit.tscn`) on a landing pad. Your pin is a KayKit Knight when you host and a Rogue when you join; each linked peer appears in the other outfit. The top band shows whether you are hosting or joined, how many peers are linked, vitality (with a bar), and the next marker. A notice line under the deck explains each event.
- Feedback: marker pads numbered `#1`, `#2`, ... with a rising beam, a hit flinch, a red flash, a floating `-1`, a short camera shake, and quiet sounds for link, leave, marker, hit, and refusal. Escape shows a "Paused" veil.
- The rules in `scripts/rules.gd`: ports outside 1 to 65535 are refused, an empty join host is refused, and a fifth peer is refused.
- Autowork tests and a scripted demo in `tools/capture/` that plays the loop and prints a pass or fail for each step.

## How to play

1. Press F (or left click) in the opener to host on port 7777. You move to the pit.
2. In a second window of the same project, press Space to join 127.0.0.1:7777. It moves to the pit too, and the host shows one linked peer.
3. In the pit, WASD (or the d-pad) slides the pin. F spawns a marker, moves the pin to it, and takes one point of vitality.
4. Escape pauses and resumes.

Hosting listens on every network interface (ENet's default), so other machines on your LAN can join. Change `lan_port` and `join_host` on the Opener node, or in `scripts/presenter.gd`. To join another machine, set `join_host` to its LAN address.

## Where to start editing

- `scripts/rules.gd`: the port, host, and peer checks, markers, and vitality.
- `scripts/presenter.gd`: the opener keys, host and join, and the hand-off to the pit.
- `scripts/follow.gd`: the pit keys, pin movement, and the status line.
- `scripts/crew.gd`: one KayKit adventurer with the shared Rig_Medium idle, walk, hit, and spawn clips.
- `scripts/veil.gd`: the pause veil.
- `scenes/opener.tscn` and `scenes/pit.tscn`: layout, props, lighting, camera, HUD, and sounds. `ui/hub_theme.tres` holds the HUD font and Hub colours.
- `tools/capture/demo_driver.gd`: the scripted demo. Run `res://tools/capture/capture.tscn` to watch it (set `DEMO_NO_CAPTIONS=1`, and `DEMO_NO_HUD=1`, for clean frames), or pass `-- lan_role=host` and `-- lan_role=join` to two windows to test the real F and Space keys on 127.0.0.1.

## Open

Download the editor from [blazium.app/download](https://blazium.app/download), or install it with:

```text
blazium-cli install latest-release
```

Open this folder and press Play. The main scene is `scenes/opener.tscn`.

## Controls

WASD or the d-pad moves the pin in the pit. Space or the south gamepad button joins from the opener. Escape or the Start button pauses. F, left click, or the west gamepad button is the primary action: host from the opener, spawn a marker and take a hit in the pit.

## Tests

From this folder, with `blazium` on your PATH:

```text
blazium --headless --path . -s res://run_tests.gd
python tools/check_names.py
```

Exit code 0 on both is the pass. Crash reporting is in [docs/crash-reporting.md](docs/crash-reporting.md). How to extend this starter is in [docs/engineer.md](docs/engineer.md).

Game MCP tools: `read_lan, reset_lan, set_halt, exercise_lan`. `exercise_*` calls one public rule method. Pass `action` and an `args` array. It is not eval. Headless Autowork does not start MCP unless you also pass `--enable-mcp`.

## Publish on Blazium Games

Games made from this starter can be published on [Blazium Games](https://blazium.games). Docs are at [docs.blazium.games](https://docs.blazium.games). Upload builds with `chauffeur` (the `@blazium-games/cli` package). The Blazium engine and the Blazium Games store are independent: a game on the store does not have to use the engine, and the engine does not require the store.

## Credits

Art, sounds, and the m5x7 font are CC0 packs from itch.io. See [assets/CREDITS.md](assets/CREDITS.md).

## Blazium Engine

[Blazium Engine](https://blazium.app) is the free MIT game engine. The editor belongs to it. `blazium-cli` installs editors, manages projects, remote-controls a running editor, and deploys to Steam and itch.io. Two lines ship: `blazium-dev` is the Godot 4.3+ line, and `blazium_4.8` is the Godot 4.8+ line. Hub, the crash reporter, skills, and subagents track `blazium_4.8`.

## Blazium Games

[Blazium Games](https://blazium.games) is a separate store, operated by Divine Games, Inc. It is the platform for playing and publishing games, applications, mods, and assets. A game on that store does not have to be made with the Blazium engine, and the engine does not require that store. `chauffeur` is the only upload tool for Blazium Games. Docs are at [docs.blazium.games](https://docs.blazium.games).

## Community

- Official website: [https://blazium.app/](https://blazium.app/)
- IndieDB blog: [https://www.indiedb.com/engines/blazium-engine](https://www.indiedb.com/engines/blazium-engine)
- Official community: [Discord](https://blazium.app/chat)
- Docs: [docs.blazium.app](https://docs.blazium.app)

## Platform

- Docs: [docs.blazium.app](https://docs.blazium.app) and [docs.blazium.games](https://docs.blazium.games)
- Skills: `npm install @blazium-engine/skills`
- Editor MCP: http://127.0.0.1:6506/mcp for scenes, scripts, and Autowork tools
- Game MCP: http://127.0.0.1:6507/mcp for this starter only
- CLI: [blazium-cli](https://github.com/blazium-games/blazium-cli) installs the editor. It is not the Games uploader.
- Hub: [BlaziumHub](https://github.com/blazium-games/blazium-hub) opens projects in the editor
- Launcher: [BlaziumLauncher](https://github.com/blazium-games/games_launcher) plays store games. It does not open this starter.
- Support: [blazium-games/support](https://github.com/blazium-games/support/issues). Status: [status.blazium.games](https://status.blazium.games)

Run one starter at a time. Every starter uses ports 6506 and 6507.

## Support

- Bugs in this starter: open an issue on this repository.
- Engine bugs: [blazium-games/blazium](https://github.com/blazium-games/blazium/issues).
- Store, account, or payment issues: [blazium-games/support](https://github.com/blazium-games/support/issues) or [blazium.games/support](https://blazium.games/support). Email [support@blazium.games](mailto:support@blazium.games) for account and payment problems. Do not post passwords, login codes, API keys, or payment details.
- Security reports: use the private advisory on [blazium-games/support](https://github.com/blazium-games/support/security/advisories/new). Do not open a public issue.
- Status: [status.blazium.games](https://status.blazium.games).

## License

Licensed under the MIT License. See [LICENSE](LICENSE).

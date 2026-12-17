# Review: LAN starter (phase 2)

## What was missing or weak

- Art: both scenes were one green box deck and one orange box pin on a flat blue background. Host and joiner looked identical, and linked peers were not visible at all; only a number in the status line changed.
- Readability: the opener had a single text line for keys and refusals. The port, join host, and peer limit that the rules check were not shown anywhere. In the pit, markers left no trace (only the pin teleported), and a hit only changed a number.
- Feedback: no sound, no animation, no visible reaction to a refused host or join beyond replacing the text. No visible pause state (Esc froze the game silently).
- Lighting: a flat colour background, unshadowed sun, no fog or glow.
- Docs: README used relative media links (broken in the downloaded zip), had no credits and no publish section.

## What changed

- Art (CC0, see `assets/CREDITS.md`): KayKit Space Base Bits terrain tiles, landing pads, base modules, tower, wind turbine, lander, solar panels, rocks, cargo and lamps dress both scenes. KayKit Adventurers Knight (host) and Rogue (joiner) replace the box pin, with idle, walk, hit and spawn clips from the shared Rig_Medium libraries (`scripts/crew.gd`).
- Opener: a host card in Hub colours lists the role, port, join host, peer limit, and keys. The Knight stands on the HOST pad and the Rogue on the JOIN pad. A refused host or join turns the notice and the failing row red, shakes the card, and plays an error tone.
- Pit: your pin wears the Knight when hosting and the Rogue when joined; each linked peer appears around the pad in the other outfit with a spawn clip. F drops a numbered `#n` pad with a rising beam where the marker spawned, then the pin flinches, the screen flashes red, a `-1` floats up, the camera shakes briefly, and the vitality bar drops. A hit at vitality 0 says it was clamped. A notice line explains each event (link, leave, marker, hit).
- Sound: link, leave, marker, hit and refusal tones, trimmed to under 1 s and played at -8 to -12 dB.
- HUD: m5x7 font via `ui/hub_theme.tres`, #231C37 panels with an #AD41DE accent, a "Paused / Esc or Start to resume" veil (`scripts/veil.gd`), and a "Made with Blazium" line.
- Lighting: procedural dusk sky, shadows, filmic tonemap, light fog and glow, and a violet fill light over the pad.
- Demo driver: Hub-styled caption band, `DEMO_NO_CAPTIONS=1` and `DEMO_NO_HUD=1` for clean frames, and real keyboard, mouse and gamepad input is dropped so recordings repeat.
- README: absolute media URLs, header image, a "Publish on Blazium Games" section, and credits.

Rules, node paths used by tests, MCP and the driver (`Opener`, `Follow`, `PitPin`, `SpawnPin`, `Hud/StatusLine`), and the status line text are unchanged.

## Still left

- Peers are shown as local stand-ins only; positions, markers and hits are not replicated over ENet. That is the next step for a real game (MultiplayerSpawner / MultiplayerSynchronizer or RPCs).
- The first headless import prints `ERROR: Parameter "t" is null.` once per KayKit model (engine importer bug); a second import is clean.
- The host card uses a proportional font, so the value column is only roughly aligned.

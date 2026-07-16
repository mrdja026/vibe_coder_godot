# Prompt God: Funemployed

A satirical unemployment-survival typing game built with Godot 4.6 (1024x768, 4:3, pixel art).
You are jobless, tired, and one vibe-coding session away from either a shipped game or a breakdown.

The presentation is a warm lo-fi study room (Kenney CC0 pixel art, lamp glow, vignette):
a skippable intro where Wayne — your wall-dwelling motivational infrastructure — explains the
slot economy, fade transitions with day title cards, occasional family visits (+morale, cat
included), and a non-interactive finale where the door opens, sunlight floods the room, and
the cat and wife walk in.

## Run it

```
godot --path .
```

or open the folder in the Godot editor and press F5.

## How to play

- Each day grants **8 action slots** (fewer if you go to bed exhausted).
- **COUNSELING (4)** — lowers Stress; on a breakthrough, morale gains are boosted for 48h.
- **JOB HUNT (4)** — needs Morale 60+. Big morale spike on success, steep penalty on rejection.
- **BRAIN ROT (1)** — instant dopamine with diminishing returns. The Algorithm will ask for one more turn.
- **VIBE CODE (1–3)** — the typing mini-game. Type the prompt; the red `#ff455e` characters are
  syntax-critical: hitting them raises quality and morale, missing them ships bugs and burns XP.
  High Fatigue shortens the timer, warps the text (shader) and makes the red characters vibrate.
- **XP milestones**: 250 → IDE snippets, 500 → CLI scripts, 750 → Markdown/JSON (with an
  auto-generate button at a 50% XP penalty), **1000 → LAUNCH GAME** and the win sequence.
- **Auto-save & permadeath**: the game saves after every slot decision; hit Morale 0 at Fatigue 100
  and the save file is deleted. No reloads.
- When morale bottoms out the world clamps to a 4-color gray palette with scanlines.

## Audio

Three calm lo-fi procedural patterns (GDScript `AudioStreamGenerator` synth, Strudel-inspired)
with ~2.5s crossfades between states:
- **The Unemployed Void** — slow warm maj7 chord pads, sparse degrade dropouts, faint crackle (low morale)
- **Script Kiddie** — soft 80 BPM brushed pulse with detuned rhodes-ish stabs (normal days)
- **Prompt God Flow State** — gentle rippling pentatonic arpeggio over a sub anchor (flow / victory)

## Tests

```
godot --headless --path . res://tests/LogicTest.tscn     # economy, save, permadeath
godot --headless --path . res://tests/UISmokeTest.tscn   # typing session end-to-end
godot --headless --path . res://tests/WinFlowTest.tscn   # launch day -> recruiter -> exit door
godot --path . res://tests/ScreenshotTest.tscn           # renders screenshots to project root
```

## Credits

- Font: [m5x7 by Daniel Linssen](https://managore.itch.io/m5x7) (free, attribution appreciated)
- Pixel art: [Kenney](https://kenney.nl) CC0 packs — Roguelike Indoors, Roguelike Characters,
  Roguelike/RPG pack (see `assets/art/CREDITS.md`). The cat is procedural.

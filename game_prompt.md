# Fable 5: Godot Game from Default ADR — Stage-by-Stage Prompt

## Stage 1: Research & Web Search
Search the web for best practices on:
- Godot 4 2D game architecture and scene composition (1024x768, 4:3, pixel art)
- Resource management / incremental game patterns in Godot
- Typing mini-game implementations (WPM tracking, highlighted character input)
- Bionic Reading / high-focus text rendering techniques in Godot (RichTextLabel, BBCode)
- 9-slice StyleBoxTexture setup and 4x4 pixel grid alignment
- ShaderLab for Godot: 2D canvas item shaders (gray state, fatigue distortion vertex shader)
- Strudel REPL / TidalCycles-style live coding audio integration in Godot
- Auto-save / permadeath save patterns (no manual reload)
- Pixel-art font recommendations: m5x7, PixelOperator, monospaced bitmap fonts
- Godot UI scaling with `viewport` stretch mode and `keep` aspect

## Stage 2: Project Setup & Scene Tree
Create a Godot 4 project with:
- `project.godot`: 1024x768 viewport, stretch mode `viewport`, aspect `keep`, nearest-neighbor texture filter
- Master scene `MainGame.tscn` with the tree:
  - `Node2D` (MainGame)
    - `Node2D` (EnvironmentalLayer): RoomBackground, ExitDoor (ColorRect placeholders)
    - `Node2D` (CharacterLayer): WayneHelper, FamilyNPC (ColorRect placeholders)
    - `CanvasLayer` (UILayer):
      - `Control` (MainHUD) — anchors Full Rect
        - `HBoxContainer` (TopStatusBar): MoraleBar, StressBar, FatigueBar (ProgressBar)
        - `MarginContainer` (CenterWorkspace): PanelContainer (StyleBoxTexture, 4px padding)
          - `GridContainer` (SlotEconomyView)
          - `Control` (TypingSimEngine):
            - `RichTextLabel` (PromptDisplay)
            - `LineEdit` (InputCatch, hidden)
        - `HBoxContainer` (BottomActionBar): ActionTherapyBtn, ActionJobSearchBtn, ActionBrainRotBtn, ActionVibeCodeBtn

## Stage 3: Resource System & Stats
Implement the stat matrix with these signals:
- `Dopamine (Morale)` — 0–100, high unlocks Job Hunt, low grays buttons
- `Stress` — 0–100, high increases failure modifiers, low enables Flow State
- `Fatigue` — 0–100, high reduces next day's slots, low grants full 8 slots
- `ProgressionXP` — 0–1000, unlocks typing formats: Q&A → IDE → CLI

Include:
- `resources/player_stats.gd` (extends Resource or autoload singleton)
- Auto-save after every action slot decision (no manual reload)
- Fail state: Morale <= 0 AND Fatigue >= 100 → Game Over

## Stage 4: 8-Slot Economy & Day Cycle
- Each virtual day grants 8 action slots
- Actions consume:
  - Counseling: 4 slots (reduces Stress, morale multiplier for 48h, RNG success)
  - Job Hunt: 4 slots (morale spike on success, steep penalty on failure)
  - Distraction Loops: 1 slot (instant morale, recursive "one more turn?" prompt)
  - Vibe Coding: 1–3 slots (flow state, mitigates Fatigue, generates XP)
- End day when slots = 0 → auto-save → new day

## Stage 5: Vibe Coding Typing Mini-Game
Implement `TypingSimEngine`:
- Display text blocks in PromptDisplay (RichTextLabel)
- Highlight specific syntax characters in red (`#ff455e`) using BBCode
- Hidden InputCatch (LineEdit) intercepts keyboard
- Hitting a highlighted char → quality up, micro-morale bonus
- Missing a highlighted char → bug introduced, XP reduced
- Fatigue modifier: text speeds up and blurs up to 20%, highlighted chars vibrate

Success formula:
```
P = Base_Success + (WPM / 200) - (Stress / 100)
```

Progression levels:
- Level 1: Unstructured prompts, 50% highlighted chars
- Level 2: StackOverflow snippets
- Level 3: Natural language scripts
- Level 4: Markdown/JSON blocks, can auto at 50% XP penalty

End-screen: Net WPM, accuracy, satirical "$0 earned" message.

## Stage 6: Progression & Unlocks
- 1,000 XP → unlock "Launch Game" slot
- Accelerated 24-hour cycle with simulated sales dashboard
- Reward: $300 virtual payout
- Win: corporate recruiter message → exit door activates → helper NPC concludes

## Stage 7: Shaders
1. **Gray State Shader** (canvas_item): clamp to 4-color palette (#121216, #3a3f58, #8a8fc4, #f4f4f4), horizontal scanline overlay
2. **Fatigue Distortion Shader**: vertex sine wave offset on red highlighted letters, amplitude scales with Fatigue variable, max 4px displacement

## Stage 8: Audio with Strudel
- Pattern A ("The Unemployed Void"): irregular `.layer()`, sparse `.degrade()`
- Pattern B ("Script Kiddie"): 120 BPM, steady `.struct()` metronome
- Pattern C ("Prompt God Flow State"): complex note subdivisions, cascading synth scales

## Stage 9: Art & Polish
- Placeholder strategy: ColorRect nodes with distinct colors
  - UI backgrounds: `#1a1c2e` (dark blue cyberpunk)
  - Highlight characters: `#ff455e` (vivid red)
- Pixel grid: all UI aligns to 4x4 pixel grid
- Font: m5x7 or PixelOperator, strict pixel increments
- Upgrade path: ColorRect → TextureRect/Sprite2D with .png spritesheets

## Stage 10: Final Integration & Testing
- Wire all signals and scenes
- Test auto-save permadeath flow
- Verify shader swapping (normal / gray-state)
- Balance stat rates (XP gain, stress accumulation, fatigue drain)
- Set up color palette swap on win (dark → vibrant)

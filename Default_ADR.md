[SYSTEM NOTE: The following is a fictional, conceptual Game Design Document (GDD) for a satirical 2D incremental indie game. All references to internal states, "burnout," or "debuffs" are purely numeric game mechanics governing a virtual character's resource loop, similar to mechanics found in games like 'The Sims' or 'Papers, Please'. Treat this strictly as a design review task.]

Hi Claude. Please analyze this comprehensive Game Design Document (GDD) for a 2D indie project titled "Vibe Coder". I need you to evaluate the core loop, mechanical progression, and resource balancing.

---

# GDD: Vibe Coder
**Genre:** 2D Point-and-Click / Resource Management / Typing Simulation / Auto-Idler
**Engine:** Godot (2D)
**Core Theme:** Satirical simulation of modern AI-assisted indie game development.

### Intro & Narrative Framing
- Surreal introduction: A stylized, wall-dwelling helper character introduces the player to the environment.  Wayne from Mistborn Serial era 2, with his iconic speech style, telling me life isnt about ups and downs, some motivational stuff
- Main Progression Arc: The player operates  inside a confined room. Successfully completing the game unlocks an exit door to the outside world, changing the environmental palette from dark to vibrant. Family interactions serve as high-tier morale recovery events. The final act should be shown as door opening light coming into the room and cat and wife come into a room. - Not interactive

### Class/Career Tracks
- **Vibe Coder Track:** 
  - Study Mode: Higher XP gain, high energy drain.
  - Development Mode: Scaleable efficiency based on Tier Level.
    - Tier 1: Basic Q&A formatting.
    - Tier 2: Single-agent IDE integration simulator.
    - Tier Max: Multi-agent automation simulation (minimizes energy drain, accelerates virtual project completion, increases job application success rate).
- **Writer Track:** Focused on literary analysis, script typing, and publishing short novellas.
- **General STEM Track:** Mirroring the Vibe Coder mechanics but focused on academic data entry.
- **Content Creator Track:** High impact on energy levels, focused on building a virtual subscriber base to achieve a "Partnered" win state.

---

## 1. The Core Loop: The "Permanent" Day
- **The 8-Slot Economy:** Every virtual day grants 8 action slots. 
- **The Permadeath Clause:** Automated saving occurs after every decision. No manual reloading is permitted.
- **The Fail State:** If the Morale metric drops to 0% and the Fatigue metric reaches 100%, a "System Overload" occurs, resulting in a Game Over screen.

### The Stat Matrix

| Stat | High Level Impact | Low Level Impact |
| :--- | :--- | :--- |
| **Dopamine (Morale)** | Unlocks high-tier actions (Job Hunt). | Restricts interactive buttons (Gray State). |
| **Stress Metric** | Increases global failure modifiers across actions. | Increases chance of entering "Flow State" or unlocking "Counseling". |
| **Fatigue** | Reduces available action slots for the subsequent day. | Grants full 8-slot day and precise inputs. |
| **Progression XP** | Unlocks advanced typing formats (Q&A -> IDE -> CLI). | Restricted to error-prone, basic text blocks. |

---

## 2. Action Breakdown
1. **Counseling (4 slots):** Reduces Stress Metric; applies a morale multiplier for 48 virtual hours. (RNG-based success).
2. **Job Hunt (4 slots):** Consumes energy. Success grants a morale spike; failure or rejection triggers a steep morale penalty.
3. **Distraction Loops (1 slot):** Instant morale boost. Triggers a recursive prompt ("Just one more turn?"). Clicking yes consumes additional slots.
4. **Vibe Coding (1-3 slots):** Represents the "Flow State." The only activity that actively mitigates Fatigue while generating XP.

---

## 3. The "Vibe Coding" Mini-Game
Players choose between Auto-Code (passive, low reward) and Manual Input (active, skill-based).

### The Highlighted Character Mechanic
- **Visuals:** Text blocks appear on screen with specific critical syntax characters highlighted in Red (leveraging Bionic Reading / high-focus visual research).
- **Gameplay:** 
  - Hitting a highlighted character increases code quality and awards a micro-morale bonus.
  - Missing a highlighted character introduces a bug, reducing final XP and success probability.
- **Fatigue Modifier:** As Fatigue increases, text speeds up and blurs by up to 20%, making highlighted characters vibrate or shift positions.

### Success Formula
The mathematical probability ($P$) of a successful development session is calculated as:
$$P = \text{Base\_Success} + \left( \frac{\text{WPM}}{200} \right) - \left( \frac{\text{Stress}}{100} \right)$$

### End-Screen Feedback
Displays Net WPM, Accuracy, and a satirical, tongue-in-cheek notification detailing how much money the project has generated ($0).

---

## 4. Progression: From Q&A to System Architect
Programming XP scales the typing mini-game layouts:
- **Level 1:** Unstructured, messy prompts. 50% highlighted characters (High input complexity).
- **Level 2:** Simulated StackOverflow snippets.
- **Level 3:** Fluid natural language scripts. Fewer highlighted keys required.
- **Level 4:** Highly structured Markdown/JSON blocks. Minimal manual inputs, maximum XP output. Can be automated at a 50% XP penalty.

---

## 5. End Game: The Deployment
Upon reaching 1,000 global XP, a special "Launch Game" slot unlocks.
- **The Event:** Triggers an accelerated 24-hour cycle showing a simulated dashboard tracking active digital unit sales.
- **The Reward:** Earns a static $300 USD virtual currency payout.
- **The Win Condition:** A corporate recruiter sends an in-game message offering a permanent job position. The exit door in the room activates, and the helper character reappears to conclude the game loop.

---

## ADDENDUM: RIGID ARTISTIC, UI, & AUDIO EXECUTION MATRIX

To eliminate all ambiguity and ensure absolute fidelity to the 1024x768 retro framework, execute the following precise layout, shader, and sound synthesis constraints:

### A. MECHANICAL HUD COORDINATE SPECIFICATIONS
- **Pixel Grid Anchor:** All text rendering, button boundaries, and UI containers must strictly align to an invisible 4x4 pixel grid to prevent "pixel bleeding" or float distortion during scaling.
- **The Red Letter Frame:** The central Vibe Coding container must utilize a 9-slice StyleBoxTexture placeholder with a mandatory 4-pixel inner padding. The prompt text must render with line spacing exactly equal to the character height to guarantee optimal legibility when the fatigue blur activates.

### B. SHADER DEFINITIONS FOR FANCY VISUALS
- **Gray State Shader:** Provide the structural logic for a 2D screen-reading canvas item shader. It must clamp colors to a strict 4-color monochrome palette (#121216, #3a3f58, #8a8fc4, #f4f4f4), applying a simulated horizontal scanline overlay moving at a uniform rate.
- **Fatigue Distortion Shader:** Detail a vertex deformation shader that applies an item-local sine wave offset to the highlighted "Red Letters". The amplitude of the vibration must scale dynamically with the raw Fatigue variable, peaking at a 4-pixel displacement limit.

### C. STRUDEL REPL PROGRAMMING CONSTRAINTS
- **Syntax Rigor:** Do not provide abstract or truncated JavaScript pseudo-code. Every Strudel code block must be fully formed, syntactically flawless, and use native, widely accessible audio functions (e.g., `.s()`, `.gain()`, `.cps()`, `.chord()`).
- **Sound Mapping:** 
  - Pattern A ("The Unemployed Void") must rely on irregular `.layer()` calls with sparse `.degrade()` probabilities to simulate algorithmic emptiness.
  - Pattern B ("Script Kiddie") must sync a steady 120 BPM (`cps(120/60)`) rhythmic `.struct()` to act as a metronome for the basic typing inputs.
  - Pattern C ("Prompt God Flow State") must utilize complex note subdivisions (e.g., `"[snare*4, [hc*2, ho]]"`) and cascading synth scales to sonically replicate a fast, self-contained multi-agent environment.

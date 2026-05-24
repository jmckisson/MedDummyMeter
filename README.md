# MedDummyMeter

A damage meter for Medievia. It listens for combat events sent by the game over GMCP and renders a live, color-coded breakdown of damage in a floating Geyser window.

Note that this will only work while fighting a target dummy or boss target dummy.

### Description

MedDummyMeter tracks every damage tick the game emits and aggregates it across three axes, for every player in your formation:

- **Per player** — Who dealt how much, total and DPS, sorted descending with an animated, class-colored gauge (Warrior red, Cleric green, Mage blue, Thief yellow).
- **Per skill** — For any player, a breakdown of skills used, each colored by damage type (melee orange, spell blue, ranged green, elemental purple). Drill into a single skill to see cast count, average, crit count / rate, crit average, min / max, and per-round cast and damage stats.
- **Per round** — Each round is recorded separately. Drill into a round to see which skills hit and for how much, or view round-summary stats (avg hits/round, avg damage/round, multi-hit rounds, pre-round hits, etc.).

### Usage

`/dm` — toggle the meter window on/off.

#### Navigating the window

- Click a player row to drill into that player's skill breakdown.
- Click a skill row to see the per-skill detail view.
- A separate tab/button switches to the per-round breakdown for the selected player; clicking a round shows skills used that round.
- Right-click the bottom right information display, to naviate back one level.
- Click the Rpt button to be shown a textual report of the currently displayed panel
in your terminal.

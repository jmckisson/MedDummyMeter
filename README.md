# MedDummyMeter

A damage meter for Medievia. It listens for combat events sent by the game over GMCP and renders a live, color-coded breakdown of damage in a floating Geyser window.

Note that this will only work while fighting a target dummy or boss target dummy.

### Description

MedDummyMeter tracks every damage tick the game emits and aggregates it across three axes, for every player in your formation:

- **Per player** - Who dealt how much, total and DPS, sorted descending with an animated, class-colored gauge (Warrior red, Cleric green, Mage blue, Thief yellow).
- **Per skill** - For any player, a breakdown of skills used, each colored by damage type (melee orange, spell blue, ranged green, elemental purple). Drill into a single skill to see cast count, average hit (misses left out), crit count / rate, crit average, min / max, and per-round cast and damage stats.
- **Per round** - Each round is recorded separately. Drill into a round to see which skills hit and for how much, or view round-summary stats (avg hits/round, avg damage/round, multi-hit rounds, pre-round hits, etc.).

### Usage

`/dm` - toggle the meter window on/off. The window opens when you first install the package; after that it stays open or closed the way you left it.

`/dmreport` - print a text report of the current view in your terminal.

#### Navigating the window

- Click a player row to drill into that player's skill breakdown.
- Click a skill row to see the per-skill detail view.
- At the bottom of a player's skill list, the **Per-Round Breakdown** and **Round Statistics** rows open the round views; clicking a round shows the skills used that round.
- Right-click a row or the footer to go back one level. Right-clicking from the top-level view opens the fight history, where you can pick an earlier fight to view.
- A player's DPS is measured from their first hit to their latest. The group DPS at the bottom of the main view covers the whole fight.
- Click **Rpt** to print a text report of the current view in your terminal.
- Click **Clr** to clear the fight you are viewing (or, from the fight history, all fights).

With MedUI installed, the window takes on your MedUI theme, can be opened from the Companion Bar, and can live in a Muxlet pane.

# Free QoL — CurseForge

## Fields

- **Project name:** Free QoL
- **Summary:** Small helpers for WoW Forever: new spell ranks replace the old ones on your bars, automatic repair and junk selling, durability warnings, decline duels.
- **Main category:** Miscellaneous
- **Extra categories:** Action Bars, Bags & Inventory
- **Logo:** `images/FreeQoL-logo-1024.png` (the 400 px version is there if needed)

## Gallery (title — description)

1. `images/fqol_1.png` — **Free QoL** — Small things WoW Forever players do by hand every day, done for you. Each one can be turned off.
2. `images/fqol_2.png` — **New ranks, on your bars** — When you or your pet learn a higher rank, every lower rank of that spell on your bars is replaced, and one chat line says so.
3. `images/fqol_3.png` — **Merchants, handled** — Repairs everything (with guild money when your guild allows it), then sells grey items.
4. `images/fqol_4.png` — **Durability and duels** — A line when your equipment falls under your chosen percentage, a warning when an item breaks.

The slides have dashed frames waiting for screenshots: see `curseforge/shots/README.md`, then run `python3 curseforge/build_gallery.py` from the repo root.

---

## Description (paste into the Markdown editor)

# Free QoL

Small things WoW Forever players do by hand every day, done for you. Each one can be turned off.

## New spell ranks on your bars

When you (or your pet) learn a higher rank of a spell, every lower rank of that spell on your action bars is replaced by the new one, with a chat line per spell. Only a spell whose best rank just changed is swapped: a lower rank you put on a bar on purpose stays. It waits for the end of a fight. `/fqol uprank` checks your bars now.

## Faster auto loot

With the game's auto loot, every item is taken at once, before the loot window is even drawn. Hold the auto-loot key (Shift) to loot by hand. Optional: no "Bind on Pickup" question when you loot alone.

## Merchants

- Repairs everything, with your guild's money when your guild allows it (and says who paid).
- Sells grey items and says what they brought.
- Hold **Shift** while opening a merchant to do neither.

## Durability

A chat line when your equipment falls under the percentage you choose (20% by default), and a warning when an item breaks.

## Duels

Decline duel requests by themselves (off by default).

Part of the **Free suite**: options open in Free Hub when it is installed.

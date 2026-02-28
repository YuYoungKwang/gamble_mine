# Gamble Mine (Prototype)

Minesweeper-style exploration + gambling mining roguelike prototype based on the provided design PDF.

## Run

Use LOVE 11.x:

```bash
love c:\HiFive\gamble_mine
```

## Controls

- `LMB`: reveal tile (exploration)
- `RMB`: toggle flag (mark mining target)
- `Space`: resolve mining for all flagged tiles
- `R` in shop: reroll shop inventory
- Number keys (`1`..`9`) in shop: buy item
- `Enter` in shop: continue to next stage
- `R` on game over / victory: restart run
- `F9`: toggle language (Korean / English)
- `F10`: toggle low-res mode
- `F11`: toggle fullscreen desktop mode
- `Esc`: quit

## Implemented Systems

- Stage-based run loop (4 stages, stage target score)
- Score and coin separation
  - Stage score resets each stage
  - Coins persist through the run and are used in the shop
- Minesweeper-like board
  - First click safe (clicked cell + adjacent cells have no traps)
  - BFS-style automatic reveal for empty zero-adjacent tiles
  - Reveal hint number = adjacent gem count (not adjacent trap count)
  - Flag-based mining resolution
- Scoring formula per mined gem:

```text
base gem value * combo multiplier * risk multiplier * relic multiplier * market multiplier
```

- Risk multiplier based on exploration ratio
- Gem market multipliers with volatility by gem type
- Shop with:
  - Relics (permanent run buffs)
  - Deck tuning options (changes gem/trap distribution)
  - Fortune/contract cards (next-stage temporary effects)
  - Ghost contracts 10 types (high-risk, high-reward stage modifiers)
  - Rarity/weight-based offers with duplicate limits
- Blind + boss passive layer per stage
  - Stage blind rule mutation (market chaos / no safety / high stakes / greed field)
  - One boss passive per stage
- Policy separation for item effects
  - `run`: persistent for current run
  - `stage`: applied to next stage only
  - `instant`: immediate effect at purchase
- Impact feedback + UX polish:
  - Screen shake and color flash on key events (trap, crit, chain, stage clear, fever)
  - Particle bursts and floating score text on reveal/mine events
  - Compact toast notifications instead of a large log panel
  - Card-style top HUD (run status / tactics / market)
  - Procedural SFX (no external files): reveal, mine, crit, chain, trap, fever, shop, clear
  - Large combo pump overlay with break animation
  - Sequential mining resolution on `Space` (flagged cells process one-by-one with timing + effects)
- Fullscreen desktop-first presentation with nearest-neighbor filtering and high-fidelity low-res scaling (about 90% internal resolution, default ON)

## Notes

- This is a gameplay prototype focused on systems, not final art/audio.
- Balancing values are intentionally exposed in `main.lua` for quick tuning.

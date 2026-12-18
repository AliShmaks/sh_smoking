<h1 align="center">sh_smoking</h1>
<p align="center">
  A realistic smoking and vaping system for FiveM (QBCore / Qbox).<br>
  <b>By Shararah Scripts</b>
</p>

---

## Features

- Manual cigarette system: take it out, light it with a lighter, puff, move it between hand and mouth, put it out.
- Realistic sequences: cigarette from the pocket, lighter prop and flame, hand-to-mouth movement.
- **Give a lit cigarette** to the nearest player.
- Coughing if you puff too fast.
- Manual vape: left click to puff, one vape juice lasts 60 puffs (see below).
- Optional smoking shop with target zones and map blip.
- Server-side tracking of the remaining cigarette; stress relief only for puffs the server confirmed.
- Supports `ox_inventory` or `qb-inventory`, `ox_target` or `qb-target`, and several notification systems.

## Requirements

| Resource | Notes |
|---|---|
| `qb-core` (or `qbx_core`) | framework |
| `ox_lib` | required |
| `ox_inventory` **or** `qb-inventory` | choose in `shared/config.lua` |
| `ox_target` **or** `qb-target` | only for the optional shop |

## Installation

1. Put the folder `sh_smoking` in your `resources` folder.
2. Add the items to your inventory:
   - **ox_inventory:** paste `items/ox_inventory.lua` into `ox_inventory/data/items.lua`
   - **qb-inventory:** paste `items/qb_core.lua` into `qb-core/shared/items.lua`
3. Copy all pictures from the `images` folder into your inventory's images folder
   (`ox_inventory/web/images/` for ox).
4. Open `shared/config.lua` and set your inventory, target and notify type (defaults: `ox`).
5. Add to `server.cfg` **after** all the requirements:
   ```cfg
   ensure sh_smoking
   ```

## Items

`marlboro`, `cedars`, `winston`, `davidoff` (cigarette packs), `cigs` (single cigarette),
`cohiba`, `padron` (single cigars, 5000 each in the shop), `vape`, `vapejuice`, `lighter`.

## Controls

| Key | Action |
|---|---|
| **E** | Light the cigarette (uses the lighter) |
| **Left click** | Puff. In the hand: one slow, full puff. In the mouth: rapid puffs (click faster = puff faster) |
| **R** | Move the cigarette between hand and mouth (stays lit) |
| **X** | Put out / throw away |
| **G** | Give the lit cigarette to the nearest player (**E** confirms, **G** cancels) |

- Too many quick puffs in the mouth position (default 6 within 2.5 seconds) makes the player cough.
- The cigarette item is removed when it is lit; the remaining bar only drops when a puff is taken.
- Keys, per-puff consumption, stress per puff, animations and smoke are all in `Config.Cigarette`.

## Realistic sequences

`Config.Cigarette.RealisticSequences = true` turns them on, `false` gives the simpler behaviour.

- Use the item: the cigarette comes out of the back pocket into the hand.
- **E:** cigarette to the mouth, lighter out of the pocket, flame, lighter back, cigarette back to the hand.
- **R:** the hand reaches up to the mouth; the cigarette is only attached when the hand is really there.

## Vape

| Key | Action |
|---|---|
| **Left click** | One puff: the vape goes to the mouth, smoke comes out, and the hand comes back down |
| **X** | Put the vape away |

- The vape is **not consumed**. It only needs `vapejuice`.
- One `vapejuice` fills the tank with `Config.Vape.PuffsPerJuice` puffs (default 60, a cigarette is 20).
  The bar in the panel shows how much juice is left.
- When the tank is empty, the next puff uses another `vapejuice` automatically. No juice = the vape is put away.
- The tank is saved in the player metadata (`vapetank`), so it survives relogs.
- Smoke size, stress per puff, animations and the hand position are in `Config.Vape`.

When you use the vape, the player first takes it out of the pocket (the same pocket animation as the cigarette).
Turn it off with `Config.Vape.PocketDraw = false`.

### Vape prop

The vape uses the standard GTA/FiveM prop configured in `Config.Vape.Prop` (`ba_prop_battle_vape_01`).
No separate `sh_vape_model` resource is required.

### Fit the vape in the hand (`/vapefit`)

Use the vape, then type `/vapefit`. The keys are shown on screen:
Arrows move it, **Q / E** move it up / down. To rotate: press **1 / 2 / 3** to pick the axis (X / Y / Z), then turn the
**mouse wheel**. Hold SHIFT for fine steps. **F** freezes the "vape at the mouth" pose so you can check it there,
**ENTER** finishes. (No numpad needed.)
The final line is printed in the F8 console: paste it into `Config.Vape.Hold`.
`/vapepose x y z rx ry rz` and `/vapebone boneId` set exact values.

## Cigars (`cohiba`, `padron`)

Single items, no packs. They work exactly like a cigarette: use it (it comes out of the back pocket),
**E** light it (needs a `lighter`, the cigar is used up when lit), left click puffs, **R** hand/mouth, **X** put out, give it to a player.
Their settings are in `Config.Consumables` (`prop`, and `hold` / `mouth` = where the cigar sits in the hand / mouth).
Fit a cigar (or a cigarette) exactly as you want with **`/cigarfit`** (in the hand) or **`/cigarfit mouth`** (also where it sits in the mouth when it is lit): arrows move it, **Q / E** up / down,
keys **1 / 2 / 3** pick the axis and the **mouse wheel** rotates it, SHIFT = fine steps, **ENTER** = done.
The numbers to paste into `hold` / `mouth` are printed in F8. (`/cigpose`, `/cignudge`, `/cigsave` also work.)

## Smoking shop

`Config.UseTargetShop = true` creates target zones where players can buy smoking items, and
`Config.Blips` adds the map blip. Set it to `false` if you sell the items another way.

## Developer fitting tools

The fitting/debug commands below are ACE-restricted (`RegisterCommand` restricted mode). They are not available to ordinary players. Grant trusted developers/admins the `command` ACE permission, for example:

```cfg
add_ace group.admin command allow
```

Only grant this permission to trusted staff, because it authorizes restricted commands across resources.


| Command | Purpose |
|---|---|
| `/cigpreset 1-8` | Try ready-made hand positions |
| `/cignudge hand\|mouth px\|py\|pz\|rx\|ry\|rz amount` | Move the cigarette a little |
| `/cigpose hand\|mouth x y z rx ry rz` | Set exact values |
| `/cigbone hand\|mouth boneId` | Try a different bone |
| `/cigpuff 1-6` | Try another smoking clip |
| `/cigtime move swapMs totalMs` / `/cigtime puff durationMs smokeDelayMs` | Change timings live |
| `/cigsave` | Print final numbers in F8 to paste into `Config.Cigarette.Hold` / `Mouth` |
| `/cigscan Draw\|Light\|MoveIn\|MoveOut` | Print hand positions in F8 |
| `/cigseq debug` | Sequence debugging |
| `/cigpose lighter ...`, `/cignudge lighter ...`, `/cigflame x y z scale` | Fit the lighter and flame |

## License

See [LICENSE](LICENSE). Free to use on your own server; do not resell or re-upload as your own.

## Credits

Made by **Shararah Scripts**.

## Cigarette packs (Config.Cigarette.PackMode)
With `PackMode = true` a pack (marlboro, cedars, winston, davidoff) is no longer opened into 20 loose `cigs`.
The pack stays ONE item that remembers its cigarettes (metadata `cigs`, 20 = `amountReturned`). Use it: pack out of the pocket,
up to the mouth, one cigarette in the mouth, pack back into the pocket. Press E to light (lighter needed). The cigarette is taken
out of the pack when lit; the empty pack is removed. Timings: `Sequences.PackDraw` / `Sequences.LightMouth` in shared/config.lua.
qb-inventory: the pack items must be `unique = true` (already set in items/qb_core.lua). Set `PackMode = false` for the old behaviour.

## Fit tools for packs
- `/packfit [item] [phase]` - pack in the hand (hand frozen at the mouth). Arrows move, Q/E up/down, 1/2/3 + mouse wheel rotate, SHIFT = fine, ENTER prints `hold = {...}` for the pack in Config.Consumables.
- `/lightfit` - after using a pack (cigarette in the mouth, not lit): fit the cigarette position ONLY for the lighting moment. ENTER prints `MouthLight = {...}` for Config.Cigarette.

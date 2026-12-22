# NxT-Radio (Funk-System)

Modern tactical handheld radio/funk system built with **Vite + React + Lucide Icons**, fully integrated with **`pma-voice`**.

## Supported Frameworks (Auto-Detect)
- **NxT-Base**
- **ESX Legacy** (`es_extended`)
- **QBCore** (`qb-core`)
- **Qbox** (`qbx_core`)

## Supported Inventories (Auto-Detect)
- **NxT-Inventory**
- **ox_inventory**
- **qb-inventory**
- **qs-inventory**
- **origen_inventory**
- **tgiann-inventory**
- **codem-inventory**

## Features
- Tactical OLED handheld UI (Vite + React)
- Antenna, glowing status LED, rotary knob, speaker grille & hardware buttons
- Decimal frequencies (`1.0` – `999.9` MHz)
- Dedicated **`#` Numpad** tab (no spinner arrows on main display)
- **Channels & Favorites** (persisted via `localStorage`)
- **Live Members** list & **draggable Member HUD**
- **Custom Callsign / Name** synced across the channel
- **Settings**: UI Scale (`80%–120%`), Volume, Member HUD toggle, Sound FX toggle, 5 Accent Colors
- **Persistent Radio Jammers** saved in `data/jammer.json` until removed (`[E]`)
- Job & grade restricted channels in `config.lua`

## Installation
1. Ensure **`pma-voice`** is installed and started before `NxT-Radio`.
2. Add the items (`radio` and `radio_jammer`) from the `installation/` folder:
   - `installation/ox_inventory.lua` for **ox_inventory**
   - `installation/qb_inventory.lua` for **qb-inventory** / **Qbox**
   - `installation/qs_inventory.lua` for **qs-inventory**
3. Copy `NxT-Radio` into your `resources` folder.
4. Add to `server.cfg`:
   ```cfg
   ensure pma-voice
   ensure NxT-Radio
   ```
5. (Optional) Configure `Config.Framework`, `Config.Inventory`, `Config.RestrictedChannels`, `Config.Presets`, and `Config.Jammer` in `config.lua`.

## Commands & Keybinds
- `/radio` (default key **`F10`**) — Open / close the radio
- `/jammer` — Place a persistent radio jammer (`data/jammer.json`)
- **`E`** near a placed jammer — Remove the jammer

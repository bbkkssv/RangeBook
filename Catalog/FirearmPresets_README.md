# Range Book Firearm Presets

Starter catalog for auto filling the Add Firearm form. It ships inside the app for offline use. There's no backend, no network call, and no package needed.

## Files

| File | What it is |
| --- | --- |
| `RangeBook/Resources/FirearmPresets.json` | The catalog: 48 presets (26 rifles, 22 pistols) from 24 manufacturers. Bundled with the app automatically, because the RangeBook folder is synced into the app target. |
| `Catalog/FirearmPresets.schema.json` | JSON Schema (draft 2020-12) the catalog is checked against. Not bundled. |
| `Catalog/FirearmPresets_README.md` | This file. Not bundled. |

## Accuracy

**None of these specs are verified.** The owner said accuracy isn't required for the class version, so the specs come from general knowledge of published manufacturer data and were not checked against manufacturer pages, manuals, or catalogs. Every entry has `"verified": false`. When an entry is checked against an official source later, change it to `true`.

Where I wasn't reasonably sure of a value, it's `null` instead of a guess.

## Fields

Each preset fills these Firearm form fields:

| Preset field | Form field | Notes |
| --- | --- | --- |
| `manufacturer` | Manufacturer | |
| `modelName` | Model | |
| `kind` | Kind | Only `Rifle` or `Pistol`, the two values the app accepts |
| `caliber` | Caliber | Same style as the sample data, for example `5.56 NATO`, `9mm Luger` |
| `barrelLengthInches` | Barrel Length | Number or `null` |
| `twistRate` | Twist Rate | Text like `1:7`, or `null` |

These fields are for the picker and the catalog only:

| Field | Use |
| --- | --- |
| `presetID` | Stable ID for the template, lowercase with underscores. It is **not** a UUID and must never become a saved firearm's `id`. A saved firearm always gets a new UUID. |
| `displayName` | Label shown in the preset picker. It is not the firearm's name. The user still types their own name. |
| `configuration` | Short note telling similar models apart, for example "Mid length gas" |
| `verified` | Whether the specs were checked against an official source |

## Never filled by a preset

- Firearm name (the user's nickname) and notes
- Sight height and zero distance
- Round count
- Parts, ammo, sessions, and purchase info
- The record's UUID and creation date

## Rules followed

- Each entry is one specific factory configuration. Models with lots of versions use one named version, like "PA-15 16\" Nitride Carbine" instead of a generic PA-15.
- No duplicate entries for color or cosmetic differences.
- Short factual values only, no marketing copy, no photos.

## Barrel length range

The app accepts barrel lengths from 2 through 36 inches. **No preset is outside that range.** The shortest is the SIG MCX Rattler at 5.5 inches and the longest is the CZ 457 American at 24.8 inches.

## Unknown values

Twist rate is `null` for these 7 presets:

- `ruger_harrier_5_56`
- `keltec_sub2000_gen3`
- `henry_big_boy_357`
- `springfield_hellcat_9`
- `canik_sfx_rival`
- `cz_p10c`
- `cz_shadow2`

The form should leave Twist Rate empty for these.

## Known variations (unresolved)

These weren't checked against sources, so they're listed for whoever verifies the catalog later:

- **Metric twist rates:** Glock and HK list twist in millimeters (250 mm). The catalog converts that to `1:9.84` inches.
- **Colt LE6920 barrel:** listed as both 16 and 16.1 inches in different places. The catalog uses 16.1.
- **FN SCAR 17S caliber:** marked 7.62x51 NATO. The catalog uses `.308 Win` to match the app's other .308 entries.
- **SIG M18:** the commercial version is listed, not the military issue pistol.
- **Ruger AR-556 and Ruger Harrier:** each has several versions (free float, MPR, different stocks). Only the standard 16 inch model is included.

## Left out on purpose

- **Shotguns:** the app's Kind field only allows Rifle or Pistol.
- **Short barreled rifles:** their barrels would still fit the range, but the stock configuration varies too much to make a clean preset.
- **Kind for AR pistols and revolvers:** the SIG MCX Rattler and Geissele Super Duty 8" are legally pistols, so they're listed as `Pistol`. Revolvers are also `Pistol`, since the app has no revolver option.

## Validation results

Checked on December 15, 2026:

- The catalog passes `FirearmPresets.schema.json`.
- No duplicate `presetID` values.
- No duplicate configurations (same manufacturer, model, caliber, and barrel length).
- No barrel lengths outside 2 to 36 inches.

## Adding to the app

`FirearmPresets.json` sits inside the synced RangeBook folder, so Xcode bundles it with no extra setup. The app loads it with `Bundle.main.url(forResource: "FirearmPresets", withExtension: "json")`. The Swift loader and picker are a separate task.

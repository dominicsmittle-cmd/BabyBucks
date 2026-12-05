# Baby Bucks asset licensing

Policy: accept only assets free of charge and royalty-free for commercial games, preferably CC0 1.0. Verify the exact pack/version at its original source before importing. Retain license text and source/version records. Reject noncommercial, editorial-only, unclear, or royalty-bearing assets. Review any attribution and third-party rights separately.

## Current Android build sources
- Kenney City Kit (Suburban) 2.0: https://kenney.nl/assets/city-kit-suburban — CC0 1.0. Embedded license verified in `godot/kenney_city-kit-suburban_20.zip`.
- Kenney Car Kit and Nature Kit, via https://github.com/Hidencod/tge-assets at e5bd31ec8b339b25d66dd5816a21dd517bd1ae87 — repository declares CC0. Models include sedans, SUVs, service vehicles, trees, shrubs, and the starter tent. https://kenney.nl/assets/car-kit and https://kenney.nl/assets/nature-kit.
- Low Poly City Kit by kkyqr: https://github.com/kayquer/kit-cidade-lowpoly and https://kkyqr.itch.io/low-poly-city-kit — CC0 1.0, 129 GLB models. Build copies the upstream `LICENSE` and pins reviewed revision `d9de7e25d476d8b8572971840b129c28a68e9cf7`.

- Kenney Car Kit 3.1, Furniture Kit 2.0, and Survival Kit 2.0 — embedded CC0 1.0 licenses checked in the three repository archives.
- Gobkit Free Animal packs (including volumes 5, 6, and 8), Free Character Pack vol. 1, and Free Low-Poly Nature Kit — embedded CC0 1.0 licenses checked in the repository archives. Publisher terms: https://gobkit.com/freebies.
- Quaternius Universal Animation Library 2 (Standard) — embedded CC0 1.0 license checked in the repository archive.

## Original Baby Bucks work

`godot/DistrictArt.gd` builds the storefronts, neighborhood house variants, starter-lot details, and tile textures procedurally. `godot/TownCharacters.gd` builds resident, uniform, and clothing meshes. `godot/PlayerCharacter.gd` builds the courier and its painted faces and materials. `godot/WestDistricts.gd` and `godot/QuarryGround.gdshader` generate the western landmarks and quarry terrain. `godot/TownLandscape.gd` and `godot/TownWater.gdshader` generate the revised ground, trails, and water. The map, district exteriors, and escape-pod refit introduce no external models, textures, logos, or fonts. `godot/ResidentDialogue.gd` contains original character dialogue.

The terms above document the game content sources and the licenses included with the repository's packs.

## Gobkit character cast

The active roster in `godot/gobkit_roster.json` uses rigged humanoids from 16 numbered
[Gobkit Character Packs](https://gobkit.com/freebies). The archive digests and publisher
URLs are pinned in `scripts/gobkit_sources.json`. The build checks the CC0 1.0 license in
each archive and retains a copy beside the imported models. The six player models are adapted with
held props removed and recolorable wardrobe regions. The original character packs are CC0.

## Soundtrack and environmental audio

All 29 music excerpts and five environmental recordings by Eric Matyas are free for commercial game use under the [Soundimage International Public License](https://soundimage.org/sample-page/). In-game credits follow the [author's attribution instructions](https://soundimage.org/attribution-info/). Swamp Environment Audio by LokiF is [CC0 1.0](https://opengameart.org/content/swamp-environment-audio).

The [audio catalog](godot/audio/catalog.json) records the exact author-provided download, source page, and bundled file checksum for each asset. The credits screen is in **Options → Audio credits**. Audio files were level-adjusted and encoded as 24 kHz mono Ogg Vorbis, with music excerpts up to 72 seconds and ambience up to 28 seconds.

# Credits

- **Kart** (`mods/track_core/track_core_kart.*`): made for this project in
  Blender, exported as .glb and split into .gltf + .bin; scaled by 1.8/1.357
  with the robot, which sits in it.
- **Robot** and its first-person arms (`mods/track_core/robot*.*`, links to
  `mods/robot`): made for this
  project in Blender, exported as .glb and split into .gltf + .bin.
- Blocks, textures and code of this world: this project (the paddock's
  packed earth, `textures/track_core_paddock.png`, generated with PIL).
- Scoria, lava, glowrock, obsidian and the Inferno's road
  (`textures/track_core_{scoria,lava,glowrock,obsidian,inferno_road}.png`):
  copies of games/inferno's, this project's.
- Item box, banana and shells (`mods/track_core/{item_box,banana,shell_green,shell_red}.*`):
  made for this project in Blender by `tools/make_track_items.py`. Their HUD
  icons, the ink blot and the icons of the item box tool and the track editor
  (`textures/track_core_item_*.png`, `textures/track_core_ink_blot.png`,
  `textures/track_core_box_tool.png`, `textures/track_core_editor.png`): this project, drawn with PIL by
  `tools/make_track_icons.py`.
- Kart engine (`mods/track_core/engine_idle.ogg`, `engine_drive.ogg`, copies
  in games/inferno's `mods/inferno_track`): cut into loops by
  `tools/make_kart_engine.py` from sound effects generated with ElevenLabs
  (eleven_text_to_sound_v3, 2026-12-06), on a free plan: attribution to
  ElevenLabs (elevenlabs.io), not for commercial use. To be generated again
  on a paid plan before any commercial release.

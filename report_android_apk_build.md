# Android APK Build Report

Project: `C:\Users\abdullah\Documents\New folder` · Godot 4.7.2 (`ed1daf0bf`) · Windows host, Ubuntu CI
Final GitHub Actions status: **success** · APK: **55.48 MB** · stderr clean.

---

## 1. Root causes of "floating cubes + letter D" on Android

The letter **D** is the HUD style-rank label, which proves the game code was running: the
problem was purely rendering/packaging of the 3D content. Four concrete defects were found
and fixed:

1. **`instance uniform` is not supported by the `gl_compatibility` renderer.**
   `shaders/aaa_gothic_building.gdshader` declared `instance uniform vec3 building_tint`.
   On the phone (GLES3) the shader failed to compile, so every building fell back to the
   engine default material - flat untextured blocks, i.e. the "floating cubes".
   **Fix:** converted it to a plain `uniform` and moved the tint into the four cached style
   materials. Verified locally in a real `gl_compatibility` run.
2. **Unbound ground samplers rendered white.** ShaderMaterial texture parameters do not
   survive `PackedScene.pack()`, so the saved ground material had no textures and Godot's
   default (white) texture was used. **Fix:** textures are bound at runtime
   (`aaa_ground_materials.gd`) and every sampler now has `hint_default_black`.
3. **Shader hint conflict.** `hint_normal` combined with `hint_default_black` on the same
   sampler is rejected by the shader compiler. **Fix:** removed the conflicting hint.
4. **Raw source assets packed instead of imported ones.** When the `.import` sidecars are
   missing at export time, the exporter packs the raw `.glb`/`.png` sources. An exported
   Godot game cannot load raw sources, so the models disappear at runtime. This was proven
   by an intermediate CI build whose APK was **274 MB** and contained **0** imported assets.
   **Fix:** keep the committed `.import` files so the exporter imports and packs
   `.scn`/`.ctex` resources.

Additional fixes: missing `.png` extension in several material paths (null textures), and the
invalid hand-written editor-settings resource in CI.

---

## 2. Repository replacement

| Action | Result |
| --- | --- |
| DELETE `/repos/abdullah2001jalal/dmc-gothic-openworld` | **204 No Content (deleted)** |
| CREATE `dmc-gothic-openworld-apk` | **201 Created** — https://github.com/abdullah2001jalal/dmc-gothic-openworld-apk |
| Push | `main`, full history + assets, via ephemeral `http.extraHeader` auth |

The saved remote is strictly token-free:
`https://github.com/abdullah2001jalal/dmc-gothic-openworld-apk.git`.

---

## 3. GitHub Actions

Workflow `.github/workflows/build-android-apk.yml` (push to `main` + manual dispatch):
JDK 17 → Android SDK check → cached Godot 4.7.2 Linux + export templates → debug keystore →
import → `--export-debug "Android"` → **APK content gate** → artifact upload → GitHub Release.

Run result: **success** (all steps green, including `Verify APK Contents` and `Publish APK Release`).

APK content gate inside CI (all assertions passed):
- APK size realistic (> 10 MB)
- `open_world_main` present
- `dante_hunter` present
- `aaa_grand_cathedral` present
- `plaza_ornate_tiles` present
- imported assets inside APK ≥ 10

---

## 4. Final APK

| Property | Value |
| --- | --- |
| File | `DMC_Gothic_OpenWorld.apk` |
| Size | **55.48 MB** (58,176,969 bytes) |
| Entries | 467 |
| Imported scenes (`.scn`) | **41** |
| Imported textures (`.ctex`) | **105** |
| Imported audio (`.sample`) | **10** |
| Architectures | **arm64-v8a + armeabi-v7a** |
| Package | `com.abdullah.dmcgothicopenworld` |
| Manifest present | yes |

### Direct download link (open on the phone)
**https://github.com/abdullah2001jalal/dmc-gothic-openworld-apk/releases/latest/download/DMC_Gothic_OpenWorld.apk**
Verified: HTTP **200**, content-length `58176969`.

---

## 5. Local pre-flight

`scripts/tools/audit_android_export.py`:
- main scene = `res://scenes/world/open_world_main.tscn` ✔
- `rendering_method` and `.mobile` = `gl_compatibility` ✔
- `import_etc2_astc=true` ✔
- touch/mouse emulation disabled ✔
- **0 case-mismatched or missing `res://` paths** across all scenes/scripts/shaders ✔
- all `assets/models`, `assets/textures`, `scenes`, `scripts`, `shaders` tracked by git ✔
- no file over 50 MB ✔

Local gl_compatibility render verification (`verify_ground_and_architecture_v3.gd`):
ground mean 0.281/0.170, buildings 0.250/0.219, zero shader errors, 7/8 clearance rays,
170 m sprint with 0 stalls.

---

## 6. Token security

`ghp_…` was used **only in memory** (`$env:GH_TOKEN` / ephemeral `http.extraHeader`).
Verified: no token in `.git/config`, no token in any file of the repository
(scan for `ghp_` returned 0 files), no token in workflows or scripts.
Since the token was shared in plain chat, it should be revoked and reissued on GitHub.

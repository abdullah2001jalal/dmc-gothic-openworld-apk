---
name: blender-aaa-architecture
description: Generate sculptural AAA Gothic architecture in Blender with beveled stone, real recessed arches, pitched roofs, world-scale UVs, and CC0 2K PBR textures via blender MCP / PolyHaven.
---

# Blender AAA Gothic Architecture

## Hard prohibitions
- NEVER use raw `BoxMesh`/unbeveled cube buildings or repetitive rectangular panel grids.
- NEVER create loud black-outline ashlar/checkerboard wall patterns; subtle low-contrast weathering only.
- NEVER use deprecated Blender APIs such as `use_auto_smooth`.

## Mandatory modeling rules
- Every stone edge, arch, plinth, cornice, and column must have a `BEVEL` modifier with 2–3 segments before export.
- Every building needs a non-flat silhouette: 45–60° pitched slate roofs, gables, mansard curves, dormers, chimneys, conical corner turrets, pinnacles, or flying buttresses.
- Main wall planes stay broad and continuous (aged limestone/stucco). Add horizontal stringcourses ONLY at authentic structural floor transitions; add corner quoins/pilasters ONLY on grand landmarks.
- Pointed Gothic lancet arches must be REAL geometry, 0.35–0.65 m deep, with tracery, beveled archivolts, sills, and leaded/stained glass set back inside the recess.
- Keep consistent world-scale UV density: 1 UV unit = 2.0 m. No stretching or pinching.
- Use clean Blender 4/5 Python: `bmesh`, modifiers, explicit smooth normals.

## PBR textures
- Prefer `blender` MCP PolyHaven asset search/import. Fallback: PolyHaven REST API `https://api.polyhaven.com/files/<asset_id>` to download 2K albedo/normal/roughness/AO maps.
- Required surfaces: aged limestone/stucco, carved trim, slate roof, ironwork, dark timber, Gothic glass.

## GLB export flags
`export_format='GLB'`, `export_yup=True`, `export_apply=True`, `export_cameras=False`, `export_lights=False`, `export_skins=True`, `export_materials='EXPORT'`.

---
name: poe-isometric-arpg
description: Isometric ARPG standards (Path of Exile 2 / Torchlight / Minecraft Dungeons style) for Sunhaven Chronicles on Roblox.
---

# PoE-2 / Torchlight Isometric ARPG Standards — Sunhaven Chronicles

Follow these standards for all camera, lighting, animation, VFX, loot beam, and environment work in `roblox-sunhaven`.

## 1. Isometric ARPG Camera & Controls
- **Camera:** `CameraType = Enum.CameraType.Scriptable`, `FieldOfView = 35` (telephoto diorama look).
- **Angle & Distance:** Fixed isometric angle (`Yaw = 45°`, `Pitch = -50°`), default distance `52` studs from `HumanoidRootPart`, mouse-wheel zoom clamped `38–68` studs.
- **Smoothing:** `Lerp` follow at `math.clamp(dt * 10, 0, 1)` + shake offset from `VFXController.getShakeOffset()` (no conflict with default Roblox camera).
- **PC Controls:** `WASD` movement, ground-plane cursor raycast (`Y = hrp.Position.Y`) with glowing `AimCursorRing`, soft enemy snap within `8` studs of cursor, smooth facing toward aim point when attacking/casting.
- **Mobile/Tablet Controls:** Default thumbstick movement + right-thumb radial skill cluster with automatic nearest-enemy lock-on (`48` studs).

## 2. Future Lighting & Post-Processing
- `Lighting.Technology = Enum.Technology.Future`, `GlobalShadows = true`, `Brightness = 2.2`, `EnvironmentDiffuseScale = 0.8`, `EnvironmentSpecularScale = 0.9`, `ClockTime = 16.5`.
- `SunhavenAtmosphere` (`Atmosphere`): `Density = 0.26`, warm/mystic dusk haze.
- `SunhavenBloom` (`BloomEffect`): `Intensity = 0.8`, `Size = 28`, `Threshold = 1.1`.
- `SunhavenColorCorrection` (`ColorCorrectionEffect`): `Contrast = 0.12`, `Saturation = 0.18`.
- `SunhavenDOF` (`DepthOfFieldEffect`): `FarIntensity = 0.22`, `FocusDistance = 52`, `InFocusRadius = 28`, `NearIntensity = 0.15` (tilt-shift miniature feel).

## 3. Procedural Combat Animations & Enemy Motion
- **Player R15/R6 `Motor6D` Animations:** Cache original `C0` and tween back cleanly for:
  - Alternating melee combos (wide horizontal cleave + overhead slam).
  - Staff/skill raise cast.
  - Bow draw & release.
  - Directional Dash forward lean + 3 fading ghost afterimages.
- **Monster & Boss Alive Motion:** Walk/hop bobbing, crouch/tilt backward during Telegraph `windup`, and forward lunge on impact.

## 4. Layered Top-Down Skill VFX & PoE Loot Beams
- **Basic Attacks:** Double crescent slash arcs + ground sparks + `PointLight` floor flash for melee; glowing projectiles with `Trail` + `PointLight` + impact burst for ranged.
- **Skills:** Spinning arcane ground rune rings, frosted/scorched temporary ground discs, falling meteor streaks / arrow volleys with `Trail`s.
- **Loot Beams:** Rarity-colored vertical neon cylinder (`0.7×22` studs) + rising sparkles + `PointLight` + floating item label for `1.2s`, then auto-magnet orb flying into player chest (`0.45s`) with chime.

## 5. Map Safety & Studio Protection
- **Every** map, prop, NPC, monster, weapon, pet, reticle, and VFX `BasePart` MUST set `Locked = true` so Studio's Move/Select tool cannot drag geometry during Play Solo.
- Always strip/destroy ALL `Script`, `LocalScript`, and `ModuleScript` descendants from any Creator Store model placed in `ReplicatedStorage.AssetTemplates`.
- Always fire `ZoneChanged` with the player's actual zone name (e.g. `"town", "Sunhaven Plaza"`) on spawn/respawn.

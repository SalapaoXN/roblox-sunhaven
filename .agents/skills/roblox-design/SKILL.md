---
name: roblox-design
description: Visual, UI/UX, and combat game-feel design rules for Sunhaven Chronicles on Roblox.
---

# Sunhaven Chronicles — Roblox Design & Game-Feel Rules

Follow these exact rules for every UI screen, HUD element, VFX, and combat interaction in `roblox-sunhaven`.

## 1. Theme & Palette
- **Deep Obsidian** (panels/backgrounds): `Color3.fromRGB(14, 18, 28)`, `BackgroundTransparency = 0.08`
- **Slate Night** (slots/cards/inputs): `Color3.fromRGB(24, 30, 46)`
- **Sun Gold** (borders): `Color3.fromRGB(212, 166, 74)` via `UIStroke` with `Thickness = 1.5` to `2`
- **Cream** (primary text): `Color3.fromRGB(245, 238, 220)`
- **Bright Gold** (highlights/titles/crits/active states): `Color3.fromRGB(242, 207, 116)`

## 2. Rarity Colors
- **Common**: `Color3.fromRGB(180, 186, 198)`
- **Uncommon**: `Color3.fromRGB(76, 209, 124)`
- **Rare**: `Color3.fromRGB(74, 163, 255)`
- **Epic**: `Color3.fromRGB(185, 103, 255)`
- **Legendary**: `Color3.fromRGB(255, 190, 64)`
- **Mythic**: `Color3.fromRGB(255, 75, 92)`

## 3. Responsive UI (PC & Mobile/Tablet)
- Always use `UIScale`, `UIAspectRatioConstraint`, and Scale-based `UDim2` (avoid hardcoded pixel-only layouts).
- **Top-Left Player HUD**: HP / MP / EXP bars, Gold, Aether Shards, and Combat Power (CP).
- **Top-Center Zone & Boss HUD**: Current zone name, Boss HP bar, and Yellow Stagger Bar when engaged with a boss.
- **Top-Right Menu & Tracker**: Menu toggles (`C` Character, `I` Inventory, `Q` Quests, `P` Pets/Party) + collapsible Quest Tracker.
- **Bottom Combat Controls**: 6-slot PC skill bar that auto-switches to a right-thumb radial touch cluster on mobile/tablet (`UserInputService.TouchEnabled`).

## 4. Combat Game Feel & VFX
- **Hit Flash**: Brief `Highlight` flash on struck enemies.
- **Damage Numbers**: 3D floating `BillboardGui` damage numbers; Crits render **1.4x larger** in Bright Gold.
- **Impact Juice**: Micro camera shake + `0.04s` hitstop on heavy hits and crits.
- **Telegraphs**: Mandatory ground Telegraph indicators (growing circles, lines, or cones) during every monster and boss `windup` phase before impact.
- **Weapon Forge Progression**:
  - `+5..+7`: Gold `Highlight` + weapon `Trail`.
  - `+8..+10`: Active `ParticleEmitter` + `PointLight` aura (in addition to highlight/trail).

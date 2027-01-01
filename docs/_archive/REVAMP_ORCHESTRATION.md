# Revamp Orchestration Plan

Status: **proposal, 2026-12-15.** How agents will carry out [REVAMP_PLAN.md](../REVAMP_PLAN.md). Nothing here has started except the two audits in Phase 0. The owner decides every gate.

## Rules from the owner (2026-12-15)

- **No abilities yet.** The owner writes the pip abilities, evolution abilities and any ability text. Agents build visuals and plumbing only, never ability behaviour.
- **Models:** every 3D model goes through the Meshy chain below. Characters and enemies are rigged and animated with bones in Blender; glows and extra visuals are added in Roblox Studio.
- **Reference image** (made by ChatGPT in the browser): one sheet showing a 360 turnaround, a hero view, and a blown-up detail view of the model.
- **UI:** icons instead of text wherever possible; every tutorial or instruction uses arrows over a blacked-out screen with a spotlight; phone and desktop look the same and stay readable; the top bar is fully used; a new menu is built by copying an existing menu's code so all menus match.
- **Roblox:** agents may use Studio MCP and Open Cloud on this project, including uploads to the group (id 33284082). **Publishing the game still needs the owner's go-ahead** (periodic publishes at stable checkpoints were allowed on 2026-12-06).
- **Subagent models:** Sonnet or Haiku only (never Opus or Fable) for dice work.
- **Originals only:** worlds, enemies and dice are original designs with homages. No licensed names, characters or songs.

## Phases and gates

| Phase | Work | Gate to leave |
|---|---|---|
| 0. Audit (running) | `WORKFLOW_REFERENCE.md` (how assets are made today) and `UI_AUDIT.md` (menus, top bar, mobile parity) | Owner skims both |
| 1. Decisions | Owner picks the anime inspirations for the first worlds, confirms the art direction (does the faceted flat-colour style stay), and the dice roster | Owner replies |
| 2. Pilot | One VFX-only Legendary die and one enemy go through the whole chain, to prove it and time it | Owner approves the look and the speed |
| 3. UI | Icon-first pass, blackout-and-arrow tutorial overlay, top bar, mobile parity; new menus cloned from existing ones | Playtest agent finds no unreadable or text-heavy screen |
| 4. Worlds and enemies | Maps and enemy roster for the chosen worlds | Owner approves each world |
| 5. Dice | Common to Secret dice in batches by rarity | Owner approves each batch |
| 6. Evolution, masteries, info panel, reset reward | Plumbing and UI only, no ability behaviour | Owner supplies the numbers and abilities |

## Per-model chain (updated 2026-12-15: Meshy replaces hand modelling)

1. **Reference agent:** drives ChatGPT in the browser to make the reference sheet (360 turnaround, hero view, blown-up detail view) and saves it under `Assets/` with the other references for that asset type.
2. **Study agent:** reads the sheet and writes the silhouette, palette, part list, pose (A-pose or T-pose for anything rigged) and the effect plan (what is added later in Studio). Models nothing.
3. **Generation agent:** calls the Blender MCP's `generate_3d` with provider `meshy` and the reference image path. **Each call costs Meshy credits**, so a repeated object is duplicated, never regenerated.
4. **Clean-up agent (Blender MCP):** decimates to **under 8,000 triangles**, fixes the mesh, UV unwraps, colours it, **bakes smooth shadows** (ambient occlusion baked into the colour texture), and checks scale and pivot. Sends the owner the images.
5. **Rig agent (Blender MCP):** builds a bone armature with automatic weights, adds the animations the asset needs (idle, walk, attack, hit, death for enemies), and exports FBX.
6. **Verifier agent (separate):** compares renders with the reference, checks triangles, weights and animation, and sends it back on failure (2 to 5 rounds).
7. **Upload agent:** imports and uploads through Open Cloud to the group (33284082) and records the id in the registry the repo already uses.
8. **Coder agent:** wires the model into `src`, following existing patterns. No ability code.
9. **VFX agent:** adds glows and any extra visuals in Roblox Studio with emitters, trails and beams, using the library studied in `VFX_LIBRARY_STUDY.md` (the owner's reference look).
10. **Playtest agent:** plays the result in Studio's Test Place and reports anything too wordy, unclear, broken or off-screen on phone and desktop sizes.

**Dice are the exception to test first:** a die is a hard-edged cube with exact pip layouts, and generated meshes tend to come out lumpy. The pilot decides whether dice bodies come from Meshy or from a clean Blender cube, with the effects added on top either way.

## Dice top icons (added 2026-12-15)

The owner keeps the dice top icons in `Assets/UI/icons/dice/` (43 PNGs, one per die id C01 to S02, 1024 or 1254 px square, transparent) and wants them regenerated for the anime theme **in the same style**. The style is written down in `Assets/UI/icons/dice/STYLE_GUIDE.md`: one centred emblem of the die's top-face motif, a bold cartoon game graphic with thick dark outline, a small saturated palette, a few hard-edged facets and restrained highlights, no die body, no background tile, no text, no bloom, glow or cast shadow, and **no creatures, animals or people**.

Chain per icon:
1. **ChatGPT agent** (browser): sends the die's design brief, the matching current icon and two other current icons as style references, on a flat solid chroma-key background (ChatGPT's browser image output is not reliably transparent). Retries until the emblem matches the guide.
2. **Clean-up agent:** removes the background to real transparency, trims to the common canvas, scales to the same apparent size and visual weight as the others (compare against the existing set), and saves the PNG under `Assets/UI/icons/dice/` using the new die's id. **Old icons are kept until the replacement is approved:** new files go in a `_v2` folder first.
3. **Reviewer agent:** checks the contact sheet of all icons next to the old set for consistency of outline weight, palette saturation and size.
4. **Upload agent:** uploads to the group and updates the id registry the HUD and menus read (`Sprites`).

Blocked on: the new dice roster (which dice exist and their ids), and ChatGPT being signed in.

## Limits that set the speed

- **One Blender, one ChatGPT session, one Meshy account, one Studio.** Reference generation, modelling and playtesting each run one at a time. Study and coding agents can run in parallel.
- **Real cost:** this is hundreds of agent runs for the full roster. The pilot in phase 2 gives a measured time per model before anyone commits to the rest.
- **ChatGPT:** the owner must be signed in in the browser; agents never enter passwords. Image generation may hit usage limits.
- **Blender traps** (from the owner's notes): restart Blender if the MCP drops; never export under a scene override for a scene the window does not show.
- **Studio:** captures and playtests go in the Test Place tab, because the owner needs the main place.

## Open decisions

1. ~~Which anime inspirations~~ Decided 2026-12-15: Solo Leveling, Demon Slayer and Dandadan for the first three worlds, Jujutsu Kaisen for an event world (see [WORLDS_AND_DICE_DRAFT.md](WORLDS_AND_DICE_DRAFT.md)).
2. Art direction: the owner chose generated meshes under 8k triangles with baked colour and smooth shadows, so the old faceted flat-colour style no longer applies. Confirm that the 2.5-stud die size and other sizes still stand.
3. The Legendary, Mythic and Secret roster and concepts (REVAMP_PLAN section 4).
4. How many models per phase before the owner reviews.

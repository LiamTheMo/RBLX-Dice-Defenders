# VFX reference status

Run 2026-12-15. Sheets 11/43, ultimates 7/21 (tap or big-cooldown ultimates only). Files: `Assets/Models/Dice/_v2/<ID>_<Name>/vfx_reference/<ID>_vfx_sheet.png` (2x3 storyboard) and `<ID>_ultimate.png`. Contact sheets: `_vfx_contact_<Rarity>.png` (only Mythic, Secret, Common so far).

**Blocker:** ChatGPT image quota exhausted ("try again at 9:23 PM" on the owner's account, shared with other agents) and the Gemini edu account hit its image limit at the start. Remaining prompts are saved ready to paste in `Assets/Models/Dice/_v2/_vfx_queue_remaining.json` (fields pre/post wrap each queue prompt; `n` is the target file name `vfx_<ID>_sheet|ultimate.png`; ultimates are self-contained, sheets are complete prompts). Attach `M01_Astral/reference_sheet.png` as the style reference (the named Scarab.png does not exist on disk). Download via an `a[download]` blob link, then move into each die's `vfx_reference` folder.

Prompt pattern per sheet: shared style header (chunky faceted low-poly, dark-grey plain background, no characters/text/UI), die palette from palette.json, six panels (base, core, Pip 3+, Pip 5+, Pip 7/ultimate, evolution or merge burst), "panel 5 must be the largest". All delivered images passed first try (retries 0); panel 5 is the largest and brightest in every one.

| Die | Sheet | Ultimate | Retries | Tool | Weak spots |
|---|---|---|---|---|---|
| C01 | yes | yes | 0 | ChatGPT (image gen) |  |
| C02 | yes | n/a | 0 | ChatGPT (image gen) |  |
| C03 | yes | yes | 0 | ChatGPT (image gen) |  |
| C04 | yes | n/a | 0 | ChatGPT (image gen) |  |
| C05 | yes | n/a | 0 | ChatGPT (image gen) |  |
| C06 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| C07 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| C08 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| C09 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| C10 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| C11 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| R01 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| R02 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| R03 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| R04 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| R05 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| R06 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| R07 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| E01 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| E02 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| E03 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| E11 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| E12 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| E13 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| E14 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| L01 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| L02 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| L03 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| L04 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| L05 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| L06 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| L07 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| L08 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| L09 | PENDING | n/a | 0 | ChatGPT (image gen) |  |
| L10 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| L11 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| M01 | yes | yes | 0 | ChatGPT (image gen) |  |
| M02 | yes | yes | 0 | ChatGPT (image gen) |  |
| M03 | yes | n/a | 0 | ChatGPT (image gen) |  |
| M04 | yes | yes | 0 | ChatGPT (image gen) |  |
| M05 | PENDING | PENDING | 0 | ChatGPT (image gen) |  |
| S01 | yes | yes | 0 | ChatGPT (image gen) |  |
| S02 | yes | yes | 0 | ChatGPT (image gen) | shadow soldiers are figures (silhouettes); palette reads red more than black-violet |

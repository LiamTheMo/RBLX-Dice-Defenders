# Prompt: reward fly-in sound effects (paste this to an AI agent)

You are writing short game sound effects as **code**: a Python script that synthesizes each sound with numpy and writes an
`.ogg` file. Do not download samples and do not use recorded audio. Follow the house pattern in `tools/make_popup_sfx.py`,
`tools/make_ui_sounds.py` and `tools/make_roll_sfx.py` (read them first): `numpy` + `soundfile`, 44.1 kHz, mono,
`sf.write(path, y.astype(np.float32), 44100, format='OGG', subtype='VORBIS')`, peak-normalised to about 0.7, a few ms of
fade-in and 20 ms of fade-out so nothing clicks, no clipping.

Put the script at `tools/make_reward_sfx.py`. It writes into `Assets/SFX/ui/` (the folder is gitignored; do not upload
anything to Roblox, the owner uploads the files). Run the script, then verify every file: duration, peak level, no
clicks at the start or end, and listen-by-numbers (print the dominant frequency and length of each file).

## Game context

Dice Defenders (Roblox, mobile + desktop). When the player gets rewards, icons burst out across the screen, hang for a
moment, then fly into the HUD (coins into the coin pill, gems into the gem pill, XP into the XP bar, a die or item into the
Bag button). The sounds play on three cues. The mood is bright, friendly, chunky cartoon UI: soft round tones, short tails,
nothing harsh, nothing that gets tiring when it plays dozens of times in a row.

## Files to make

All sounds are for UI use, so keep them dry (no reverb tail longer than 150 ms) and quiet enough to sit under music.

1. `RewardBurst.ogg` (about 0.35 s): the burst when the icons spray out. A quick upward "whoosh-pop": a soft filtered noise
   sweep rising over about 250 ms under a bright rounded pop (sine around 520 Hz rising to about 900 Hz), a tiny sparkle on
   top (2 or 3 sine blips between 2 and 3.5 kHz, very quiet). Plays once per reward.
2. `RewardCollectCoin1-3.ogg` (about 0.12 s each): one coin landing in the coin pill. A short metallic "tink": two
   inharmonic sines (around 1800 Hz and 2700 Hz) with a fast exponential decay (about 60 ms) plus a very short click-free
   noise tick. Make three pitch variants (a small rising step each, about +4 percent) because the game plays them in quick
   succession and steps through them to feel like a rising count.
3. `RewardCollectGem1-3.ogg` (about 0.16 s each): one gem landing in the gem pill. A glassy "ting": a sine near 1500 Hz
   with a soft 3rd partial and a slightly longer decay (about 90 ms), a little warmer than the coin. Three pitch variants,
   same idea as the coins.
4. `RewardCollectXp1-3.ogg` (about 0.14 s each): XP star landing in the XP bar. A soft magical "bloop-up": a sine gliding
   from about 600 Hz to 1000 Hz in 80 ms with a gentle vibrato-free tail. Three pitch variants.
5. `RewardPlop.ogg` (about 0.28 s): a die or item dropping into the Bag button. A satisfying cartoon "plop": a sine that
   falls from about 700 Hz to 220 Hz in 90 ms with a quick decay, a low soft thump underneath (about 90 Hz, 80 ms), and a
   tiny bright "ting" about 60 ms later (2.2 kHz, quiet) as the Bag bounces.
6. `RewardFloatDie.ogg` (about 0.5 s): the die rising and hovering before it plops. A soft ascending shimmer: three
   gentle sines (an arpeggio of about 660, 880, 1100 Hz, 120 ms apart) with slow attack, light tremolo, and a
   low-passed noise breath. Quiet.

## Rules

- Every file must start and end at silence (no DC offset, no click). Apply fades after all processing.
- Keep each file under 60 KB.
- Use a fixed random seed so the script is repeatable.
- Print a table at the end: file, duration (s), peak, dominant frequency.
- Do not touch any other file in the repo. Do not add dependencies beyond numpy and soundfile.

## After the files exist (the owner's step, not yours)

The owner uploads the `.ogg` files as group-owned audio, then the game maps them to the three cues the code already emits:
`Burst`, `Collect` (per icon, coin / gem / XP, stepping through the 1-3 variants) and `Plop`
(`RewardFx.Fly` `OnCue` in `src/client/Controllers/RewardFx.luau`).

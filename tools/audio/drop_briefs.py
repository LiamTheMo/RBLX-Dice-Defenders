"""Sound briefs of the four boss-drop cutscenes, with every time read from the scene's own timeline.

    python tools/audio/drop_briefs.py

Runs RaidDropData under `luau`, then writes <ID>_sound_brief.md, <ID>_cue_sheet.csv and <ID>_timeline.png for every scene into
Assets/Models/Dice/_overhaul_v3/drops_v2/audio/. A cue hangs on a timeline event ("HIT CrimsonKnight Entrance", "FX Ignite#3"),
so an unknown event stops the script and a scene that changes only needs a new run.
"""
import csv, re, shutil, subprocess, sys, tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "Assets/Models/Dice/_overhaul_v3/drops_v2/audio"
sys.path.insert(0, str(ROOT / "tests/luau"))

DUMP = """
local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Data = require(Controllers.Play.RaidDropData)
local BossClipLogic = require(Controllers.BossClipLogic)
local Worlds = require(game:GetService("ReplicatedStorage").Shared.Worlds)
test("dump", function()
	for id, show in Data.Shows do
		local function row(t, text) print(string.format("@@%s|%.3f|%s", id, t, text)) end
		for _, act in show.Acts do
			for i, c in show.Cast do
				if act[3] == 0 or act[3] == i then
					local model, kind = Worlds.Looks[c.Look].Model, act[2]
					local suffix = if kind == "Enter" then "Entrance" elseif kind == "Phase" then "Phase3" elseif kind == "Fall" then "Death" else Data.Ability(act, i)
					local clip = require(Controllers.BossClipData[if model == "CrimsonKnight" then "CrimsonKnightNew" else model]).Clips[model .. "_" .. suffix]
					local hit = if kind == "Enter" then 0.5 elseif kind == "Phase" then 0.74 elseif kind == "Fall" then 1.15 else BossClipLogic.EventTime(clip, "impact")
					row(act[1], "ACT " .. model .. " " .. suffix)
					row(act[1] + hit / show.Pace, "HIT " .. model .. " " .. suffix)
				end
			end
		end
		for n, shot in show.Shots do row(shot[1], "SHOT " .. n) end
		for _, fx in show.Fx do row(fx[1], "FX " .. fx[2]) end
		for _, p in show.Set do if p.From then row(p.From, "SET " .. p.Key) end end
		row(show.Gather, "GATHER") row(show.Burst - 0.14, "HUSH") row(show.Burst, "BURST") row(show.Total, "END")
	end
end)
"""


def timelines():
    import run
    with tempfile.TemporaryDirectory() as tmp:
        spec = Path(tmp) / "dump.spec.luau"
        spec.write_text(DUMP, encoding="utf-8")
        bundle = Path(tmp) / "dump.luau"
        bundle.write_text(run.build_bundle(spec), encoding="utf-8")
        out = subprocess.run([shutil.which("luau"), str(bundle)], capture_output=True, text=True, encoding="utf-8", errors="replace")
    shows = {}
    for line in out.stdout.splitlines():
        m = re.match(r"@@(\w+)\|([\d.]+)\|(.+)", line)
        if m:
            shows.setdefault(m[1], []).append((float(m[2]), m[3]))
    assert len(shows) == 4, out.stdout[-600:] + out.stderr[-600:]
    return {k: sorted(v) for k, v in shows.items()}


from drop_briefs_text import SCENES  # the words; kept apart from the machinery


class Clock:
    def __init__(self, events):
        self.events = events

    def at(self, ref):
        """'HIT x' = the first event of that name, 'FX Crash#3' = the third, 'BURST+0.15' = later; a number is itself."""
        if isinstance(ref, (int, float)):
            return float(ref)
        m = re.fullmatch(r"(.+?)(?:#(\d+))?([+-][\d.]+)?", ref)
        hits = [t for t, name in self.events if name == m[1]]
        n = int(m[2] or 1)
        assert len(hits) >= n, f"no event {ref!r}"
        return hits[n - 1] + float(m[3] or 0)


def chart(path, scene, clock, rows, total):
    from PIL import Image, ImageDraw, ImageFont
    font = lambda size: ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", size)
    W, L, R, top, h = 2100, 430, 40, 130, 34
    H = top + (len(rows) + len(scene["game"])) * h + 90
    img = Image.new("RGB", (W, H), "#15161c")
    d = ImageDraw.Draw(img)
    x = lambda t: L + (W - L - R) * t / total
    d.text((20, 16), f"{scene['name']}: {total:.2f} s", font=font(30), fill="white")
    for s in range(int(total) + 1):
        d.line([(x(s), top - 8), (x(s), H - 40)], fill="#2b2d38")
        d.text((x(s) - 5, top - 34), str(s), font=font(18), fill="#9aa0b4")
    for ref, label in scene["sections"]:
        t = clock.at(ref)
        d.line([(x(t), 62), (x(t), H - 40)], fill="#5b6178")
        d.text((x(t) + 5, 62), label, font=font(17), fill="#ffd56b")
    y = top
    for r in rows:
        colour = {"bed": "#3d6fb5", "hit": "#e0574f", "rise": "#d79b35", "tail": "#5a9e6f", "tick": "#a26fd0"}[r["kind"]]
        d.text((14, y + 5), f"{r['id']} {r['name']}", font=font(17), fill="#e8eaf2")
        d.rounded_rectangle([x(r["start"]), y + 6, max(x(r["end"]), x(r["start"]) + 5), y + h - 6], 5, fill=colour)
        d.line([(x(r["hit"]), y + 2), (x(r["hit"]), y + h - 2)], fill="white", width=3)
        y += h
    for ref, label in scene["game"]:
        t = clock.at(ref)
        d.text((14, y + 5), f"game: {label}", font=font(16), fill="#8b90a3")
        d.polygon([(x(t), y + 6), (x(t) + 12, y + h // 2), (x(t), y + h - 6)], fill="#8b90a3")
        y += h
    d.text((20, H - 34), "white line = the exact moment of the hit; grey = a sound the game already plays", font=font(17), fill="#9aa0b4")
    img.save(path)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for sid, events in timelines().items():
        scene, clock = SCENES[sid], Clock(events)
        total, burst = clock.at("END"), clock.at("BURST")
        rows = []
        for n, (name, kind, start, hit, end, peak, see, sound) in enumerate(scene["cues"], 1):
            h = clock.at(hit)
            s = h + start if isinstance(start, (int, float)) else clock.at(start)
            e = h + end if isinstance(end, (int, float)) else clock.at(end)
            assert 0 <= s <= h + 0.001 and h <= e <= total + 0.001, (sid, name, s, h, e)
            assert e <= clock.at("HUSH") + 0.001 or s >= burst, f"{sid} {name} sounds over the black"
            rows.append(dict(id=f"{sid}-{n:02d}", name=name, kind=kind, start=s, hit=h, end=e, peak=peak, see=see, sound=sound))
        ms = lambda t: f"{t * 1000:.0f}"
        lines = [
            f"# {scene['name']}: sound brief",
            "",
            f"Watch `{sid}_cutscene.mp4` first. All times are milliseconds from the first frame of the video's scene clock (0 = the screen starts to turn black).",
            "",
            f"- **Length:** {ms(total)} ms ({total * 60:.0f} frames at 60 fps). Both files are exactly this long.",
            f"- **Deliver two files:** `{scene['score']}` (music only) and `{scene['score'].replace('DropScore', 'DropScene')}` (every effect of the cue sheet, mixed in place). 44.1 kHz WAV, stereo, peak at or below -3 dBTP, start at 0 ms without a gap, last 300 ms fade to silence.",
            f"- **The breath:** from {ms(clock.at('HUSH'))} to {ms(burst)} ms the screen is black with one point of light. BOTH files are digital silence there, no tail rings over it. The biggest hit of the scene follows on {ms(burst)} ms.",
            "- **Skip:** a tap jumps to the burst, so the sound after it has to work on its own.",
            "- No words, no voices, no choir with vowels, no recognisable anime sample. Keep deep sub under 80 Hz short: most players are on phones.",
            "",
            "## The scene",
            "",
            scene["story"],
            "",
            "| ms | What you see |",
            "| ---: | --- |",
        ]
        lines += [f"| {ms(clock.at(r))} | {t} |" for r, t in scene["see"]]
        lines += ["", f"## Music: `{scene['score']}`", "", scene["music"], "", "| From ms | To ms | Part |", "| ---: | ---: | --- |"]
        parts = scene["parts"]
        for i, (r, t) in enumerate(parts):
            lines.append(f"| {ms(clock.at(r))} | {ms(clock.at(parts[i + 1][0]) if i + 1 < len(parts) else total)} | {t} |")
        lines += ["", f"## Effects: `{scene['score'].replace('DropScore', 'DropScene')}`", "",
                  "Hit = the frame it has to land on (within one frame, 17 ms). Peak = level of that sound inside the file.", "",
                  "| Cue | Name | Start | Hit | End | Peak dB | You see | Sound, layer by layer |", "| --- | --- | ---: | ---: | ---: | ---: | --- | --- |"]
        lines += [f"| {r['id']} | {r['name']} | {ms(r['start'])} | {ms(r['hit'])} | {ms(r['end'])} | {r['peak']} | {r['see']} | {r['sound']} |" for r in rows]
        lines += ["", "## Already in the game, do not make again", "",
                  "These play on top at the same time. Leave them room: no other sound on the same frame in the same range, only the layer the cue sheet asks for.", "",
                  "| ms | Sound |", "| ---: | --- |"]
        lines += [f"| {ms(clock.at(r))} | {t} |" for r, t in scene["game"]]
        lines += ["", "## Mix", "",
                  f"Music sits around -18 dBFS and ducks 4 dB for 250 ms on every cue at -6 dB or louder. The burst on {ms(burst)} ms is the loudest moment of both files (-3 dBTP); nothing before it peaks above -5. After {ms(burst + 1.5)} ms only tails and beds, falling to -30 dBFS at the end. Check the mix on a phone speaker: every hit must read without its sub.", ""]
        (OUT / f"{sid}_sound_brief.md").write_text("\n".join(lines), encoding="utf-8", newline="\n")
        with open(OUT / f"{sid}_cue_sheet.csv", "w", encoding="utf-8", newline="") as f:
            w = csv.writer(f)
            w.writerow(["cue", "name", "kind", "start_ms", "hit_ms", "end_ms", "peak_db", "visual", "sound"])
            for r in rows:
                w.writerow([r["id"], r["name"], r["kind"], ms(r["start"]), ms(r["hit"]), ms(r["end"]), r["peak"], r["see"], r["sound"]])
        chart(OUT / f"{sid}_timeline.png", scene, clock, rows, total)
        print(sid, f"{total:.2f} s", len(rows), "cues")


if __name__ == "__main__":
    main()

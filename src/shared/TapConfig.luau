-- Tap to hit (Match.Tap, TapController): players tap a boss, or the things he leaves behind, with bare hands. Seconds are match time. *tune*
return table.freeze({
	On = false, -- 2026-12-31: nobody hits anything any more, matches asked for too much. What a boss leaves behind ends by itself
	Cooldown = 0.15, -- seconds between two hits of one player: every click of a fast hand counts, and holding hits this fast
	Slack = 0.14, -- seconds a hit may come early: the match clock moves in steps of 0.1 and the network jitters (the rate stays the same)
	BossPct = 0.0002, -- of a boss's full health per tap (0.02%)
	RaidPct = 0.00004, -- the same for the raid boss: his fight is far longer
	BreakTaps = 30, -- taps that break a boss the first time, times the players of a shared run
	BreakGrow = 1.5, -- every later break of the same boss needs this many times more
	StunSeconds = 2.5, -- how long a broken boss is stunned
	StunMul = 1.5, -- damage he takes meanwhile (the raid boss: Config/Raids OpenMul)
})

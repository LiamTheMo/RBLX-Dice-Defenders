local Controllers = game:GetService("StarterPlayer").StarterPlayerScripts.Client.Controllers
local Music = require(Controllers.Effects.StoryMusic)
local Duck = require(Controllers.Roll.Cutscene.RollMusicDuck)

test("music follows the logical map even when the layout is shared", function()
	local seen = { [Music.Battle.id] = true, [Music.Lobby.id] = true }
	for world, name in { "RiftDungeon", "InfiniteRooms", "SpiralTown", "CursedSchool" } do
		local track = Music.Select({ Phase = "Playing", World = world }, false)
		expectEq(track.name, name)
		expect(track.id > 0 and track.gain > 0 and track.gain <= 1, name)
		expect(not seen[track.id], name .. " has its own score")
		seen[track.id] = true
	end
	expectEq(Music.Select({ Phase = "Playing", World = 99 }, false), Music.Battle)
	expectEq(Music.Select({ Phase = "Playing" }, false), Music.Battle)
end)

test("only an active raid replaces the current world score", function()
	local state = { Phase = "Playing", World = 1, Raid = { Index = 1 } }
	expectEq(Music.Select(state, false), Music.ByWorld[1])
	for _, kind in { "Story", "Infinite", "Challenge", "Ranger" } do
		state.RunKind = kind
		expectEq(Music.Select(state, false), Music.ByWorld[1])
	end
	state.RunKind = "Raid"
	expectEq(Music.Select(state, false), Music.Raid)
	state.Map = 6
	expectEq(Music.Select(state, false), Music.Culling)
	expect(Music.Culling.id > 0 and Music.Culling.id ~= Music.Raid.id)
	state.Map = 7
	expectEq(Music.Select(state, false).name, "UrukTheme")
	state.Map = 8
	expectEq(Music.Select(state, false).name, "FloodTheme")
	state.Map = 5
	expectEq(Music.Select(state, false), Music.Raid)
	expect(Music.Raid.id > 0 and Music.Raid.gain > 0 and Music.Raid.id ~= Music.ByWorld[1].id)
	expectEq(Music.Select(state, true), nil)
	state.Phase = "Ended"
	expectEq(Music.Select(state, false), Music.Lobby)
	state.Phase = "Lobby"
	expectEq(Music.Select(state, false), Music.Lobby)
end)

test("a full drop score fades out the lobby and restores the latest selection", function()
	local lobby = { Parent = {}, IsPlaying = false }
	local battle = { Parent = {}, IsPlaying = false }
	Duck.SetActive(lobby, 0.24)
	Duck.Duck(true)
	expectEq(lobby.Volume, 0)
	Duck.SetActive(battle, 0.18)
	expectEq(battle.Volume, 0)
	Duck.Restore()
	expectEq(battle.Volume, 0.18)
	Duck.Duck()
	expectEq(battle.Volume, 0.045)
	Duck.Restore()
	Duck.SetActive(nil, 0)
end)

test("the Secret rest mutes the current music bed and restores ducked gain", function()
	local lobby = { Parent = {}, IsPlaying = false }
	local replacement = { Parent = {}, IsPlaying = false }
	Duck.SetActive(lobby, 0.24)
	Duck.Duck()
	Duck.Silence(true)
	expectEq(lobby.Volume, 0)
	Duck.SetActive(replacement, 0.2)
	expectEq(replacement.Volume, 0)
	Duck.Silence(false)
	expectEq(replacement.Volume, 0.05)
	Duck.Silence(true)
	Duck.Restore()
	expectEq(replacement.Volume, 0.2)
	Duck.SetActive(nil, 0)
end)

test("results silence the loop until dismissal, including a duel result shown in the lobby", function()
	for _, phase in { "Lobby", "Ended" } do
		expectEq(Music.Select({ Phase = phase }, true), nil)
		expectEq(Music.Select({ Phase = phase }, false), Music.Lobby)
	end
	expectEq(Music.Select({ Phase = "Waiting" }, false), nil)
end)

test("ducking follows a replacement track and restores only the latest mix", function()
	local lobby = { Parent = {}, IsPlaying = false }
	local story = { Parent = {}, IsPlaying = false }
	Duck.SetActive(lobby, 0.24)
	Duck.Duck()
	Duck.Duck()
	expectEq(lobby.Volume, 0.06)
	Duck.SetActive(story, 0.2)
	expectEq(story.Volume, 0.05)
	Duck.SetActive(story, 0.1)
	expectEq(story.Volume, 0.025)
	Duck.Restore()
	Duck.Restore()
	expectEq(story.Volume, 0.1)
	expectEq(lobby.Volume, 0.06)
	Duck.Duck()
	Duck.SetActive(nil, 0)
	Duck.Restore()
	expectEq(story.Volume, 0.025)
	Duck.SetActive(story, 0.15)
	expectEq(story.Volume, 0.15)
	Duck.SetActive(nil, 0)
end)

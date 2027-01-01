-- Holds a background preload until this sound has downloaded, at most LIMIT seconds: file after file, a hundred minutes of audio never
-- crowd out the picture and mesh downloads of a slow phone.
local LIMIT = 10

return function(player: AudioPlayer?)
	local started = os.clock()
	while player and player.Parent and not player.IsReady and os.clock() - started < LIMIT do
		task.wait()
	end
end

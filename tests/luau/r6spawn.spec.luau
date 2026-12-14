-- R6 spawn placement (pure R6Spawn.rootLift).
local R6Spawn = require(game:GetService("ServerScriptService").Server.Services.R6Spawn)

test("R6 root stands 3 studs above the top face of the spawn part", function()
	expect(R6Spawn.rootLift(1) == 3.5, "1 stud thick spawn: 0.5 + 3")
	expect(R6Spawn.rootLift(0) == 3, "flat marker part: 3")
end)

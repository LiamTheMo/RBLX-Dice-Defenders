-- Re-export: the move data and its tags live in Shared/Movesets (one file per rarity) because the client draws the pip texts that
-- are generated from them. Server code keeps requiring this path.
return require(game:GetService("ReplicatedStorage").Shared.Movesets)

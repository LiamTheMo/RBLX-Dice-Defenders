-- How each unlock (Shared/UnlockDefs) looks: the level-up show's next card and the cell at the end of the XP bar share it.
--   Banner = a Play menu picture (it fills the card) or Icon = art on the card's Colour.
local Parts = require(script.Parent.Bag.Parts)
local ShinySprites = require(script.Parent.Dice.ShinySprites)
local PlaySprites = require(script.Parent.Play.PlaySprites)
local SharedSprites = require(script.Parent.SharedSprites)
local Sprites = require(script.Parent.Sprites)

local C = Color3.fromRGB

local UnlockLooks = {}

UnlockLooks.List = {
	UCoop = { Icon = SharedSprites.Moment.Duo, Colour = C(70, 150, 255) },
	UTraits = { Icon = Sprites.TraitCrystal, Colour = C(255, 110, 90) },
	UEvolve = { Icon = Sprites.Quest.Evolve, Colour = C(255, 170, 50) },
	URaids = { Banner = PlaySprites.BannerShibuya, Colour = C(255, 80, 70) },
	UGuide2 = { Icon = Sprites.HudIcon.Guide, Colour = C(80, 200, 120) },
	URanger = { Icon = Sprites.Quest.Ranger, Colour = C(255, 150, 60) },
	UChallenges = { Icon = Sprites.Quest.Challenge, Colour = C(90, 220, 110) },
	UInfinite = { Icon = Sprites.Quest.Infinite, Colour = C(170, 90, 255) },
	UTrading = { Icon = ShinySprites.Star, Colour = C(90, 190, 255) },
}

-- The middle of a banner in the shape `aspect` (width / height).
function UnlockLooks.Banner(image: ImageLabel, banner: any, aspect: number)
	local size = banner.Size
	local crop = math.min(size.X, size.Y * aspect)
	image.Image = banner.Image
	image.ImageRectSize = Vector2.new(crop, crop / aspect)
	image.ImageRectOffset = Vector2.new((size.X - crop) / 2, (size.Y - crop / aspect) / 2)
	image.ScaleType = Enum.ScaleType.Stretch
end

-- The unlock's picture in a square label (its colour behind an icon).
function UnlockLooks.Square(image: ImageLabel, id: string)
	local look = UnlockLooks.List[id]
	image.BackgroundColor3 = look.Colour:Lerp(C(20, 16, 34), 0.45)
	image.BackgroundTransparency = 0
	if look.Banner then
		UnlockLooks.Banner(image, look.Banner, 1)
	else
		Parts.image(image, look.Icon)
		image.ScaleType = Enum.ScaleType.Fit
	end
end

return UnlockLooks

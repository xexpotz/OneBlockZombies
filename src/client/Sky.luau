-- Blue day, orange sunset, a black night sky over blocks you can still read, and something huge standing in the fog.
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Look = require(Shared:WaitForChild("Look"))
local Sky = {}

local rgb = Color3.fromRGB
local HAZE = 2 -- how much the fog reaches the sky and the void below; the sixth number in KEYS is how thick it is
-- hour, fog colour, fog far colour, ambient, outdoor, density, brightness
local KEYS = {
	{ 0, rgb(10, 13, 30), rgb(6, 8, 22), rgb(24, 26, 43), rgb(44, 48, 75), 0.5, 0.55 },
	{ 5.2, rgb(16, 18, 40), rgb(10, 12, 32), rgb(84, 86, 104), rgb(106, 108, 130), 0.5, 0.9 },
	{ 6.4, rgb(226, 150, 120), rgb(120, 90, 120), rgb(72, 62, 70), rgb(130, 110, 120), 0.48, 1.8 },
	{ 8, rgb(255, 240, 222), rgb(255, 240, 222), rgb(70, 74, 84), rgb(128, 138, 152), 0.5, 2.6 },
	{ 15.5, rgb(255, 240, 222), rgb(255, 240, 222), rgb(70, 74, 84), rgb(128, 138, 152), 0.5, 2.6 },
	{ 17.4, rgb(255, 135, 76), rgb(150, 96, 110), rgb(80, 64, 66), rgb(140, 112, 112), 0.45, 2.1 },
	{ 18.3, rgb(120, 80, 86), rgb(46, 34, 62), rgb(80, 74, 92), rgb(104, 94, 118), 0.48, 1.2 },
	{ 19.5, rgb(10, 13, 30), rgb(6, 8, 22), rgb(24, 26, 43), rgb(44, 48, 75), 0.5, 0.55 },
	{ 24, rgb(10, 13, 30), rgb(6, 8, 22), rgb(24, 26, 43), rgb(44, 48, 75), 0.5, 0.55 },
}

local atmosphere = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmosphere.Parent = Lighting
local hurt = Instance.new("ColorCorrectionEffect")
hurt.Parent = Lighting
Sky.effect = hurt
Sky.red = 0 -- 0 to 1: how much a named monster stains the sky

local giant = Instance.new("Model")
local giantParts = {}
local Grades=require(Shared:WaitForChild("SpecialGrades"))
local phantom={kind="VoidReaper",base=CFrame.identity,half=0,spec={family="Frost"},t=0}
Grades.build(phantom,giant,{0,0,0,0,0,0},230)
local parts,frames={},{}
Grades.draw(phantom,CFrame.identity,parts,frames)
for i,part in parts do
 if part.Material~=Enum.Material.Neon then part.Color=part.Color:Lerp(rgb(5,5,10),.91) end
 part.CastShadow=false
 giantParts[part]=frames[i]
end
function Sky.step()
	local w = workspace
	local ends, length = w:GetAttribute("Ends"), w:GetAttribute("Length")
	if not ends then
		return
	end
	local night = w:GetAttribute("Phase") == "Night"
	local p = math.clamp(1 - (ends - w:GetServerTimeNow()) / length, 0, 1)
	local clock = night and (18.3 + p * 12) % 24 or 6.4 + p * 11.8
	Lighting.ClockTime = clock
	for i = 1, #KEYS - 1 do
		local a, b = KEYS[i], KEYS[i + 1]
		if clock >= a[1] and clock <= b[1] then
			local t = (clock - a[1]) / (b[1] - a[1])
			atmosphere.Color = a[2]:Lerp(b[2], t)
			atmosphere.Decay = a[3]:Lerp(b[3], t)
			Lighting.Ambient = a[4]:Lerp(b[4], t)
			Lighting.OutdoorAmbient = a[5]:Lerp(b[5], t)
			local void = w.CurrentCamera:FindFirstChild("UnlimitedVoid") -- no fog inside the domain
			atmosphere.Density = void and 0 or a[6] + (b[6] - a[6]) * t
			atmosphere.Haze = void and 0 or HAZE
			Lighting.Brightness = a[7] + (b[7] - a[7]) * t
			break
		end
	end
	if Sky.red > 0.01 then
		atmosphere.Color = atmosphere.Color:Lerp(rgb(120, 16, 18), Sky.red * 0.8)
		atmosphere.Decay = atmosphere.Decay:Lerp(rgb(70, 4, 8), Sky.red * 0.8)
		Lighting.OutdoorAmbient = Lighting.OutdoorAmbient:Lerp(rgb(120, 46, 50), Sky.red * 0.6)
	end
	local show = night and p > 0.12 and p < 0.9
	if show then
		local sway = math.sin(os.clock() * 0.25) * 0.05
		local at = CFrame.new(-330, -40 + math.min((p - 0.12) * 900, 90), 250)
		local base = CFrame.lookAt(at.Position, Vector3.new(0, at.Y, 0)) * CFrame.Angles(0, 0, sway)
		for part, offset in giantParts do
			part.CFrame = base * offset
		end
	end
	giant.Parent = show and w or nil
end

return Sky


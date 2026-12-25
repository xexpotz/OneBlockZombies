-- The long fall: out of the bottom of the world, in again from the sky, down onto your own block.
-- Server and client both draw it from the same clock, so they always agree on where you are.
local Plunge = {
	Void = 0.55, -- seconds of falling on into the dark
	Sky = 1.9, -- seconds from the sky down to your block
	Speed = 170, -- studs per second in the dark
	Height = 300, -- studs above your block where you come out
}
Plunge.Total = Plunge.Void + Plunge.Sky

-- Where you are t seconds in, and which part of the fall that is: "void", "sky" or "done".
function Plunge.at(from, target, t)
	if t < Plunge.Void then
		return from - Vector3.new(0, Plunge.Speed * math.max(t, 0), 0), "void"
	elseif t < Plunge.Total then
		local u = (t - Plunge.Void) / Plunge.Sky
		return target + Vector3.new(0, Plunge.Height * (1 - 0.85 * u - 0.15 * u * u), 0), "sky"
	end
	return target, "done"
end

return Plunge

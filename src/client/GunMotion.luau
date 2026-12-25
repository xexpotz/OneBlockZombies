-- Moves the gun in your hands: a reload for every gun, and an inspect for every skin.
-- Distances are in the gun model's own studs (muzzle toward -Z); the rig scales them to the size you see.
-- To give a new skin its own inspect, add an entry to Motion.Inspects under the skin's name.
local Sound = require(script.Parent:WaitForChild("Sound"))
local Skins = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("GunSkins"))
local Motion = {}

local V, A, sin, cos, PI = Vector3.new, CFrame.Angles, math.sin, math.cos, math.pi
local ZERO, ONE = Vector3.zero, Vector3.one

------------------------------------------------------------------ curves

local function ease(t, a, b)
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
-- rises from a to b, falls from c to d
local function hold(t, a, b, c, d)
	return ease(t, a, b) * (1 - ease(t, c, d))
end
-- jumps to 1 at every time in the list, then dies away
local function hits(t, list, len)
	local best = 0
	for _, h in list do
		if t >= h then
			best = math.max(best, 1 - (t - h) / len)
		end
	end
	return best
end
-- keys = { time, value, time, value, ... }: smooth from one to the next. Values are numbers or Vector3s.
local function path(t, keys)
	local n = #keys
	for i = 1, n - 3, 2 do
		if t < keys[i + 2] then
			return keys[i + 1] + (keys[i + 3] - keys[i + 1]) * ease(t, keys[i], keys[i + 2])
		end
	end
	return keys[n]
end

------------------------------------------------------------------ the rig

-- model: from Look.item(gun, scale, skin)
function Motion.rig(model, gun, skin, scale)
	local rig = { gun = gun, skin = skin, scale = scale, parts = {}, now = {}, coats = {}, glow = -1 }
	for _, p in model:GetChildren() do
		if p:IsA("BasePart") then
			local pivot = p:GetAttribute("Pivot")
			rig.parts[p.Name] = {
				part = p,
				rest = p.CFrame,
				size = p.Size,
				pivot = pivot and pivot * scale or p.CFrame.Position,
			}
			local coat = p:FindFirstChildOfClass("SurfaceAppearance")
			if skin and coat then
				table.insert(rig.coats, coat)
			end
		end
	end
	local body = rig.parts.Body
	-- the middle of the whole gun, and a distance from which all of it fits on screen from the side
	local low, high = body.rest.Position, body.rest.Position
	for _, b in rig.parts do
		if b.part:IsA("MeshPart") then
			low, high = low:Min(b.rest.Position - b.size / 2), high:Max(b.rest.Position + b.size / 2)
		end
	end
	local span = (high - low) / scale
	rig.mid = (low + high) / 2
	rig.far = 1.1 + math.max(span.Z, span.Y * 1.5) * 0.3
	rig.zoom = 1.4 -- how many times that distance an inspect holds the gun at: lower is closer
	local source = Skins.model(gun, skin)
	rig.base = source and source:GetAttribute("Glow") or 2
	rig.moves = source and Motion.Inspects[source:GetAttribute("Inspect") or skin] or Motion.Inspects.Basic
	for _, name in rig.moves.parts or {} do
		if not rig.parts[name] then -- a borrowed inspect needs the same moving parts
			rig.moves = Motion.Inspects.Basic
			break
		end
	end
	if source then
		local color = source:GetAttribute("Color") or Color3.new(1, 1, 1)
		local e = Instance.new("ParticleEmitter")
		e.Enabled, e.Rate = false, 0
		e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
		e.LightEmission, e.LightInfluence, e.Brightness = 1, 0, 2.5
		e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.07), NumberSequenceKeypoint.new(1, 0) })
		e.Transparency = NumberSequence.new(0, 0.4)
		e.Lifetime, e.Speed = NumberRange.new(0.3, 0.75), NumberRange.new(0.8, 2.6)
		e.SpreadAngle, e.Acceleration, e.Drag = Vector2.new(180, 180), V(0, -2.5, 0), 1
		e.Shape, e.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
		e.Parent = body.part
		rig.sparks = e
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Parent = color, 5, 0, body.part
		rig.light = light
	end
	return rig
end

-- where a part is this frame: moved by `at`, turned by `turn` about its pivot, stretched by `size`
local function put(rig, name, at, turn, size)
	rig.now[name] = { at = at or ZERO, turn = turn or CFrame.identity, size = size }
end

-- puts every part where the last step left it; cf is the gun in the world
function Motion.place(rig, cf)
	for name, b in rig.parts do
		local n = rig.now[name]
		if n then
			local size = n.size or ONE
			b.part.CFrame = cf
				* CFrame.new(b.pivot + n.at * rig.scale)
				* n.turn
				* CFrame.new((b.rest.Position - b.pivot) * size)
				* b.rest.Rotation
			if n.size or b.grown then
				b.part.Size, b.grown = b.size * size, n.size ~= nil
			end
		else
			b.part.CFrame = cf * b.rest
			if b.grown then
				b.part.Size, b.grown = b.size, false
			end
		end
	end
end

local function glow(rig, k)
	k = math.max(k, 0)
	if math.abs(k - rig.glow) > 0.03 then
		rig.glow = k
		for _, coat in rig.coats do
			coat.EmissiveStrength = rig.base * k
		end
		if rig.light then
			rig.light.Brightness = math.max(k - 1, 0) * 1.6
		end
	end
end

------------------------------------------------------------------ reloads

-- r.move, r.turn: how the gun leans. r.left, r.right: where the hands are, on the gun. u runs from 0 to 1.
local POUCH = V(-0.9, -3.4, 0.9)
local GRIP = V(0.06, -0.2, 0.28)
local function lean(r, k, move, turn)
	r.move += move * k
	r.turn += turn * k
end
-- the left hand takes the magazine out, fetches a new one and pushes it home
local function swapMag(r, rig, u, home, mag, t, tilt)
	local y = u < t[4] and path(u, { t[1], 0, t[2], -3.3 }) or path(u, { t[4], -3.3, t[5], -0.25, t[6], 0 })
	local seat = math.clamp(-y / 0.8, 0, 1)
	put(rig, "Mag", V(0, y, 0), A(tilt * seat, 0, 0))
	local hand = mag + V(0, y, 0)
	r.left = u < t[1] and path(u, { 0, home, t[1], mag })
		or u < t[2] and hand
		or u < t[3] and path(u, { t[2], hand, t[3], POUCH })
		or u < t[4] and path(u, { t[3], POUCH, t[4], hand })
		or hand
end

local Reloads = {}
function Reloads.pistol(r, rig, u, home)
	lean(r, hold(u, 0, 0.14, 0.86, 1), V(-0.12, 0.3, 0.1), V(0.42, 0.3, 0.5))
	lean(r, hits(u, { 0.6 }, 0.12), V(0, 0.07, 0), V(0.1, 0, 0))
	-- the empty magazine falls out by itself
	local drop = math.clamp((u - 0.08) / 0.2, 0, 1)
	local y = u < 0.32 and -3.6 * drop * drop or path(u, { 0.32, -3.4, 0.55, -0.3, 0.6, 0 })
	put(rig, "Mag", V(0, y, u < 0.32 and drop * 0.3 or 0), A(u < 0.32 and drop * -0.5 or 0, 0, 0))
	local mag, top = V(0, -0.75, 0.35), V(-0.05, 0.85, 0.3)
	local back = path(u, { 0.68, 0, 0.78, 0.55, 0.82, 0.55, 0.85, 0 })
	put(rig, "Slide", V(0, 0, back))
	r.left = u < 0.32 and path(u, { 0.05, home, 0.26, POUCH, 0.32, mag + V(0, y, 0) })
		or u < 0.62 and mag + V(0, y, 0)
		or path(u, { 0.62, mag, 0.68, top, 0.78, top + V(0, 0, 0.55), 0.86, top + V(-0.2, 0.1, 0.8), 1, home })
end
function Reloads.revolver(r, rig, u, home)
	local out = hold(u, 0.08, 0.16, 0.74, 0.8)
	lean(r, hold(u, 0.02, 0.14, 0.24, 0.36), V(-0.1, 0.35, 0.2), V(1.05, 0.2, 0.25)) -- empties fall out
	lean(r, hold(u, 0.26, 0.38, 0.7, 0.8), V(-0.05, 0.28, 0.1), V(-0.15, 0.35, 0.75))
	lean(r, hits(u, { 0.8 }, 0.16), V(0, 0.05, 0), V(0, 0, -0.45)) -- flicked shut
	put(rig, "Mag", V(-0.5, -0.12, 0) * out, A(0, 0, ease(u, 0.6, 0.98) * PI * 4))
	local gate = V(-0.55, 0.5, 0.35)
	local load = path(u, { 0.3, 1, 0.5, 0 }) -- the fresh rounds go in from behind
	if u > 0.3 and u < 0.56 then
		r.round = V(-0.5, 0.46, 0.05 + load * 0.9 - 0.25 * ease(u, 0.5, 0.56))
	end
	r.left = path(u, {
		0, home, 0.1, V(-0.4, 0.4, -0.4), 0.2, V(-0.5, 0.2, -0.3), 0.3, POUCH, 0.5, gate + V(0, 0, 0.25), 0.56, gate,
		0.68, V(-0.6, 0.45, -0.3), 0.8, V(-0.35, 0.45, -0.4), 1, home,
	})
end
function Reloads.smg(r, rig, u, home)
	lean(r, hold(u, 0, 0.12, 0.88, 1), V(-0.1, 0.24, 0.1), V(0.3, 0.32, 0.42))
	lean(r, hits(u, { 0.6 }, 0.12), V(0, 0.08, 0), V(0.1, 0, 0))
	local mag, knob = V(-0.05, -0.7, -1.05), V(-0.35, 0.72, -0.8)
	swapMag(r, rig, u, home, mag, { 0.1, 0.26, 0.32, 0.36, 0.55, 0.6 }, 0.25)
	put(rig, "Slide", V(0, 0, path(u, { 0.72, 0, 0.8, 0.5, 0.83, 0.5, 0.86, 0 })))
	if u > 0.63 then
		r.left = path(u, { 0.63, mag, 0.72, knob, 0.8, knob + V(0, 0, 0.5), 0.88, knob + V(-0.2, 0.1, 0.5), 1, home })
	end
end
function Reloads.rifle(r, rig, u, home)
	lean(r, hold(u, 0, 0.12, 0.9, 1), V(-0.12, 0.26, 0.1), V(0.28, 0.35, 0.5))
	lean(r, hits(u, { 0.58, 0.66 }, 0.1), V(0, 0.07, 0), V(0.08, 0, 0)) -- in, then a slap to be sure
	local mag, bolt = V(-0.05, -0.75, -1.12), V(-0.12, 0.78, 0.3)
	swapMag(r, rig, u, home, mag, { 0.1, 0.27, 0.33, 0.37, 0.53, 0.58 }, 0.4)
	put(rig, "Slide", V(0, 0, path(u, { 0.76, 0, 0.83, 0.55, 0.86, 0.55, 0.89, 0 })))
	if u > 0.58 then
		r.left = path(u, {
			0.58, mag, 0.62, mag + V(0, -0.45, 0), 0.66, mag, 0.76, bolt, 0.83, bolt + V(0, 0, 0.55),
			0.9, bolt + V(-0.3, 0.1, 0.4), 1, home,
		})
	end
end
function Reloads.sniper(r, rig, u, home)
	lean(r, hold(u, 0, 0.1, 0.62, 0.72), V(-0.12, 0.26, 0.15), V(0.24, 0.32, 0.45))
	lean(r, hits(u, { 0.56 }, 0.12), V(0, 0.08, 0), V(0.08, 0, 0))
	lean(r, hold(u, 0.64, 0.72, 0.92, 1), V(-0.08, 0.16, 0.05), V(0.08, 0.18, -0.35)) -- rolls over to work the bolt
	local mag = V(-0.05, -0.45, -0.91)
	swapMag(r, rig, u, home, mag, { 0.1, 0.27, 0.33, 0.37, 0.52, 0.56 }, 0.3)
	local lift = hold(u, 0.72, 0.76, 0.88, 0.92)
	local back = path(u, { 0.76, 0, 0.81, 0.8, 0.84, 0.8, 0.88, 0 })
	put(rig, "Slide", V(0, 0, back), A(0, 0, lift * 0.7))
	local bolt = V(0.55, 0.42 + lift * 0.25, 0.25 + back)
	r.right = path(u, { 0.64, GRIP, 0.72, bolt, 0.92, bolt, 1, GRIP })
	if u > 0.58 then
		r.left = path(u, { 0.58, mag, 0.7, home })
	end
end
function Reloads.lmg(r, rig, u, home)
	lean(r, hold(u, 0, 0.1, 0.9, 1), V(-0.1, 0.34, 0.15), V(0.3, 0.3, 0.38))
	lean(r, hold(u, 0.42, 0.52, 0.56, 0.62), V(0, -0.1, 0), V(-0.1, 0, 0.1)) -- the drum is heavy
	lean(r, hits(u, { 0.58, 0.67 }, 0.08), V(0, 0.08, 0), V(0.08, 0, 0.05))
	local drum = V(-0.2, -0.5, -0.8)
	swapMag(r, rig, u, home, drum, { 0.11, 0.26, 0.32, 0.36, 0.54, 0.58 }, 0)
	local n = rig.now.Mag
	n.turn = A(0, 0, math.clamp(-n.at.Y / 1.2, 0, 1) * 0.6)
	local back = path(u, { 0.78, 0, 0.84, 0.75, 0.87, 0.75, 0.9, 0 })
	put(rig, "Slide", V(0, 0, back))
	local bolt = V(0.45, 0.42, -0.35 + back)
	r.right = path(u, { 0.7, GRIP, 0.78, bolt, 0.9, bolt, 0.98, GRIP })
	if u > 0.58 then
		r.left = path(u, { 0.58, drum, 0.62, drum + V(-0.3, -0.5, 0), 0.67, drum, 0.78, home })
	end
end
function Reloads.shotgun(r, rig, u, home)
	lean(r, hold(u, 0, 0.1, 0.74, 0.82), V(-0.1, 0.3, 0.1), V(0.3, 0.3, 0.75))
	local port = V(-0.1, 0.02, -0.55)
	-- four shells, one after another
	local n = (u - 0.1) / 0.155
	if n >= 0 and n < 4 then
		local k = n % 1
		r.left = path(k, { 0, n < 1 and home or port, 0.35, POUCH, 0.75, port + V(0, -0.35, 0.3), 0.9, port })
		if k > 0.38 and k < 0.92 then
			r.round = r.left + V(0.05, 0.12, -0.12)
		end
		lean(r, hits(k, { 0.86 }, 0.14), V(0, 0.05, 0), V(0.06, 0, 0))
	elseif n >= 4 then
		r.left = path(u, { 0.72, port, 0.8, home })
	end
	local back = path(u, { 0.82, 0, 0.88, 0.6, 0.9, 0.6, 0.95, 0 })
	put(rig, "Slide", V(0, 0, back))
	r.left = (r.left or home) + V(0, 0, back)
	lean(r, back / 0.6, V(0, 0.05, 0.1), V(0.14, 0, 0))
end
function Reloads.flamer(r, rig, u, home)
	lean(r, hold(u, 0, 0.1, 0.8, 0.92), V(-0.1, 0.32, 0.15), V(0.26, 0.34, 0.5))
	lean(r, hits(u, { 0.62 }, 0.1), V(0, 0.07, 0), V(0.08, 0, 0))
	local tank = V(-0.3, -0.2, -1.5)
	-- unscrewed, pulled off, and a full one screwed on
	swapMag(r, rig, u, home, tank, { 0.16, 0.32, 0.37, 0.4, 0.58, 0.62 }, 0)
	local screw = u < 0.35 and ease(u, 0.08, 0.16) or 1 - ease(u, 0.63, 0.74)
	rig.now.Mag.turn = A(0, 0, screw * 1.1)
	if u > 0.62 then
		r.left = path(u, { 0.62, tank, 0.76, tank + V(-0.05, 0.15, 0), 0.9, home })
	end
end

-- when each sound plays, as a part of the reload
local ReloadSounds = {
	pistol = { { 0.08, "mag_out" }, { 0.58, "mag_in" }, { 0.83, "slide" } },
	revolver = { { 0.08, "slide" }, { 0.2, "mag_out" }, { 0.54, "mag_in" }, { 0.79, "lock" } },
	smg = { { 0.12, "mag_out" }, { 0.58, "mag_in" }, { 0.84, "slide" } },
	rifle = { { 0.12, "mag_out" }, { 0.56, "mag_in" }, { 0.66, "mag_in" }, { 0.86, "slide" } },
	sniper = { { 0.12, "mag_out" }, { 0.54, "mag_in" }, { 0.76, "mag_out" }, { 0.87, "slide" } },
	lmg = { { 0.12, "mag_out" }, { 0.56, "mag_in" }, { 0.67, "mag_in" }, { 0.8, "mag_out" }, { 0.88, "slide" } },
	shotgun = { { 0.23, "mag_in" }, { 0.385, "mag_in" }, { 0.54, "mag_in" }, { 0.695, "mag_in" }, { 0.86, "mag_out" }, { 0.93, "slide" } },
	flamer = { { 0.1, "mag_out" }, { 0.2, "mag_out" }, { 0.6, "mag_in" }, { 0.73, "lock" } },
}
-- the moment the new ammo is in: the skin answers with its own flourish
local LOADED = { pistol = 0.58, revolver = 0.79, smg = 0.58, rifle = 0.56, sniper = 0.54, lmg = 0.56, shotgun = 0.93, flamer = 0.62 }

------------------------------------------------------------------ inspects

-- Each follows the beats of the reference clip. len = seconds. r.show = 1 holds the gun up in front of you, r.at moves
-- it from there, r.face turns it, r.grip = 0 lets go of it. idle runs while you just hold the gun, load on a reload.
local LEFT, RIGHT = 1.05, -0.85 -- turned so you see its left or right side
local function wings(rig, a)
	put(rig, "WingL", nil, A(0, 0, a))
	put(rig, "WingR", nil, A(0, 0, -a))
end
local function jet(rig, open, thrust, t)
	put(rig, "WingL", nil, A(0, (1 - open) * 0.62, 0))
	put(rig, "WingR", nil, A(0, -(1 - open) * 0.62, 0))
	put(rig, "FinL", nil, A(0, 0, (1 - open) * -0.5))
	put(rig, "FinR", nil, A(0, 0, (1 - open) * 0.5))
	put(rig, "Thrust", nil, nil, V(1, 1, thrust * (1 + 0.12 * sin(t * 50))))
end
local function flames(rig, t, k)
	put(rig, "Flames", nil, nil, V(1, k * (1 + 0.1 * sin(t * 9) + 0.06 * sin(t * 23)), 1 + 0.03 * sin(t * 13)))
end
local EYES = { "EyeL1", "EyeL2", "EyeR1", "EyeR2" }
local function eyes(rig, t)
	for i, name in EYES do
		-- each eye picks a new spot to stare at, and snaps to it
		local s = t * 1.4 + i * 0.4
		local n, k = math.floor(s), ease(s % 1, 0, 0.18)
		local function spot(m)
			return math.abs(sin(m * 12.9 + i * 4) * 43758.5) % 1 - 0.5
		end
		local y = spot(n - 1) + (spot(n) - spot(n - 1)) * k
		local z = spot(n + 6) + (spot(n + 7) - spot(n + 6)) * k
		put(rig, name, nil, A(0, y * 0.8, z * 0.7))
	end
end
local SKULLS = { "SkullL1", "SkullL2", "SkullL3", "SkullR1", "SkullR2", "SkullR3" }
local function strings(rig, t, amount)
	for i = 1, 6 do
		put(rig, "String" .. i, V(sin(t * (90 + i * 11)) * 0.022 * amount(i), 0, 0))
	end
end
local CHORDS = { 3.06, 3.87, 5.6, 6.8, 8.23, 9.38, 10.46, 11.57, 12.55, 13.56, 16.39 }

Motion.Inspects = {
	-- guns without a skin
	Basic = {
		len = 4.6,
		run = function(r, _, t)
			r.show = hold(t, 0, 0.55, 4, 4.6)
			r.face = A(0.1, path(t, { 0.3, LEFT, 1.7, LEFT + 0.1, 2.5, RIGHT, 3.8, RIGHT - 0.1 }), hold(t, 0.4, 0.8, 1.6, 2.2) * 0.15)
			r.away = r.show
			return 1
		end,
		sounds = { { 0.1, "swing", 0.8 }, { 2, "swing", 0.9 }, { 4.2, "mag_in", 0.8 } },
	},
	Hornet = {
		len = 14.5,
		parts = { "WingL", "WingR" },
		-- the wings beat, it leaves your hand, hovers, turns right round and flies back
		run = function(r, rig, t)
			local f = hold(t, 3.9, 4.6, 12.2, 13.2)
			wings(rig, sin(t * 46) * 0.38 * hold(t, 1.4, 1.7, 13.4, 14.2))
			r.show = hold(t, 0, 0.7, 13.5, 14.3)
			r.away, r.grip = r.show, 1 - f
			r.at = V(sin(t * 1.5) * 0.5, 0.12 + sin(t * 2.6) * 0.1, -0.7) * f
			r.face = A(0.1 + sin(t * 2) * 0.12 * f, LEFT - 0.15 + ease(t, 5, 11.5) * PI * 2, cos(t * 1.5) * 0.2 * f)
			return 1 + f * 0.6
		end,
		idle = function(rig, t)
			local n = t % 5 -- a flick of the wings now and then
			wings(rig, sin(t * 46) * 0.25 * hold(n, 4.2, 4.3, 4.7, 4.9))
		end,
		load = function(rig, t, since)
			wings(rig, sin(t * 46) * 0.38 * hold(since, 0, 0.05, 0.3, 0.5))
		end,
		hits = { 4.26, 12.52 },
		sounds = {
			{ 1.45, "skin_buzz" }, { 2.6, "skin_buzz" }, { 3.75, "skin_buzz", 1.1 }, { 4.26, "swing", 0.8 }, { 4.9, "skin_buzz", 1.15 },
			{ 6.05, "skin_buzz", 1.1 }, { 7.2, "skin_buzz", 1.2 }, { 8.35, "skin_buzz", 1.05 }, { 9.5, "skin_buzz", 1.15 },
			{ 10.65, "skin_buzz", 1.1 }, { 11.7, "skin_buzz", 1.25 }, { 12.9, "mag_in", 0.8 }, { 13, "skin_buzz", 0.95 },
		},
		loadSound = "skin_buzz",
	},
	Dragonblade = {
		len = 9.8,
		parts = { "Mag" },
		-- the cylinder spins up, the blade heats, and the gun flips through the air into your hand
		run = function(r, rig, t)
			put(rig, "Mag", nil, A(0, 0, ease(t, 0.6, 3.3) * PI * 6 + ease(t, 8.4, 9.6) * PI * 2))
			r.show = hold(t, 0, 0.7, 9, 9.8)
			r.away, r.grip = r.show, 1 - hold(t, 4.55, 4.8, 8.2, 8.44)
			r.at = V(0, hold(t, 4.6, 5.6, 7.4, 8.44) * 0.25, 0)
			r.face = A(0.08, LEFT, 0) * A(ease(t, 4.6, 8.44) * PI * 4, 0, 0)
			return 0.8 + 1.6 * hold(t, 2.6, 3.2, 8.4, 9.6)
		end,
		hits = { 2.78, 3.26, 4.7, 8.44 },
		sounds = {
			{ 0.7, "tick" }, { 1.05, "tick" }, { 1.3, "tick" }, { 1.5, "tick" }, { 1.68, "tick" }, { 1.85, "tick" }, { 2.02, "tick" },
			{ 2.2, "tick" }, { 2.42, "tick" }, { 2.75, "lock", 1.3 }, { 2.8, "skin_flame", 0.9 }, { 4.65, "swing", 0.8 },
			{ 5.6, "swing", 0.9 }, { 6.5, "swing", 1 }, { 7.4, "swing", 0.9 }, { 8.42, "lock" }, { 8.7, "tick" }, { 9, "tick" }, { 9.3, "tick" },
		},
		loadSound = "skin_flame",
	},
	Emberskull = {
		len = 10.6,
		parts = SKULLS,
		-- the cracks flare, the gold skulls tear loose and circle the gun, then slam back into their sockets
		run = function(r, rig, t)
			local f = hold(t, 3.3, 4.1, 7.4, 8.7)
			for i, name in SKULLS do
				local b, a = rig.parts[name].pivot / rig.scale, t * 1.7 + i * PI / 3
				local to = V(cos(a) * 1.5, 0.75 + sin(a * 2) * 0.35, -0.7 + sin(a) * 1.7)
				put(rig, name, (to - b) * f, A(0, f * -a, 0), ONE * (1 + f * 0.35))
			end
			r.show = hold(t, 0, 0.7, 9.7, 10.5)
			r.away = r.show
			r.at = V(sin(t * 60) * 0.012 * hold(t, 1.9, 2.1, 3.6, 3.9), -0.1 * f, -0.35 * f)
			r.face = A(0.12, LEFT - 0.1 + sin(t * 0.8) * 0.12, 0.05)
			return 1 + 1.5 * hold(t, 1.9, 2.5, 8.6, 9.8)
		end,
		load = function(rig, t, since)
			local k = hold(since, 0, 0.05, 0.25, 0.5)
			for i, name in SKULLS do -- they rattle in their sockets
				put(rig, name, V(i <= 3 and -0.1 or 0.1, 0, 0) * k, A(sin(t * 50 + i) * 0.35 * k, 0, 0))
			end
		end,
		hits = { 2.12, 3.66, 5.1, 7.05, 8.7 },
		sounds = {
			{ 2.1, "skin_flame" }, { 3.5, "bang", 0.8 }, { 3.7, "swing", 0.7 }, { 5.1, "swing", 0.6 }, { 6.1, "swing", 0.65 },
			{ 7.05, "swing", 0.7 }, { 8.62, "lock", 0.9 }, { 8.7, "bang", 0.9 },
		},
		loadSound = "skin_flame",
	},
	Watcher = {
		len = 12.5,
		parts = EYES,
		-- the eyes look around on their own, the tank flashes like lightning, then the pump racks
		run = function(r, rig, t)
			eyes(rig, t)
			local back = 0.6 * hold(t, 9.6, 9.75, 10, 10.2)
			put(rig, "Slide", V(0, 0, back))
			r.show = hold(t, 0, 0.7, 11.6, 12.4)
			r.away = r.show * (1 - ease(t, 8.9, 9.5))
			r.left = r.home + V(0, 0, back)
			local b = hold(t, 5, 5.2, 8.6, 9.3)
			r.at = V(sin(t * 70) * 0.012 * b, 0, 0)
			r.face = A(0.1, path(t, { 0, LEFT, 3.8, LEFT, 4.8, RIGHT, 8, RIGHT, 9.1, LEFT - 0.25 }), 0.05)
			return 1 + b * (1.1 + 0.9 * sin(t * 37) * sin(t * 23))
		end,
		idle = eyes,
		hits = { 5.11, 6.02, 6.56, 7.23, 8.23, 8.58 },
		sounds = {
			{ 5.11, "skin_zap" }, { 6.02, "skin_zap", 1.1 }, { 6.56, "skin_zap", 0.95 }, { 7.23, "skin_zap", 1.15 },
			{ 8.23, "skin_zap" }, { 8.58, "skin_zap", 1.2 }, { 9.65, "mag_out", 0.8 }, { 10.1, "slide", 0.9 },
		},
		loadSound = "skin_zap",
	},
	Nightorb = {
		len = 16,
		parts = { "Orb" },
		-- the silver orb lifts out of its ring, grows, hangs in the air and drops back in
		run = function(r, rig, t)
			local f = hold(t, 2.3, 4, 13.6, 15.1)
			put(rig, "Orb", V(-0.7, 0.95 + sin(t * 1.4) * 0.1, -0.5) * f, A(t * 0.8 * f, t * 1.1 * f, 0), ONE * (1 + f * 1.1))
			r.show = hold(t, 0, 0.7, 15.2, 15.9)
			r.away = r.show
			r.at = V(0, -0.12, -0.1) * f
			r.face = A(0.1, LEFT - 0.1 + sin(t * 0.5) * 0.1, -0.12 * f)
			return 1 + 1.3 * hits(t, { 1.77, 2.42, 9.59, 15.1 }, 1.2) + f * 0.4
		end,
		load = function(rig, t, since)
			local k = hold(since, 0, 0.12, 0.3, 0.55)
			put(rig, "Orb", V(-0.3 * k, 0, 0), A(0, ease(since, 0, 0.55) * PI * 4, 0))
		end,
		hits = { 1.77, 2.42, 9.59, 15.1 },
		sounds = {
			{ 1.77, "skin_orb" }, { 2.42, "skin_orb", 1.2 }, { 3.2, "swing", 0.5 }, { 6, "skin_orb", 0.8 }, { 9.59, "skin_orb", 1.1 },
			{ 14.2, "swing", 0.55 }, { 15.08, "lock", 0.8 }, { 15.1, "skin_orb", 0.9 },
		},
		loadSound = "skin_orb",
	},
	Skylance = {
		len = 14.1,
		parts = { "WingL", "WingR", "FinL", "FinR", "Thrust" },
		-- the wings swing out, the engine lights, and the rifle flies a loop before you catch it
		run = function(r, rig, t)
			local f = hold(t, 3.9, 5, 11.8, 13.2)
			local a = ease(t, 4.2, 12.6) * PI * 2
			local p = 0.15 + 1.25 * hold(t, 2.8, 3.9, 12.3, 13.3)
			jet(rig, hold(t, 0.7, 1.4, 13.2, 13.9), p, t)
			r.show = hold(t, 0, 0.7, 13.3, 14.05)
			r.away, r.grip = r.show, 1 - f
			r.at = V((1 - cos(a)) * 0.35 - 0.35, 0.2 + sin(a * 2) * 0.22, -1.1 + sin(a) * 0.5) * f
			r.face = A(0.1 + 0.12 * f, LEFT - a, sin(a) * 0.6 * f)
			return 1 + p * 0.5
		end,
		idle = function(rig, t)
			jet(rig, 0, 0.15, t)
		end,
		load = function(rig, t, since)
			local k = hold(since, 0, 0.12, 0.35, 0.6)
			jet(rig, k, 0.15 + k * 0.8, t)
		end,
		hits = { 3.9, 13.31 },
		sounds = {
			{ 0.8, "slide", 0.8 }, { 2.8, "skin_jet", 0.8 }, { 3.9, "skin_jet" }, { 5, "skin_jet", 1.1 }, { 6.1, "skin_jet", 1.2 }, { 7.2, "skin_jet", 1.1 },
			{ 8.3, "skin_jet", 1.25 }, { 9.4, "skin_jet", 1.15 }, { 10.5, "skin_jet", 1 }, { 11.6, "skin_jet", 0.85 }, { 13.2, "lock" }, { 13.5, "slide", 0.8 },
		},
		loadSound = "skin_jet",
	},
	Hellstring = {
		len = 19,
		parts = { "String1", "String2", "String3", "String4", "String5", "String6" },
		-- six glowing strings ring out one after another, with sparks on every big chord
		run = function(r, rig, t)
			strings(rig, t, function(i)
				return hits(t - i * 0.045, CHORDS, 0.9)
			end)
			r.show = hold(t, 0, 0.8, 18, 18.9)
			r.at = V(0, 0.06 * hits(t, CHORDS, 0.3), 0)
			r.face = A(0.05, LEFT + 0.1, 0.16 + 0.05 * sin(t * 3.4) * hold(t, 2.8, 3.4, 15, 16))
			-- your left hand strums: down across the strings on every chord, then back up
			local up = 1
			for _, h in CHORDS do
				if t > h - 0.08 then
					up = 1 - hold(t, h - 0.08, h + 0.12, h + 0.3, h + 0.6)
				end
			end
			r.left = path(t, { 0.9, r.home, 2.4, V(-0.5, 0.85, -1), 17.2, V(-0.5, 0.85, -1), 18.4, r.home }) - V(0, 0.6 * (1 - up), 0)
			return 1 + 1.6 * hits(t, CHORDS, 0.7)
		end,
		load = function(rig, t, since)
			strings(rig, t, function(i)
				return math.clamp(1 - (since - i * 0.03) / 0.7, 0, 1)
			end)
		end,
		hits = { 3.06, 3.87, 8.23, 9.38, 10.46, 11.57, 12.55, 13.56, 16.39 },
		sounds = {
			{ 3.06, "skin_chord" }, { 3.87, "skin_chord", 1.12 }, { 5.6, "skin_chord", 0.89 }, { 6.8, "skin_chord" }, { 8.23, "skin_chord", 1.12 },
			{ 9.38, "skin_chord", 1.19 }, { 10.46, "skin_chord", 1 }, { 11.57, "skin_chord", 0.89 }, { 12.55, "skin_chord", 1 },
			{ 13.56, "skin_chord", 1.12 }, { 16.39, "skin_chord", 0.75 },
		},
		loadSound = "skin_chord",
	},
	Drakefire = {
		len = 12.4,
		parts = { "Jaw", "Flames" },
		-- the dragon opens its jaw and roars, and the fire along its spine flares up
		run = function(r, rig, t)
			local j = hold(t, 1.5, 1.9, 2.3, 2.7) * 0.5 + hold(t, 2.9, 3.3, 5.2, 5.8) + hold(t, 11, 11.2, 11.5, 11.9) * 0.4
			put(rig, "Jaw", nil, A(-0.42 * j, 0, 0))
			flames(rig, t, 1 + j)
			r.show = hold(t, 0, 0.7, 11.6, 12.3)
			r.away = r.show
			r.at = V(sin(t * 55) * 0.014 * hold(t, 2.9, 3.2, 5, 5.6), 0, 0)
			r.face = A(0.08, path(t, { 0, LEFT - 0.1, 6.2, LEFT - 0.1, 7.6, RIGHT, 9.4, RIGHT, 10.6, LEFT - 0.2 }), 0.04)
				* A(0.16 * hold(t, 2.7, 3.2, 5.2, 6), 0, 0)
			return 1 + 0.9 * j
		end,
		idle = function(rig, t)
			flames(rig, t, 1)
		end,
		load = function(rig, t, since)
			local k = hold(since, 0, 0.1, 0.4, 0.65)
			put(rig, "Jaw", nil, A(-0.42 * k, 0, 0))
			flames(rig, t, 1 + k)
		end,
		hits = { 1.6, 2.98, 3.54, 4.42, 4.81 },
		sounds = {
			{ 1.6, "skin_growl", 1.15 }, { 2.95, "skin_growl" }, { 3.1, "skin_flame", 0.8 }, { 4.1, "skin_flame", 0.75 },
			{ 5.4, "bang", 0.8 }, { 11.1, "skin_growl", 1.3 },
		},
		loadSound = "skin_growl",
	},
}

-- the second set of skins lives in its own file
for name, moves in require(script.Parent:WaitForChild("SkinMoves"))(ease, hold, put) do
	Motion.Inspects[name] = moves
end

------------------------------------------------------------------ playing them

local FADE = 0.2
local function begin(rig, kind, len)
	if rig.last and (rig.kind or rig.from) then
		rig.from, rig.fadeAt = rig.last, os.clock() -- blend out of whatever it was doing
	end
	rig.kind, rig.len, rig.start, rig.nextSound, rig.nextHit = kind, len, os.clock(), 1, 1
end

function Motion.stop(rig)
	if rig.kind then
		begin(rig, nil, 0)
	end
end
function Motion.inspect(rig)
	begin(rig, "inspect", rig.moves.len)
end
function Motion.reload(rig, len)
	begin(rig, "reload", len)
end

local function burst(rig, n)
	if rig.sparks then
		rig.sparks:Emit(n)
	end
end

-- hip: where the gun is when nothing plays, seen from the camera. slide: 0-1, how far a shot threw the slide back.
-- fore: where the left hand rests. Returns the gun seen from the camera, and what Motion.arms needs.
function Motion.step(rig, hip, slide, fore)
	local now = os.clock()
	local home = V(-0.12, 0.04, fore)
	local r = { move = ZERO, turn = ZERO, show = 0, at = ZERO, face = CFrame.identity, grip = 1, away = 0, home = home }
	table.clear(rig.now)
	local t = now - (rig.start or 0)
	if rig.kind and t >= rig.len then
		rig.kind = nil
	end
	local shine, moves = 1, rig.moves
	if rig.kind == "inspect" then
		shine = moves.run(r, rig, t)
		while moves.hits and moves.hits[rig.nextHit] and t >= moves.hits[rig.nextHit] do
			rig.nextHit += 1
			burst(rig, 22)
		end
		while moves.sounds[rig.nextSound] and t >= moves.sounds[rig.nextSound][1] do
			local s = moves.sounds[rig.nextSound]
			rig.nextSound += 1
			Sound.play(s[2], nil, nil, s[3])
		end
	else
		if moves.idle then
			moves.idle(rig, now)
		end
		if rig.kind == "reload" then
			local u, list = t / rig.len, ReloadSounds[rig.gun]
			local since = t - LOADED[rig.gun] * rig.len
			if rig.skin and since > 0 then
				if moves.load then
					moves.load(rig, now, since)
				end
				shine = 1 + 1.8 * math.max(1 - since / 0.6, 0)
				if rig.nextHit == 1 then
					rig.nextHit = 2
					burst(rig, 16)
					if moves.loadSound then
						Sound.play(moves.loadSound)
					end
				end
			end
			Reloads[rig.gun](r, rig, u, home)
			while list[rig.nextSound] and u >= list[rig.nextSound][1] do
				Sound.play(list[rig.nextSound][2])
				rig.nextSound += 1
			end
		elseif slide > 0 then
			put(rig, "Slide", V(0, 0, slide * 0.34))
		end
	end
	glow(rig, shine)

	local cf = hip * CFrame.new(r.move) * A(r.turn.X, r.turn.Y, r.turn.Z)
	if r.show > 0 then
		local shown = CFrame.new(r.at + V(0.05, -0.05, -rig.far * rig.scale * rig.zoom)) * r.face * CFrame.new(-rig.mid)
		cf = cf:Lerp(shown, r.show)
	end
	if rig.from then
		local k = ease(now, rig.fadeAt, rig.fadeAt + FADE)
		cf = rig.from:Lerp(cf, k)
		if k >= 1 then
			rig.from = nil
		end
	end
	rig.last = cf
	return cf, r
end

-- An arm from a hand to its elbow, both seen from the camera.
local function reach(arm, camera, hand, elbow)
	local len = math.max((hand - elbow).Magnitude * 0.95, 1.8)
	arm.Size = V(arm.Size.X, arm.Size.Y, len)
	arm.CFrame = camera * CFrame.lookAt(hand, elbow) * CFrame.new(0, 0, -len / 2)
end
function Motion.arms(rig, r, camera, hip, cf, right, left)
	local s = rig.scale
	local low = hip * (V(0.1, -0.75, 0.9) * s) -- the right hand waits here while the gun flies
	-- holding the gun up to look at it, both elbows drop so the arms come from below and hide nothing
	local far = -rig.far * s * rig.zoom
	local elbow = (hip * (V(0.26, -1.26, 3.7) * s)):Lerp(V(1.2, -2.7, far * 0.8), r.show)
	local other = (hip * (V(-1.7, -2.3, 1.5) * s)):Lerp(V(-1.3, -2.7, far * 0.8), r.show)
	reach(right, camera, (cf * ((r.right or GRIP) * s)):Lerp(low, 1 - r.grip), elbow)
	reach(left, camera, (cf * ((r.left or r.home) * s)):Lerp(V(-0.9, -2.1, -0.9), r.away), other)
end

-- the loose shell or fresh rounds in your left hand
function Motion.round(rig, r, cf, part)
	part.Transparency = r.round and 0 or 1
	if r.round then
		part.CFrame = cf * CFrame.new(r.round * rig.scale) * A(0, PI / 2, 0)
	end
end

return Motion

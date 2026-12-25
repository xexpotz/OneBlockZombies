-- Plays the sounds listed in Config.Sounds, flat or at a place in the world.
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")
local C = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("Config"))
local Sound = {}

local MAX_VOICES = 6 -- copies of one recording that may ring at once
local FADE = 0.05
local voices, last = {}, {}

local output = Instance.new("AudioDeviceOutput")
output.Parent = SoundService

local function newVoice(id)
	local spot = Instance.new("Attachment")
	spot.Name = "Voice"
	local player = Instance.new("AudioPlayer")
	player.Asset = "rbxassetid://" .. id
	player.Parent = spot
	local emitter = Instance.new("AudioEmitter")
	emitter:SetDistanceAttenuation({ [0] = 1, [12] = 0.8, [45] = 0.25, [90] = 0 })
	emitter.Parent = spot
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = player, output, player
	spot.Parent = workspace.Terrain
	local v = { spot = spot, player = player, emitter = emitter, wire = wire, free = 0, turn = 0 }
	table.insert(voices[id], v)
	return v
end

local function freeVoice(id, now)
	local oldest
	for _, v in voices[id] do
		if v.free <= now then
			return v
		elseif not oldest or v.free < oldest.free then
			oldest = v
		end
	end
	return #voices[id] < MAX_VOICES and newVoice(id) or oldest
end

-- false when there is no such sound, or Roblox has not loaded it (or this game may not use it)
function Sound.ready(name)
	local s = C.Sounds[name]
	local v = s and voices[s[1][1]][1]
	return v ~= nil and v.player.IsReady
end

-- at: world position, or nil for "in your own hands". loud and speed multiply the tuned values.
function Sound.play(name, at, loud, speed)
	local s, now = C.Sounds[name], os.clock()
	if now - (last[name] or 0) < (s.gap or 0.03) then
		return
	end
	last[name] = now
	local clip = s[math.random(#s)]
	local v = freeVoice(clip[1], now)
	local p = v.player
	if v.fade then
		v.fade:Cancel()
		v.fade = nil
	end
	p:Stop()
	v.wire.TargetInstance = at and v.emitter or output
	if at then
		v.spot.WorldPosition = at
	end
	p.PlaybackSpeed = (s.speed or 1) * (clip[5] or 1) * (speed or 1) * (1 + (math.random() - 0.5) * (s.vary or 0.1))
	p.Volume = math.min(s.level / clip[4] * (loud or 1), 10)
	p.TimePosition = clip[2]
	p:Play()
	local length = clip[3] / p.PlaybackSpeed
	v.turn += 1
	v.free = now + length + FADE
	local turn = v.turn
	task.delay(length, function()
		if v.turn == turn then
			v.fade = TweenService:Create(p, TweenInfo.new(FADE), { Volume = 0 })
			v.fade:Play()
		end
	end)
	task.delay(length + FADE * 2, function()
		if v.turn == turn then
			p:Stop()
		end
	end)
end

function Sound.loop(name)
	local clip = C.Sounds[name][1]
	local p = Instance.new("AudioPlayer")
	p.Asset, p.Looping, p.Volume, p.Parent = "rbxassetid://" .. clip[1], true, 0, SoundService
	local wire = Instance.new("Wire")
	wire.SourceInstance, wire.TargetInstance, wire.Parent = p, output, p
	p:Play()
	return p
end

-- One loaded copy of everything, so the first gunshot is not silent.
for name, s in C.Sounds do
	for _, clip in s do
		if type(clip) == "table" and not voices[clip[1]] then
			voices[clip[1]] = {}
			if name ~= "ambience" then
				newVoice(clip[1])
			end
		end
	end
end

return Sound

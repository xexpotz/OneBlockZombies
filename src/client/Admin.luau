-- The admin panel: P, or the ADMIN button. Nobody outside Config.Admins gets either, and the server checks every request.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Rules = require(Shared:WaitForChild("Rules"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local me = Players.LocalPlayer
local xy, hex = UDim2.fromOffset, Color3.fromHex
local Admin = {}

function Admin.start(Hud, remote)
	if not table.find(C.Admins, me.UserId) then
		return
	end
	local U = Hud.ui
	U.titles.admin = "ADMIN"
	local page = U.page("admin")
	local function heading(str, x)
		U.text(page, str, 18, hex("ffc145"), { Position = xy(x, 12), Size = xy(300, 24) })
	end

	heading("SPAWN A BOSS NEAR YOU", 32)
	local bosses = {}
	for id, m in C.Mobs do
		if m.boss then
			table.insert(bosses, { id = id, title = m.title, hp = m.hp })
		end
	end
	table.sort(bosses, function(a, b)
		return a.hp < b.hp -- easiest first
	end)
	for i, b in bosses do
		local at = xy(32 + (i - 1) % 2 * 298, 48 + (i - 1) // 2 * 82)
		U.button(page, b.title, at, xy(288, 72), hex("8a3f2c"), function()
			Sound.play("click")
			remote:FireServer("admin", "boss", b.id)
			Hud.show(nil) -- so you can see it coming
		end).TextSize = 18
	end

	heading("GET SKIN COINS", 650)
	local purse = U.text(page, "", 16, hex("f5efe0"), { Position = xy(650, 48), Size = xy(270, 24) })
	local function count()
		purse.Text = "YOU HAVE " .. Rules.commas(me:GetAttribute("Coins") or 0)
	end
	me:GetAttributeChangedSignal("Coins"):Connect(count)
	count()
	for i, n in { 1000, 10000, 100000 } do
		U.button(page, "+" .. Rules.commas(n), xy(650, 86 + (i - 1) * 82), xy(270, 72), hex("1f7a37"), function()
			Sound.play("click")
			remote:FireServer("admin", "coins", n)
		end)
	end

	local open = U.button(Hud.gui, "", UDim2.new(1, -10, 0.4, 0), xy(110, 36), hex("21323c"))
	open.Name, open.AnchorPoint, open.TextSize = "AdminButton", Vector2.new(1, 0.5), 14
	local function label()
		open.Text = Hud.touch and "ADMIN" or "P   ADMIN"
	end
	Hud.laidOut.Event:Connect(label)
	label()

	-- its own context, because the game's is switched off in the lobby
	local context = Instance.new("InputContext")
	context.Name = "AdminContext"
	local toggle = Instance.new("InputAction")
	toggle.Name, toggle.Type = "AdminPanel", Enum.InputActionType.Bool
	local key = Instance.new("InputBinding")
	key.KeyCode, key.Parent = Enum.KeyCode.P, toggle
	local tap = Instance.new("InputBinding")
	tap.UIButton, tap.Parent = open, toggle
	toggle.Pressed:Connect(function()
		Hud.show(Hud.open ~= "admin" and "admin" or nil)
	end)
	toggle.Parent = context
	context.Parent = ReplicatedStorage
end

return Admin

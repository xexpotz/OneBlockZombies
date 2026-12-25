-- The skin shop: pick a gun, look at its skin, buy it with coins, put it on. The server decides every sale. Skins come from ReplicatedStorage.GunSkins.
-- In Studio (and for the place's owner) it also hands you the gun to try. The server checks that again.
local Players = game:GetService("Players")
local Cache=require(script.Parent:WaitForChild("ModelCache"))
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local C = require(Shared:WaitForChild("Config"))
local Look = require(Shared:WaitForChild("Look"))
local Rules = require(Shared:WaitForChild("Rules"))
local Skins = require(Shared:WaitForChild("GunSkins"))
local Motion = require(script.Parent:WaitForChild("GunMotion"))
local Sound = require(script.Parent:WaitForChild("Sound"))
local me = Players.LocalPlayer
local xy, hex = UDim2.fromOffset, Color3.fromHex
local Menu = { wanted = "inspect", bought = function() end }

local WHITE, GOLD, GREY = hex("f5efe0"), hex("ffc145"), hex("a9a7b0")
local PLAIN, PICKED, GREEN = hex("3a383f"), hex("6b41b8"), hex("3f7a48")
local tester = RunService:IsStudio() or game.CreatorType == Enum.CreatorType.User and me.UserId == game.CreatorId

function Menu.start(Hud, action, remote)
	local U = Hud.ui
	local make, text, button = U.make, U.text, U.button
	local mid = Enum.TextXAlignment.Center
	U.titles.skins = "SKIN SHOP"
	local page = U.page("skins")
	local gun, rig, model, choices = Skins.Guns[1], nil, nil, {}
	local look = "" -- the skin on show, yours or not. "" is the normal gun
	local sure, buying, trouble = 0, false, nil

	-- your coins, up in the title bar
	U.art.coin(page, xy(640, -62), xy(34, 34))
	local purse = text(page, "", 21, hex("2c2b31"), { Position = xy(684, -58), Size = xy(190, 26) })
	purse.UIStroke.Enabled = false
	local function count()
		purse.Text = Rules.commas(me:GetAttribute("Coins") or 0)
	end

	------------------------------------------------------------------ the gun on show

	local view = make("ViewportFrame", {
		Position = xy(246, 8),
		Size = xy(444, 356),
		BackgroundColor3 = hex("1d1b24"),
		Ambient = hex("c9c9d6"),
		LightColor = hex("ffffff"),
		LightDirection = Vector3.new(-0.5, -1, -0.7),
	}, page)
	make("UIStroke", { Color = hex("0c0b0f"), Thickness = 2, LineJoinMode = Enum.LineJoinMode.Miter }, view)
	view.CurrentCamera = make("Camera", { FieldOfView = 48, CFrame = CFrame.identity }, view)
	local status=text(page,"",15,GREY,{Position=xy(246,324),Size=xy(444,32),TextXAlignment=mid})
 status.ZIndex=5
 local revision=0
 view.ZIndex=2
 local previews={}
 local images={}
 for key,map in Cache.maps do
  local probe=Instance.new("ImageLabel")
  probe.Name="Texture_"..key
  probe.BackgroundTransparency=1
  probe.Size=UDim2.fromOffset(8,8)
  probe.Position=UDim2.fromOffset(268,24)
  probe.Image=map
  probe.ZIndex=1
  probe.Parent=page
  images[key]=probe
 end
 local cover=make("Frame",{
  Position=view.Position,Size=view.Size,BackgroundColor3=view.BackgroundColor3,
  BorderSizePixel=0,ZIndex=4,Visible=false,
 },page)
 local function prepare(id,skin,key)
  if previews[key] then return previews[key] end
  local item=Look.item(id,1,skin)
  local map=assert(Cache.maps[key],"Missing shop texture "..key)
  for _,p in item:GetChildren() do
   if p:IsA("MeshPart") then
    local coat=p:FindFirstChildOfClass("SurfaceAppearance")
    if coat then coat:Destroy() end
    p.TextureID=map
    p.Color=Color3.new(1,1,1)
   end
  end
  local pose=Motion.rig(item,id,skin,1)
  pose.zoom=2.5
  local entry={model=item,rig=pose,image=images[key]}
  previews[key]=entry
  return entry
 end
 local function showGun()
  revision+=1
  local token=revision
  local id,skin=gun,look~="" and look or nil
  local key=skin or id
  local function current() return revision==token and Hud.open=="skins" end
  if model then
   for _,part in model:GetChildren() do
    if part:IsA("BasePart") then part.CFrame=CFrame.new(0,0,50) end
   end
  end
  model,rig=nil,nil
  status.Text="LOADING PREVIEW"
  cover.Visible=true
  view:SetAttribute("Preview",nil)
  task.defer(function()
   if not current() then return end
   local source
   if skin then source=Skins.model(id,skin) else source=game.ReplicatedStorage.Guns:FindFirstChild(id) end
   if not source or not source:FindFirstChild("Body") then
    status.Text="PREVIEW UNAVAILABLE  /  SELECT AGAIN"
    return
   end
   local ok,entry=pcall(prepare,id,skin,key)
   if not ok then
    warn("Shop preview",key,entry)
    status.Text="PREVIEW UNAVAILABLE  /  SELECT AGAIN"
    return
   end
   if not current() then return end
   local r=entry.rig
   r.kind=nil
   local pose=CFrame.new(.05,-.05,-r.far*r.zoom)*CFrame.Angles(.1,1.05,0)*CFrame.new(-r.mid)
   Motion.place(r,(Motion.step(r,pose,0,0)))
   model=entry.model
   if model.Parent~=view then model.Parent=view end
   local mounted=os.clock()
   if not entry.ready or not entry.image.IsLoaded then
    task.delay(9,function()
     if current() and cover.Visible then status.Text="STILL LOADING  /  SELECT AGAIN TO RETRY" end
    end)
    local ready=false
    for attempt=1,2 do
     local fetched=Cache.ensure(source,key)
     if not current() then return end
     local limit=os.clock()+2
     while not entry.image.IsLoaded and os.clock()<limit and current() do task.wait(.05) end
     if not current() then return end
     ready=fetched and entry.image.IsLoaded
     if ready then break end
     task.wait(.25)
     if not current() then return end
    end
    if not ready then
     status.Text="PREVIEW UNAVAILABLE  /  SELECT AGAIN"
     return
    end
    -- Keep drawing the real mesh behind an opaque cover while its GPU texture settles.
    repeat RunService.RenderStepped:Wait() until os.clock()-mounted>=1.05 or not current()
    if not current() then return end
    entry.ready=true
   end
   rig=r
   status.Text=""
   cover.Visible=false
   view:SetAttribute("Preview",key)
  end)
 end
 local last=0
 RunService.RenderStepped:Connect(function()
  if Hud.open~="skins" or not rig then return end
  local now=os.clock()
  if now-last<1/35 then return end
  last=now
  local pose=CFrame.new(.05,-.05,-rig.far*rig.zoom)*CFrame.Angles(.1,1.05+math.sin(now*.6)*.12,0)*CFrame.new(-rig.mid)
  Motion.place(rig,(Motion.step(rig,pose,0,0)))
 end)

	------------------------------------------------------------------ guns on the left, skins underneath

	local rows = {}
	local strip = make("ScrollingFrame", {
		Position = xy(246, 378),
		Size = xy(444, 86),
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
	}, page)
	-- three across: no skin and four skins fit without scrolling
	make("UIGridLayout", { CellSize = xy(138, 36), CellPadding = xy(9, 7), SortOrder = Enum.SortOrder.LayoutOrder }, strip)
	make("UIPadding", { PaddingLeft = UDim.new(0, 3), PaddingTop = UDim.new(0, 3) }, strip)

	local name = text(page, "", 21, WHITE, { Position = xy(706, 8), Size = xy(226, 28), TextXAlignment = mid })
	local state = text(page, "", 14, GREY, { Position = xy(706, 38), Size = xy(226, 20), TextXAlignment = mid })

	-- the skins of a gun, cheapest first
	local function skinsOf(id)
		local list = Skins.list(id)
		table.sort(list, function(a, b)
			return (C.SkinPrices[a] or 0) < (C.SkinPrices[b] or 0)
		end)
		return list
	end

	local deal, coin
	local function priceTag(skin)
		return skin ~= "" and not Skins.owns(me, skin) and C.SkinPrices[skin] or nil
	end
	local function refresh()
		count()
		local on = Skins.on(me, gun) or ""
		name.Text = string.upper(look ~= "" and Skins.title(look) or C.Items[gun].name)
		local source = Skins.model(gun, look)
		name.TextColor3 = source and source:GetAttribute("Color") or WHITE
		local price, have = priceTag(look), me:GetAttribute("Coins") or 0
		state.TextColor3 = trouble and hex("ff6b5e") or GREY
		state.Text = trouble or look == "" and "NO SKIN" or price and "FOR YOUR " .. string.upper(C.Items[gun].name) or "YOU OWN THIS"
		coin.Visible = price ~= nil and not buying and os.clock() > sure
		if price then
			local short = price - have
			deal.Text = buying and "BUYING..." or short > 0 and "   " .. Rules.commas(price) or os.clock() < sure and "SURE? PRESS AGAIN" or "   BUY " .. Rules.commas(price)
			deal.BackgroundColor3 = short > 0 and hex("55525b") or os.clock() < sure and hex("b9782a") or GREEN
			if short > 0 and not trouble then
				state.Text = Rules.commas(short) .. " MORE COINS NEEDED"
			end
		else
			deal.Text = look == on and (look == "" and "IN USE" or "WEARING IT") or look == "" and "TAKE SKIN OFF" or "PUT IT ON"
			deal.BackgroundColor3 = look == on and PLAIN or GREEN
		end
		for id, row in rows do
			row.BackgroundColor3 = id == gun and PICKED or PLAIN
			local list, owned, tag = skinsOf(id), 0, nil
			for _, skin in list do
				local cost = priceTag(skin)
				tag = tag or cost -- the cheapest one you do not have
				owned += cost and 0 or 1
			end
			local worn = Skins.on(me, id)
			local note = worn and string.upper(Skins.title(worn)) or owned > 0 and owned .. " OF " .. #list .. " OWNED"
			row.Text = string.upper(C.Items[id].name) .. "\n<font size='13' color='#" .. (note and "8fe09a" or "ffc145") .. "'>"
				.. (note or tag and "FROM " .. Rules.commas(tag) or "") .. "</font>"
		end
		for skin, b in choices do
			b.BackgroundColor3 = skin == look and PICKED or PLAIN
			b.TextColor3 = skin == on and GOLD or WHITE
		end
	end
	local function preview(skin)
		look, sure, trouble = skin, 0, nil
		showGun()
		refresh()
	end
	deal = button(page, "", xy(706, 66), xy(226, 62), GREEN, function()
		local price = priceTag(look)
		if buying then
			return
		elseif not price then
			if look ~= (Skins.on(me, gun) or "") then
				Sound.play("click")
				remote:FireServer("skin", gun, look)
			end
		elseif (me:GetAttribute("Coins") or 0) < price then
			Sound.play("click")
			trouble = "NOT ENOUGH COINS"
			refresh()
		elseif os.clock() > sure then -- these cost a lot: ask once more
			Sound.play("click")
			sure = os.clock() + 3
			refresh()
			task.delay(3.05, refresh)
		else
			sure, buying, trouble = 0, true, nil
			remote:FireServer("buyskin", gun, look)
			refresh()
		end
	end)
	deal.TextSize = 18
	coin = U.art.coin(deal, xy(10, 17), xy(28, 28))
	function Menu.bought(t)
		buying = false
		trouble = not t.ok and t.text or nil
		if t.ok then
			Sound.play("notice")
		end
		refresh()
	end
	local function pick(id)
		gun = id
		for _, b in choices do
			b:Destroy()
		end
		choices = {}
		local list = skinsOf(id)
		look = Skins.on(me, id) or list[1] or "" -- show the skin off even when it is not yours yet
		sure, trouble = 0, nil
		for i, skin in { "", table.unpack(list) } do
			local b = button(strip, skin == "" and "NO SKIN" or string.upper(Skins.title(skin)), xy(0, 0), xy(138, 36), PLAIN, function()
				Sound.play("click")
				preview(skin)
			end)
			b.LayoutOrder, b.TextSize = i, 15
			choices[skin] = b
		end
		showGun()
		refresh()
	end
	for i, id in Skins.Guns do
		rows[id] = button(page, string.upper(C.Items[id].name), xy(32, 8 + (i - 1) * 57), xy(198, 49), PLAIN, function()
			Sound.play("click")
			pick(id)
		end)
		rows[id].TextSize, rows[id].RichText = 16, true
	end

	------------------------------------------------------------------ on the right: watch it, or try it

	local function side(label, y, color, fn)
		local b = button(page, label, xy(706, y), xy(226, 44), color, fn)
		b.TextSize = 17
		return b
	end
	side("WATCH INSPECT", 146, hex("6441ad"), function()
		if rig then Motion.inspect(rig) end
	end)
	side("WATCH RELOAD", 200, hex("6441ad"), function()
		if rig then Motion.reload(rig, C.Items[gun].reload) end
	end)
	if tester then
		local function try(what)
			Menu.wanted = what
			Hud.show(nil)
			remote:FireServer("skintest", "give", gun)
		end
		text(page, "FOR TESTING", 14, GOLD, { Position = xy(706, 262), Size = xy(226, 20), TextXAlignment = mid })
		local tests = { { "INSPECT", try, "inspect" }, { "RELOAD", try, "reload" } }
		if RunService:IsStudio() then
			table.insert(tests, { "COINS", function()
				remote:FireServer("skintest", "coins")
			end })
		end
		local w = (226 - 8 * (#tests - 1)) / #tests
		for i, t in tests do
			button(page, t[1], xy(706 + (i - 1) * (w + 8), 288), xy(w, 40), PLAIN, function()
				t[2](t[3])
			end).TextSize = 12
		end
	end
	local tip = text(page, "", 14, GREY, { Position = xy(706, 384), Size = xy(226, 80), TextXAlignment = mid, TextWrapped = true })
	local function tips()
		local kind = UserInputService.PreferredInput
		tip.Text = kind == Enum.PreferredInput.Touch and "HOLDING A GUN: PRESS LOOK TO INSPECT IT"
			or kind == Enum.PreferredInput.Gamepad and "HOLDING A GUN: PRESS X TO INSPECT IT"
			or "HOLDING A GUN: F INSPECTS, R RELOADS"
	end
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(tips)
	tips()

	U.opened.skins = function()
		pick(gun)
	end
	me.AttributeChanged:Connect(function(key)
		if Hud.open == "skins" and (key == "Coins" or string.sub(key, 1, 4) == "Own_") then
			refresh()
		elseif Hud.open == "skins" and string.sub(key, 1, 5) == "Skin_" then
			refresh()
		end
	end)

	-- in a run: K, or the button over CHARACTERS
	local open = make("TextButton", {
		Position = xy(0, -46),
		Size = xy(176, 40),
		BackgroundColor3 = hex("21323c"),
		Font = Enum.Font.Arcade,
		TextSize = 14,
		TextColor3 = hex("f6f3ff"),
		Text = "K   SKINS",
	}, Hud.strip)
	Hud.stripButton(1, open)
	local function label()
		open.Text = Hud.touch and "SKINS" or "K   SKINS"
	end
	Hud.laidOut.Event:Connect(label)
	label()
	action("Skins", { Enum.KeyCode.K }, open, function()
		Hud.show(Hud.open ~= "skins" and "skins" or nil)
	end)
end

return Menu

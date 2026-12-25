-- Draws the hero looks: bends every worn skin each frame and shows one in the CHARACTERS page.
local A={}
local Run=game:GetService("RunService")
local Skins=require(game.ReplicatedStorage.Shared:WaitForChild("HeroSkins"))
local CAST={.84,.7,1.28,1.05,1.5} -- seconds the arm stays out for abilities 1 to 5

function A.cast(who,i)
 if CAST[i] and who.Character then Skins.reach(who.Character,CAST[i]) end
end

function A.start(view)
 Run.PreSimulation:Connect(Skins.drive) -- the Animator has posed the avatar by now
 -- fetched early, so no page or player shows up empty
 task.spawn(function() game:GetService("ContentProvider"):PreloadAsync({game.ReplicatedStorage:WaitForChild("HeroModels")}) end)
 local wanted,shown
 return function(id)
  wanted=id
  task.spawn(function()
   local model=Skins.figure(id)
   if wanted~=id then model:Destroy() return end
   if shown then shown:Destroy() end
   shown=model
   model:PivotTo(CFrame.new(0,-4.65,0)*model:GetPivot())
   model.Parent=view
  end)
 end
end
return A

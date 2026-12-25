-- Original bodies remain in ServerStorage. SpecialGrades builds the new roster locally.
local PhysicsService = game:GetService("PhysicsService")
local Curses = {}
function Curses.publish()
 PhysicsService:RegisterCollisionGroup("Curses")
 PhysicsService:CollisionGroupSetCollidable("Curses","Curses",false)
end
return Curses
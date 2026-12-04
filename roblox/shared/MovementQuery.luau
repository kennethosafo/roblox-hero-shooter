local Query = {}
function Query.flat(v) return Vector3.new(v.X, 0, v.Z) end
function Query.finite(v)
 return typeof(v) == "Vector3" and v.X == v.X and v.Y == v.Y and v.Z == v.Z
  and math.abs(v.X) < 1e5 and math.abs(v.Y) < 1e5 and math.abs(v.Z) < 1e5
end
function Query.standHeight(humanoid, root, hip)
 local extra = 0
 if humanoid.RigType == Enum.HumanoidRigType.R6 then
  local leg = humanoid.Parent:FindFirstChild("Left Leg")
  extra = leg and leg.Size.Y or 2
 end
 return root.Size.Y / 2 + hip + extra
end
function Query.params(character)
 local p = RaycastParams.new()
 p.FilterType = Enum.RaycastFilterType.Exclude
 p.FilterDescendantsInstances = {character}
 p.RespectCanCollide = true
 p.IgnoreWater = true
 return p
end
function Query.clear(character, center, size)
 local p = OverlapParams.new()
 p.FilterType = Enum.RaycastFilterType.Exclude
 p.FilterDescendantsInstances = {character}
 p.RespectCanCollide = true
 for _, part in workspace:GetPartBoundsInBox(CFrame.new(center), size, p) do
  if part.CanCollide then return false end
 end
 return true
end
function Query.bodySize(root)
 return Vector3.new(math.max(1.9, root.Size.X), 4.5, math.max(1.5, root.Size.Z))
end
function Query.canStand(character, standingHip)
 local h = character:FindFirstChildOfClass("Humanoid")
 local r = character:FindFirstChild("HumanoidRootPart")
 if not h or not r then return false end
 local lift = math.max(0, standingHip - h.HipHeight)
 -- Arm-height obstacles mantle immediately; high ledges require airborne reach.
function Query.ledgeMode(character,target,config)
 local r=character.HumanoidRootPart
 local h=character:FindFirstChildOfClass("Humanoid")
 local shoulder=character:FindFirstChild("RightUpperArm")
 local shoulderY=shoulder and (r.CFrame:PointToObjectSpace(shoulder.Position).Y+shoulder.Size.Y*.35) or 1
 local feet=r.Position.Y-Query.standHeight(h,r,h.HipHeight)
 local armHeight=Query.standHeight(h,r,h.HipHeight)+shoulderY
 if target.height<=armHeight then return "Mantle" end
 local baseline=target.top.Y-target.height
 local standing=Query.standHeight(h,r,character:GetAttribute("StandingHipHeight") or h.HipHeight)
 if r.Position.Y-standing<baseline+.3 or target.top.Y>r.Position.Y+config.HangReach then return nil end
 local pos=Vector3.new(target.face.X,target.top.Y-config.HangReach,target.face.Z)-target.direction*1.25
 if not Query.clear(character,pos+Vector3.new(0,.5,0),Query.bodySize(r)) then return nil end
 return "Hang",pos
end
return Query.clear(character, r.Position + Vector3.new(0, lift + 0.5, 0), Query.bodySize(r))
end
function Query.ground(character, distance)
 local r = character:FindFirstChild("HumanoidRootPart")
 if not r then return nil end
 return workspace:Raycast(r.Position, Vector3.new(0, -distance, 0), Query.params(character))
end
return Query

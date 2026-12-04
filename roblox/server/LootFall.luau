-- Server-simulated falling loot: all visuals remain non-colliding/query-free.
-- A bounding-box bottom contact handles weapons, packs, ammo and supplies alike.
local L={};local active={};local Run=game:GetService('RunService')
function L.start(model,folder)
 local cf,size=model:GetBoundingBox();local pivot=model:GetPivot();local bottom=cf.Position.Y-size.Y*.5-pivot.Position.Y
 active[model]={Velocity=0,Bottom=bottom,Folder=folder}
end
Run.Heartbeat:Connect(function(dt)
 dt=math.min(dt,.1)
 for model,s in active do
  if not model.Parent then active[model]=nil;continue end
  local cf=model:GetPivot();s.Velocity=math.max(-150,s.Velocity-workspace.Gravity*dt)
  local fall=s.Velocity*dt
  local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Exclude
  local skip={s.Folder,workspace:FindFirstChild('EchoDecoys')}
  for _,p in game.Players:GetPlayers()do if p.Character then table.insert(skip,p.Character)end end
  query.FilterDescendantsInstances=skip
  local base=cf.Position+Vector3.new(0,s.Bottom+.15,0)
  local hit=workspace:Raycast(base,Vector3.new(0,fall-.3,0),query)
  if hit and hit.Normal.Y>.3 then
   model:PivotTo(cf+Vector3.new(0,hit.Position.Y+.06-(cf.Position.Y+s.Bottom),0));active[model]=nil;model:SetAttribute('LootSettled',true)
  else model:PivotTo(cf+Vector3.new(0,fall,0))end
  if model.Parent and model:GetPivot().Position.Y<workspace.FallenPartsDestroyHeight+10 then model:Destroy();active[model]=nil end
 end
end)
return L

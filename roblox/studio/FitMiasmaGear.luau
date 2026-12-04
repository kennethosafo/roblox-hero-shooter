-- Fit the existing prototype gear to the actual generated body centreline.
-- Generated UpperTorso's mesh origin is offset ~0.697 studs from the root/head.
local m=workspace:FindFirstChild("Miasma Prototype")
assert(m and m:FindFirstChild("PrototypeGear"),"Miasma prototype gear required")
local torso=m.UpperTorso
local root=m.HumanoidRootPart
local head=m.Head
local gear=m.PrototypeGear
local rack=gear:FindFirstChild("Chest rack")
assert(rack,"Chest rack required")
local beforeTorso=torso.CFrame
local cx=torso.CFrame:PointToObjectSpace(root.Position).X
local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={torso}
local function surface(side,y)
 local from=torso.CFrame:PointToWorldSpace(Vector3.new(cx,y,side*4))
 local hit=workspace:Raycast(from,torso.CFrame:VectorToWorldSpace(Vector3.new(0,0,-side*8)),params)
 assert(hit,"Cannot find torso surface")
 return torso.CFrame:PointToObjectSpace(hit.Position).Z
end
local front=surface(-1,-.15)
local back=surface(1,0)
local headParams=RaycastParams.new();headParams.FilterType=Enum.RaycastFilterType.Include;headParams.FilterDescendantsInstances={head}
local headHit=workspace:Raycast(head.CFrame:PointToWorldSpace(Vector3.new(0,.1,-3)),head.CFrame:VectorToWorldSpace(Vector3.new(0,0,6)),headParams)
local goggles=gear:FindFirstChild("Goggle frame")
local headDelta=Vector3.zero
if headHit and goggles then
 local faceZ=head.CFrame:PointToObjectSpace(headHit.Position).Z
 headDelta=Vector3.new(0,0,faceZ-.05-head.CFrame:PointToObjectSpace(goggles.Position).Z)
end
local rackLocal=torso.CFrame:ToObjectSpace(rack.CFrame)
local chestDelta=Vector3.new(cx,-.15,front+.08)-rackLocal.Position
local tankCentre=Vector3.zero;local tankCount=0
for _,p in gear:GetChildren() do
 if p:IsA("BasePart") and p.Name=="Back tank" then tankCentre+=torso.CFrame:PointToObjectSpace(p.Position);tankCount+=1 end
end
assert(tankCount==2,"Expected two back tanks")
tankCentre/=tankCount
local backDelta=Vector3.new(cx,0,back+.10)-tankCentre
local records={}
for _,p in gear:GetChildren() do
 if not p:IsA("BasePart") then continue end
 if p.Name=="Back mounting plate" or p.Name=="Chest mount" or p.Name=="Head strap" then p:Destroy();continue end
 local target
 for _,w in p:GetChildren() do
  if w:IsA("WeldConstraint") then target=w.Part0;w:Destroy() end
 end
 table.insert(records,{part=p,target=target})
end
-- Reposition only after disconnecting gear welds; never drag the body assembly.
for _,r in records do
 local p=r.part
 local delta
 local basis=torso
 if r.target==head then delta=headDelta;basis=head
 elseif p.Name=="Chest rack" or p.Name:find("Chest vial",1,true) or p.Name=="Vial collar" then delta=chestDelta
 elseif p.Name=="Back tank" or p.Name=="Tank collar" or p.Name=="Tank strap" then delta=backDelta end
 if delta then p.CFrame=basis.CFrame*CFrame.new(delta)*basis.CFrame:ToObjectSpace(p.CFrame) end
 local weld=Instance.new("WeldConstraint");weld.Part0=r.target or torso;weld.Part1=p;weld.Parent=p
end
local function mount(name,localPosition,size,target)
 target=target or torso
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=Color3.fromRGB(29,34,41);p.Material=Enum.Material.SmoothPlastic
 p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true;p.CFrame=target.CFrame*CFrame.new(localPosition);p.Parent=gear
 local w=Instance.new("WeldConstraint");w.Part0=target;w.Part1=p;w.Parent=p
end
mount("Back mounting plate",Vector3.new(cx,0,back-.14),Vector3.new(1.38,1.65,.12))
for _,x in {cx-.62,cx+.62} do mount("Chest mount",Vector3.new(x,-.15,front+.155),Vector3.new(.16,.38,.23)) end
for _,x in {-.58,.58} do mount("Head strap",Vector3.new(x,.1,-.16),Vector3.new(.06,.13,.92),head) end
assert((torso.Position-beforeTorso.Position).Magnitude<.001,"Body must not move while fitting")
m:SetAttribute("GearFitVersion",3)
return game.HttpService:JSONEncode({centreX=cx,frontSurface=front,backSurface=back,chestShift=tostring(chestDelta),backShift=tostring(backDelta),headShift=tostring(headDelta),bodyUnmoved=true})

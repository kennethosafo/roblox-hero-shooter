-- Adds editable reference-inspired equipment to the AI-generated R15 candidate.
-- This is a prototype, not a finalized or deformation-tested character.
local model=workspace:FindFirstChild("Miasma Prototype")
assert(model,"Generate Miasma Prototype first")
assert(not model:FindFirstChild("PrototypeGear"),"Gear exists; do not duplicate")
local head=model:FindFirstChild("Head");local torso=model:FindFirstChild("UpperTorso")
assert(head and torso,"R15 head/torso required")
local gear=Instance.new("Folder");gear.Name="PrototypeGear";gear.Parent=model
local black=Color3.fromRGB(29,34,41);local steel=Color3.fromRGB(102,113,124);local green=Color3.fromRGB(164,255,12)
local function piece(name,target,offset,size,color,shape)
 local p=Instance.new("Part");p.Name=name;p.Size=size;p.Color=color;p.Shape=shape or Enum.PartType.Block
 p.Material=color==green and Enum.Material.Neon or Enum.Material.SmoothPlastic
 p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 p.CFrame=target.CFrame*offset;p.Parent=gear
 local weld=Instance.new("WeldConstraint");weld.Part0=target;weld.Part1=p;weld.Parent=p
 return p
end
local function cylinder(name,target,pos,size,color,rotation)
 return piece(name,target,CFrame.new(pos)*rotation,size,color,Enum.PartType.Cylinder)
end
local faceRotation=CFrame.Angles(0,math.pi/2,0)
local vertical=CFrame.Angles(0,0,math.pi/2)
local front=-head.Size.Z/2-.04
piece("Goggle frame",head,CFrame.new(0,.10,front),Vector3.new(1.12,.36,.14),black)
for _,x in {-.27,.27} do
 cylinder("Lens rim",head,Vector3.new(x,.10,front-.10),Vector3.new(.08,.31,.31),steel,faceRotation)
 cylinder("Lime lens",head,Vector3.new(x,.10,front-.15),Vector3.new(.035,.245,.245),green,faceRotation)
end
piece("Respirator",head,CFrame.new(0,-.27,front-.09),Vector3.new(.73,.48,.35),black)
cylinder("Central filter rim",head,Vector3.new(0,-.27,front-.30),Vector3.new(.16,.40,.40),steel,faceRotation)
cylinder("Central filter face",head,Vector3.new(0,-.27,front-.40),Vector3.new(.06,.31,.31),black,faceRotation)
for _,x in {-.46,.46} do cylinder("Side filter",head,Vector3.new(x,-.28,front-.13),Vector3.new(.24,.24,.24),black,faceRotation) end
local chest=-torso.Size.Z/2-.08
piece("Chest rack",torso,CFrame.new(0,-.15,chest),Vector3.new(1.55,.78,.12),black)
for i=1,4 do
 local x=(i-2.5)*.35
 cylinder("Chest vial "..i,torso,Vector3.new(x,-.15,chest-.17),Vector3.new(.53,.20,.20),green,vertical)
 for _,y in {-.45,.15} do cylinder("Vial collar",torso,Vector3.new(x,y,chest-.17),Vector3.new(.14,.25,.25),steel,vertical) end
end
for _,x in {-.4,.4} do
 local back=torso.Size.Z/2+.28
 cylinder("Back tank",torso,Vector3.new(x,0,back),Vector3.new(1.55,.50,.50),green,vertical)
 for _,y in {-.7,.7} do cylinder("Tank collar",torso,Vector3.new(x,y,back),Vector3.new(.18,.58,.58),steel,vertical) end
 for _,y in {-.46,.46} do piece("Tank strap",torso,CFrame.new(x,y,back),Vector3.new(.58,.12,.60),black) end
end
model:SetAttribute("PrototypeStatus","AI-generated body plus editable prototype equipment; deformation review pending")
local root=model:FindFirstChild("HumanoidRootPart")
if root then root.Anchored=true end
model:PivotTo(CFrame.new(-15,3.2,-9)*CFrame.Angles(0,math.pi,0))
return "Miasma candidate dressed; default player avatar unchanged."

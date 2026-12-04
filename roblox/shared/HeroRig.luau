local Rig = {}
local REQUIRED = {"Head","UpperTorso","LowerTorso","LeftUpperArm","LeftLowerArm","LeftHand",
 "RightUpperArm","RightLowerArm","RightHand","LeftUpperLeg","LeftLowerLeg","LeftFoot",
 "RightUpperLeg","RightLowerLeg","RightFoot","HumanoidRootPart"}
function Rig.validate(model)
 if not model or not model:IsA("Model") then return false,"Template must be a Model" end
 local h=model:FindFirstChildOfClass("Humanoid")
 if not h or h.RigType~=Enum.HumanoidRigType.R15 then return false,"An R15 Humanoid is required" end
 for _,name in REQUIRED do
  if not model:FindFirstChild(name) or not model[name]:IsA("BasePart") then return false,"Missing R15 part: "..name end
 end
 local connections={}
 for _,j in model:GetDescendants() do
  if j:IsA("Motor6D") or j:IsA("AnimationConstraint") then
   local p0,p1=j.Part0,j.Part1
   if not p0 or not p1 or not p0:IsDescendantOf(model) or not p1:IsDescendantOf(model) then return false,"Invalid joint "..j.Name end
   connections[p1]=p0
  elseif j:IsA("LuaSourceContainer") then return false,"Hero templates must not contain scripts: "..j.Name end
 end
 for _,name in REQUIRED do
  if name=="HumanoidRootPart" then continue end
  local part=model[name];local seen={}
  while part and part~=model.HumanoidRootPart and not seen[part] do seen[part]=true;part=connections[part] end
  if part~=model.HumanoidRootPart then return false,"Part disconnected from root: "..name end
 end
 return true,"R15 joint graph valid"
end
function Rig.prepare(model,heroId,displayName)
 local ok,reason=Rig.validate(model);assert(ok,reason)
 local root=model.HumanoidRootPart
 model.PrimaryPart=root;model.Archivable=true
 local label=model:FindFirstChild("PreviewLabel");if label then label:Destroy() end
 local gear=model:FindFirstChild("PrototypeGear")
 for _,d in model:GetDescendants() do
  if d:IsA("BasePart") then
   d.Anchored=false;d.Massless=d~=root;d.CanCollide=d==root;d.CanTouch=d==root
   -- Cosmetic gear should not block movement or aim queries.
   if gear and d:IsDescendantOf(gear) then d.CanQuery=false end
  elseif d:IsA("AnimationConstraint") then d.IsKinematic=true end
 end
 -- Zero friction on the only physical collider prevents wall pressure from
 -- supporting the player in mid-air. Cosmetic limbs never provide collision.
 root.CustomPhysicalProperties=PhysicalProperties.new(.7,0,0,100,100)
 root.Transparency=1
 local h=model:FindFirstChildOfClass("Humanoid")
 h.Health=h.MaxHealth;h.DisplayName=displayName
 if not h:FindFirstChildOfClass("Animator") then Instance.new("Animator",h) end
 model:SetAttribute("HeroId",heroId);model:SetAttribute("HeroDisplayName",displayName)
 model:SetAttribute("CameraEyeHeight",math.clamp(model.Head.Position.Y-root.Position.Y+.1,1,2.5))
 return model
end
return Rig

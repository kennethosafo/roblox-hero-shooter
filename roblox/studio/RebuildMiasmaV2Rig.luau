-- Reuse the complete imported asset, preserving part origins, motors and skin data.
-- No mesh uploads, mesh resizing or edits to Blender source.
local SS=game.ServerStorage
local source=SS:WaitForChild('MiasmaV2RawRepairSource')
local original=SS.HeroCharacterBackups.Miasma_v1_template
local previous=workspace:FindFirstChild('MiasmaRepairedCandidate');if previous then previous:Destroy()end
local m=source:Clone();m.Name='MiasmaRepairedCandidate'
for _,d in m:GetDescendants()do if d:IsA('PackageLink') or d:IsA('LuaSourceContainer')then d:Destroy()end end
m:PivotTo(CFrame.identity)
local map={LowerTorso='Root',UpperTorso='Waist',Head='Neck',LeftUpperArm='LeftShoulder',LeftLowerArm='LeftElbow',LeftHand='LeftWrist',RightUpperArm='RightShoulder',RightLowerArm='RightElbow',RightHand='RightWrist',LeftUpperLeg='LeftHip',LeftLowerLeg='LeftKnee',LeftFoot='LeftAnkle',RightUpperLeg='RightHip',RightLowerLeg='RightKnee',RightFoot='RightAnkle'}
local motors,oldJoints={},{ }
for _,d in original:GetDescendants()do if d:IsA('AnimationConstraint') or d:IsA('Motor6D')then oldJoints[d.Part1.Name]=d end end
for _,d in m:GetDescendants()do if d:IsA('Motor6D') then motors[d.Part1.Name]=d;d.Name=map[d.Part1.Name] or d.Name end end
local root=m.RootPart;local oldCF=root.CFrame;root.Name='HumanoidRootPart';m.PrimaryPart=root
-- Move the physical root to the original root/hips convention without moving the skin skeleton.
local lower=m.LowerTorso;local rel=original.LowerTorso.CFrame:ToObjectSpace(original.HumanoidRootPart.CFrame)
local newCF=lower.CFrame*rel;local rootBone=root:FindFirstChild('Root');local boneWorld=rootBone and rootBone.WorldCFrame
local jointWorld=oldCF*motors.LowerTorso.C0
root.CFrame=newCF;motors.LowerTorso.C0=newCF:ToObjectSpace(jointWorld)
if rootBone then rootBone.CFrame=newCF:ToObjectSpace(boneWorld)end
root.Size=original.HumanoidRootPart.Size;root.Transparency=1
local function anchor(partName,isOld)
 local j=(isOld and oldJoints or motors)[partName];return j and j.C1 or CFrame.identity
end
for partName in map do
 local p=m[partName];local old=original[partName]
 p.Color=old.Color;p.Material=old.Material;p.TextureID=old.TextureID
 for _,d in p:GetChildren()do if d:IsA('SurfaceAppearance')then d:Destroy()end end
 local sa=old:FindFirstChildOfClass('SurfaceAppearance');if sa then sa:Clone().Parent=p end
 -- Copy non-rig sockets in the new part's local frame. Rig sockets come from the imported motors.
 for _,a in old:GetChildren()do if a:IsA('Attachment') and not a.Name:find('RigAttachment')then
  local q=a:Clone();q.CFrame=anchor(partName,false)*anchor(partName,true):Inverse()*a.CFrame;q.Parent=p
 end end
 local size=Instance.new('Vector3Value');size.Name='OriginalSize';size.Value=p.Size;size.Parent=p
end
for partName,j in motors do
 local stem=map[partName];local name=stem..'RigAttachment'
 for _,spec in {{j.Part0,j.C0},{j.Part1,j.C1}}do
  local a=spec[1]:FindFirstChild(name) or Instance.new('Attachment');a.Name=name;a.CFrame=spec[2];a.Parent=spec[1]
  local v=a:FindFirstChild('OriginalPosition') or Instance.new('Vector3Value');v.Name='OriginalPosition';v.Value=a.Position;v.Parent=a
 end
end
local gear=original.PrototypeGear:Clone()
for _,p in gear:GetDescendants()do if p:IsA('BasePart')then
 local body
 for _,w in p:GetChildren()do if w:IsA('WeldConstraint')then
  if w.Part0 and w.Part0.Parent==original then body=w.Part0 elseif w.Part1 and w.Part1.Parent==original then body=w.Part1 end
 end end
 if body and m:FindFirstChild(body.Name)then p.CFrame=m[body.Name].CFrame*anchor(body.Name,false)*anchor(body.Name,true):Inverse()*body.CFrame:ToObjectSpace(p.CFrame)end
end end
for _,w in gear:GetDescendants()do if w:IsA('WeldConstraint')then
 if w.Part0 and w.Part0.Parent==original then w.Part0=m[w.Part0.Name]end
 if w.Part1 and w.Part1.Parent==original then w.Part1=m[w.Part1.Name]end
end end
gear.Parent=m
local h=original.Humanoid:Clone();h.AutomaticScalingEnabled=false;h.Parent=m
for k,v in original:GetAttributes()do m:SetAttribute(k,v)end
m:SetAttribute('BodyVersion',3);m:SetAttribute('PrototypeStatus','Miasma v2 complete-import rig repair; original bind/part frames preserved')
for _,p in m:GetDescendants()do if p:IsA('BasePart')then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.Massless=true end end
m:PivotTo(CFrame.new(-60,3,0));m.Parent=workspace
local ok,why=require(game.ReplicatedStorage.HeroMovement.HeroRig).validate(m);assert(ok,why)
game.ChangeHistoryService:SetWaypoint('Build complete-import Miasma rig repair candidate')
local bones=0;for _,v in root:GetDescendants()do if v:IsA('Bone')then bones+=1 end end
return {valid=ok,reason=why,bones=bones,size=tostring(select(2,m:GetBoundingBox()))}

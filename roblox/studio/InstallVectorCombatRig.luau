-- Install the complete generated rig with its own bind frames; archive all variants.
local SS=game.ServerStorage;local Rig=require(game.ReplicatedStorage.HeroMovement.HeroRig)
local source=assert(workspace:FindFirstChild('VectorCombatRigCandidate'),'Missing auto-setup result')
source.Name='VectorCombatRigSource';source:SetAttribute('SourceMeshAssetId',132568123150669);source.Parent=SS.GeneratedHeroSources
local c=source:Clone();c.Name='Vector'
for _,v in c:GetDescendants()do if v:IsA('LuaSourceContainer')or v:IsA('PackageLink')then v:Destroy()end end
local root=c:FindFirstChild('HumanoidRootPart')or c:FindFirstChild('RootPart');assert(root);root.Name='HumanoidRootPart';c.PrimaryPart=root
local h=assert(c:FindFirstChildOfClass('Humanoid'));h.AutomaticScalingEnabled=false
local low,high=math.huge,-math.huge
for _,v in c:GetDescendants()do if v:IsA('MeshPart')then
 for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local p=v.CFrame*Vector3.new(v.Size.X*x/2,v.Size.Y*y/2,v.Size.Z*z/2);low=math.min(low,p.Y);high=math.max(high,p.Y)end end end
end end
assert(high-low>1);c:ScaleTo(c:GetScale()*6.5/(high-low))
local names={LowerTorso='Root',UpperTorso='Waist',Head='Neck',LeftUpperArm='LeftShoulder',LeftLowerArm='LeftElbow',LeftHand='LeftWrist',RightUpperArm='RightShoulder',RightLowerArm='RightElbow',RightHand='RightWrist',LeftUpperLeg='LeftHip',LeftLowerLeg='LeftKnee',LeftFoot='LeftAnkle',RightUpperLeg='RightHip',RightLowerLeg='RightKnee',RightFoot='RightAnkle'}
local joints={}
for _,v in c:GetDescendants()do
 if(v:IsA('Motor6D')or v:IsA('AnimationConstraint'))and v.Part0 and v.Part1 and names[v.Part1.Name]then
  local j=v;if v:IsA('AnimationConstraint')then j=Instance.new('Motor6D');j.Part0=v.Part0;j.Part1=v.Part1;j.C0=v.C0;j.C1=v.C1;j.Parent=v.Parent;v:Destroy()end
  j.Name=names[j.Part1.Name];joints[j.Name]=j
  for _,pair in {{j.Part0,j.C0},{j.Part1,j.C1}}do local a=pair[1]:FindFirstChild(j.Name..'RigAttachment')or Instance.new('Attachment');a.Name=j.Name..'RigAttachment';a.CFrame=pair[2];a.Parent=pair[1]end
 end
 if v:IsA('BallSocketConstraint')then v.Enabled=false end
end
for _,side in {'Left','Right'}do
 local hand=c[side..'Hand'];if not hand:FindFirstChild(side..'GripAttachment')then local a=Instance.new('Attachment');a.Name=side..'GripAttachment';a.CFrame=CFrame.new(0,-hand.Size.Y*.15,0)*CFrame.Angles(-math.pi/2,0,0);a.Parent=hand end
end
local j=assert(joints.Root);local socket=root.CFrame*j.C0;local boneFrames={}
for _,v in root:GetDescendants()do if v:IsA('Bone')then boneFrames[v]=v.WorldCFrame end end
root.CFrame=CFrame.new(c.LowerTorso.Position+Vector3.new(0,.8,0))*root.CFrame.Rotation;j.C0=root.CFrame:ToObjectSpace(socket)
for bone,cf in boneFrames do if not bone.Parent:IsA('Bone')then bone.CFrame=root.CFrame:ToObjectSpace(cf)end end
root.RootRigAttachment.CFrame=j.C0;root.PivotOffset=CFrame.identity;root.Size=Vector3.new(2,2,1)
local sole=math.huge
for _,side in {'Left','Right'}do local f=c[side..'Foot'];for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do sole=math.min(sole,(f.CFrame*Vector3.new(f.Size.X*x/2,f.Size.Y*y/2,f.Size.Z*z/2)).Y)end end end end
h.HipHeight=math.max(.5,root.Position.Y-sole-1)
local armor=c:FindFirstChild('torso_geom');if armor then
 local w=Instance.new('WeldConstraint');w.Name='CombatTorsoArmorHold';w.Part0=c.UpperTorso;w.Part1=armor;w.Parent=armor
end
Rig.prepare(c,'Vector','Vector');c:SetAttribute('BodyGripOffset',Vector3.new(.22,-.40,-.88));c:SetAttribute('BodyAimOffset',Vector3.new(.22,-.26,-.90));c:SetAttribute('WorldWeaponScale',.80);c:SetAttribute('BodyVersion',3);c:SetAttribute('RigCandidate',true);c:SetAttribute('AbilitiesReady',true);c:SetAttribute('StandingHipHeight',h.HipHeight);c:SetAttribute('SourceMeshAssetId',132568123150669);c:SetAttribute('CombatRedesign',true)
c:PivotTo(CFrame.new(0,h.HipHeight+1,0));local valid,reason=Rig.validate(c);assert(valid,reason)
local backup=SS.HeroCharacterBackups
for _,folder in {SS.HeroCharacters,SS.HeroRigCandidates}do
 local old=folder:FindFirstChild('Vector');if old then old.Name='Vector_DomesticRejected_'..folder.Name..'_'..os.time();old.Parent=backup end
 local copy=c:Clone();copy.Parent=folder
end
local group=workspace.NewHeroCandidates;local old=group:FindFirstChild('Vector Candidate');if old then old.Name='Vector_DomesticPreviewRejected_'..os.time();old.Parent=backup end
local preview=c:Clone();preview.Name='Vector Candidate';preview:PivotTo(CFrame.new(69,h.HipHeight+1.03,12));for _,v in preview:GetDescendants()do if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false;v.CanQuery=false;v.CanTouch=false end end;preview.Parent=group
local static=workspace:FindFirstChild('VectorCombatSource');if static then static.Parent=SS.GeneratedHeroSources end
local lengths={};for _,side in {'Left','Right'}do local s,e,w=joints[side..'Shoulder'],joints[side..'Elbow'],joints[side..'Wrist'];lengths[side]=(s.C1:Inverse()*e.C0).Position.Magnitude+(e.C1:Inverse()*w.C0).Position.Magnitude end
c:Destroy();return {Valid=valid,Reason=reason,HipHeight=h.HipHeight,ArmReach=lengths,SourceMesh=132568123150669}

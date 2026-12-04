-- Run in Edit only after inspecting the three complete generated R15 models.
-- Native source Models must be named '<id> Rig Candidate' in Workspace.
local SS=game.ServerStorage
local Rig=require(game.ReplicatedStorage.HeroMovement.HeroRig)
local raw=SS:FindFirstChild('GeneratedHeroSources')or Instance.new('Folder');raw.Name='GeneratedHeroSources';raw.Parent=SS
local candidates=SS:FindFirstChild('HeroRigCandidates')or Instance.new('Folder');candidates.Name='HeroRigCandidates';candidates.Parent=SS
local showcase=workspace:FindFirstChild('NewHeroCandidates')or Instance.new('Folder');showcase.Name='NewHeroCandidates';showcase.Parent=workspace
local names={LowerTorso='Root',UpperTorso='Waist',Head='Neck',LeftUpperArm='LeftShoulder',LeftLowerArm='LeftElbow',LeftHand='LeftWrist',RightUpperArm='RightShoulder',RightLowerArm='RightElbow',RightHand='RightWrist',LeftUpperLeg='LeftHip',LeftLowerLeg='LeftKnee',LeftFoot='LeftAnkle',RightUpperLeg='RightHip',RightLowerLeg='RightKnee',RightFoot='RightAnkle'}
local results={}
for index,id in {'Vanguard','Echo','Vector'}do
 local source=workspace:FindFirstChild(id..' Rig Candidate')or raw:FindFirstChild(id)
 if not source then results[id]={Pending=true};continue end
 if source.Parent~=raw then source.Name=id;source.Parent=raw end
 if candidates:FindFirstChild(id)then results[id]={AlreadyPrepared=true};continue end
 local c=source:Clone();c.Name=id
 for _,v in c:GetDescendants()do if v:IsA('LuaSourceContainer')or v:IsA('PackageLink')then v:Destroy()end end
 local root=c:FindFirstChild('HumanoidRootPart')or c:FindFirstChild('RootPart');assert(root,id..' missing root');root.Name='HumanoidRootPart';c.PrimaryPart=root
 local h=c:FindFirstChildOfClass('Humanoid');assert(h,id..' missing Humanoid');h.AutomaticScalingEnabled=false
 local height=c:GetExtentsSize().Y;assert(height>1 and height<30,id..' implausible size')
 c:ScaleTo(c:GetScale()*6/height)
 local joints={}
 for _,v in c:GetDescendants()do
  if (v:IsA('Motor6D')or v:IsA('AnimationConstraint'))and v.Part0 and v.Part1 and names[v.Part1.Name]then
   local j=v
   if v:IsA('AnimationConstraint')then
    j=Instance.new('Motor6D');j.Part0=v.Part0;j.Part1=v.Part1;j.C0=v.C0;j.C1=v.C1;j.Parent=v.Parent;v:Destroy()
   end
   j.Name=names[j.Part1.Name];joints[j.Name]=j
   for _,pair in {{j.Part0,j.C0},{j.Part1,j.C1}}do
    local a=pair[1]:FindFirstChild(j.Name..'RigAttachment')or Instance.new('Attachment');a.Name=j.Name..'RigAttachment';a.CFrame=pair[2];a.Parent=pair[1]
   end
  end
 end
 for _,side in {'Left','Right'}do
  local hand=c:FindFirstChild(side..'Hand');assert(hand,id..' missing hand')
  if not hand:FindFirstChild(side..'GripAttachment')then
   local a=Instance.new('Attachment');a.Name=side..'GripAttachment';a.CFrame=CFrame.new(0,-hand.Size.Y*.15,0)*CFrame.Angles(-math.pi/2,0,0);a.Parent=hand
  end
 end
 -- Native generation can leave the physical root above the body. Recenter it
 -- without moving any visible part, skin bind frame, or joint world socket.
 local rootJoint=joints.Root;assert(rootJoint,id..' missing pelvis joint')
 local socket=root.CFrame*rootJoint.C0
 local boneFrames={};for _,v in root:GetDescendants()do if v:IsA('Bone')then boneFrames[v]=v.WorldCFrame end end
 local lower=c.LowerTorso
 root.CFrame=CFrame.new(lower.Position+Vector3.new(0,.80,0))*root.CFrame.Rotation
 rootJoint.C0=root.CFrame:ToObjectSpace(socket)
 for bone,cf in boneFrames do if not bone.Parent:IsA('Bone')then bone.CFrame=root.CFrame:ToObjectSpace(cf)end end
 for _,v in c:GetDescendants()do if v:IsA('BallSocketConstraint')then v.Enabled=false end end
 local rootSocket=root:FindFirstChild('RootRigAttachment');if rootSocket then rootSocket.CFrame=rootJoint.C0 end
 root.PivotOffset=CFrame.identity
 root.Size=Vector3.new(2,2,1)
 local sole=math.huge
 for _,side in {'Left','Right'}do
  local foot=c[side..'Foot'];for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do sole=math.min(sole,(foot.CFrame*Vector3.new(foot.Size.X*x/2,foot.Size.Y*y/2,foot.Size.Z*z/2)).Y)end end end
 end
 h.HipHeight=math.max(.5,root.Position.Y-sole-root.Size.Y*.5)
 Rig.prepare(c,id,id);c:SetAttribute('BodyGripOffset',Vector3.new(.22,-.40,-.88));c:SetAttribute('BodyAimOffset',Vector3.new(.22,-.26,-.90));c:SetAttribute('WorldWeaponScale',.80);c:SetAttribute('BodyVersion',3);c:SetAttribute('RigCandidate',true);c:SetAttribute('AbilitiesReady',false);c:SetAttribute('StandingHipHeight',h.HipHeight)
 c:PivotTo(CFrame.new(0,h.HipHeight+1,0));c.Parent=candidates
 local ok,why=Rig.validate(c);assert(ok,id..': '..why)
 local preview=c:Clone();preview.Name=id..' Candidate';preview:PivotTo(CFrame.new(55+(index-1)*7,h.HipHeight+1.03,12))
 for _,v in preview:GetDescendants()do if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false end end
 preview.Parent=showcase
 local limbs={}
 for _,side in {'Left','Right'}do
  local a,b,w=joints[side..'Shoulder'],joints[side..'Elbow'],joints[side..'Wrist']
  limbs[side]=(a.C1:Inverse()*b.C0).Position.Magnitude+(b.C1:Inverse()*w.C0).Position.Magnitude
 end
 results[id]={Valid=ok,Reason=why,Height=c:GetExtentsSize().Y,HipHeight=h.HipHeight,Arms=limbs}
end
return results

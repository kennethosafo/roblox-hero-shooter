-- Template-style first person: two rigid arm ends, no cloned body, hand meshes,
-- fingers, skinning or elbow solver. Item contacts drive the whole presentation.
local Players=game:GetService('Players');local Run=game:GetService('RunService')
local RS=game:GetService('ReplicatedStorage');local player=Players.LocalPlayer
local Styles=require(RS:WaitForChild('HeroMovement'):WaitForChild('HeroArmStyles'))
local model,character,root,style;local arms={};local phase=0;local motion=0
local function part(name,size,color,parent)
 local p=Instance.new('Part');p.Name=name;p.Size=size;p.Color=color;p.Material=Enum.Material.SmoothPlastic
 p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CastShadow=false
 p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=parent;return p
end
local function clear()
 if model then model:Destroy()end;model=nil;root=nil;table.clear(arms)
end
local function bind(c)
 clear();character=c;phase=0;motion=0;style=Styles.get(c:GetAttribute('HeroId'))
 model=Instance.new('Model');model.Name='HeroFirstPersonArms';model:SetAttribute('RigKind','TemplateArms');model:SetAttribute('HeroStyle',c:GetAttribute('HeroId')or'Default')
 root=part('Root',Vector3.new(.1,.1,.1),Color3.new(),model);root.Anchored=true;root.Transparency=1;model.PrimaryPart=root
 local controller=Instance.new('AnimationController');controller.Parent=model;Instance.new('Animator',controller)
 for _,side in {'Left','Right'}do
  local arm=part(side..'Arm',Vector3.new(style.Width,style.Width,style.Length),style.EndColor,model)
  local joint=Instance.new('Motor6D');joint.Name=side..'ArmJoint';joint.Part0=root;joint.Part1=arm
  -- Front tip lies on the joint origin; the long sleeve continues behind it.
  joint.C1=CFrame.new(0,0,-style.Length/2);joint.Parent=arm
  local length=style.Length-style.AccentAt
  local sleeve=part(side..'Sleeve',Vector3.new(style.Width+.002,style.Width+.002,length),style.SleeveColor,model)
  local stripe=part(side..'Stripe',Vector3.new(style.Width+.006,style.Width+.006,.055),style.AccentColor,model)
  sleeve.Anchored=true;stripe.Anchored=true
  arms[side]={Part=arm,Joint=joint,Sleeve=sleeve,Stripe=stripe,SleeveOffset=CFrame.new(0,0,style.AccentAt/2),StripeOffset=CFrame.new(0,0,style.AccentAt-style.Length/2)}
 end
 model.Parent=workspace.CurrentCamera
end
player.CharacterAdded:Connect(bind)
if player.Character then bind(player.Character)end
local function renderArm(side,contact,back,alpha,camera)
 local a=arms[side];local visible=typeof(contact)=='CFrame' and alpha<1
 for _,p in {a.Part,a.Sleeve,a.Stripe}do p.Transparency=visible and alpha or 1 end
 if not visible then return end
 local tip=contact.Position
 local delta=tip-back
 if delta.Magnitude<.01 then return end
 local forward=delta.Unit
 local up=camera.CFrame.UpVector-forward*camera.CFrame.UpVector:Dot(forward)
 if up.Magnitude<.01 then up=camera.CFrame.RightVector end
 local frame=CFrame.lookAt(tip,tip+forward,up.Unit)
 a.Joint.C0=root.CFrame:ToObjectSpace(frame);a.Joint.Transform=CFrame.identity
 -- Explicit cosmetic evaluation after the weapon update avoids a simulation-frame
 -- delay during reloads. Motors retain the canonical rig for authored animation.
 a.Part.CFrame=frame*a.Joint.C1:Inverse()
 a.Sleeve.CFrame=a.Part.CFrame*a.SleeveOffset
 a.Stripe.CFrame=a.Part.CFrame*a.StripeOffset
 a.Part:SetAttribute('ContactError',(a.Part.CFrame:PointToWorldSpace(Vector3.new(0,0,-style.Length/2))-tip).Magnitude)
end
Run:BindToRenderStep('HeroFPSArms',Enum.RenderPriority.Camera.Value+4,function(dt)
 local c=player.Character;local camera=workspace.CurrentCamera
 if not c or not camera then clear();return end
 if c~=character or not model then bind(c)end
 if model:GetAttribute('HeroStyle')~=(c:GetAttribute('HeroId')or'Default')then bind(c)end
 local h=c:FindFirstChildOfClass('Humanoid');local body=c:FindFirstChild('HumanoidRootPart')
 local visible=h and h.Health>0 and c:GetAttribute('InputCaptured') and not c:GetAttribute('InspectRig') and not player:GetAttribute('InventoryOpen')
 model.Parent=visible and camera or nil
 if not visible or not body then return end
 root.CFrame=camera.CFrame
 local speed=Vector3.new(body.AssemblyLinearVelocity.X,0,body.AssemblyLinearVelocity.Z).Magnitude
 local moving=h.FloorMaterial~=Enum.Material.Air and math.clamp(speed/18,0,1)or 0
 motion+=(moving-motion)*(1-math.exp(-math.min(dt,.1)*9));phase=c:GetAttribute('LocalGaitPhase')or(phase+math.min(dt,.1)*speed*.4)
 local state=c:GetAttribute('LocalMovementState')or c:GetAttribute('MovementState')
 local item=c:GetAttribute('HandActionActive');local gun=c:GetAttribute('WeaponEquippedLocal')
 local alpha=c:GetAttribute('WeaponScopeActive')and 1 or (item and 0 or c:GetAttribute('WeaponOcclusion')or 0)
 for _,side in {'Left','Right'}do
  local sign=side=='Right'and 1 or -1
  local contact=c:GetAttribute((item and 'HandAction' or 'Weapon')..side..'Grip')
  if not item and not gun then contact=nil end
  local back=camera.CFrame:PointToWorldSpace(Vector3.new(sign*.85,-1.65,.65))
  if state=='Zipline' then
   -- Right arm remains cable-relative as the camera turns.
   contact=side=='Right' and CFrame.new(body.CFrame:PointToWorldSpace(Vector3.new(0,2.4,-.65)))or nil
   back=camera.CFrame:PointToWorldSpace(Vector3.new(sign*.7,-1.8,.4))
  elseif typeof(contact)~='CFrame' and not item then
   -- Always move through a continuous arc below the lower frame. No stride
   -- visibility threshold: the camera naturally crops the sleeve in/out.
   local stride=.5-.5*math.sin(phase)*sign
   if not gun then
    local run=c:GetAttribute('LocalGaitRun')or 0
    local lift=(.35+stride*(.55+run*.12))*motion
    contact=camera.CFrame*CFrame.new(sign*(.58+math.cos(phase)*.035*motion),-1.65+lift,-1.15-stride*.10*motion)
   end
  end
  local ability=c:GetAttribute('AbilityLeftGrip');if side=='Left'and c:GetAttribute('HeroId')=='Vanguard'and typeof(ability)=='CFrame'then contact=ability;alpha=0 end
  if side=='Left'and c:GetAttribute('HeroId')=='Vector'and c:GetAttribute('GrappleAnchor')then
   local grip=c:GetAttribute('VectorLeftGrip');if typeof(grip)=='CFrame'then contact=grip;alpha=0 end
  end
  renderArm(side,contact,back,alpha,camera)
 end
end)

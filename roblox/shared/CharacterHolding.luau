-- Shared full-body holding, evaluated by every observer after locomotion.
local H={};local Pose=require(script.Parent.WeaponPose);local Handling=require(script.Parent.WeaponHandling)
local Hands=require(script.Parent.WeaponHandPose);local Visual=require(script.Parent.SupplyVisual);local Config=require(script.Parent.SurvivalConfig)
local Profiles=require(script.Parent.HoldingPoses)
local WorldLocomotion=require(game.ReplicatedStorage.HeroMovement.WorldLocomotion)
H.Profiles=Profiles
local caches=setmetatable({},{__mode='k'})
local saved=setmetatable({},{__mode='k'})
function H.restore()for j,t in saved do if j.Parent then j.Transform=t end;saved[j]=nil end end
function H.item(c)return c:GetAttribute('UsingSupply') or (c:GetAttribute('FragEquipped') and 'FragGrenade')end
function H.itemHeight(id)return Profiles[id].Height end
function H.contacts(base,id,t,scale,firstPerson)
 local profile=Profiles[id];scale=scale or 1
 local function scaled(cf)return base*CFrame.new(cf.Position*scale)*cf.Rotation end
 local left=profile.Left and scaled(profile.Left) or nil
 local right=scaled(firstPerson and profile.FPRight or profile.Right)
 if Config.Items[id].Kind=='Shield' then
  right*=CFrame.Angles(0,math.sin(t*4)*.13,0)
 elseif id~='FragGrenade' then
  right*=CFrame.new(0,0,math.sin(t*5)*.035*scale)*CFrame.Angles(math.sin(t*5)*.06,0,0)
 end
 return left,right
end
function H.itemFrame(c,id)
 local torso=c.UpperTorso;local r,l=torso.RightShoulderRigAttachment,torso.LeftShoulderRigAttachment
 local centre=(r.Position+l.Position)/2
 local ends=c:GetAttribute('SupplyEnds') or 0;local duration=Config.Items[id].Duration or 1
 local t=id=='FragGrenade' and 0 or math.max(0,workspace:GetServerTimeNow()-(ends-duration))
 local bob=id=='FragGrenade' and 0 or math.sin(t*4)*.012
 return torso.CFrame*CFrame.new(centre+Vector3.new(0,bob,0))*Profiles[id].Offset,t
end

function H.syncItem(c)
 local id=c:GetAttribute('MovementState')~='Zipline' and H.item(c) or nil;local existing=c:FindFirstChild('HeldActionItem')
 if existing and existing:GetAttribute('SupplyId')~=id then existing:Destroy();existing=nil end
 if id and not existing then
  existing=Visual.build(id);existing.Name='HeldActionItem';existing:ScaleTo(existing:GetScale()*H.itemHeight(id)/select(2,existing:GetBoundingBox()).Y)
  local root=existing.PrimaryPart;local base=H.itemFrame(c,id);existing:PivotTo(base)
  for _,v in existing:GetDescendants() do if v:IsA('BasePart') then v.Anchored=false;v.Massless=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;if v~=root then local w=Instance.new('WeldConstraint');w.Part0=root;w.Part1=v;w.Parent=v end end end
  local w=Instance.new('Motor6D');w.Name='ActionItemHold';w.Part0=c.UpperTorso;w.Part1=root;w.C0=c.UpperTorso.CFrame:ToObjectSpace(base);w.Parent=root;existing.Parent=c
 end
 return existing
end
function H.apply(c)
 local h=c:FindFirstChildOfClass('Humanoid');local body=c:FindFirstChild('HumanoidRootPart');local torso=c:FindFirstChild('UpperTorso')
 if not h or h.Health<=0 or not body or not torso or not c:FindFirstChild('LeftHand') or not c:FindFirstChild('RightHand') then return end
 local gun=c:FindFirstChild('EquippedWeapon');local item=H.item(c);local zip=c:GetAttribute('MovementState')=='Zipline'
 local ability=c:GetAttribute('HeroId')=='Vanguard'and(c:GetAttribute('VanguardAim')=='Smoke'or workspace:GetServerTimeNow()-(c:GetAttribute('VanguardSmokeFiredAt')or -100)<.25)
 local vectorAbility=c:GetAttribute('HeroId')=='Vector'and c:GetAttribute('GrappleAnchor')~=nil
 local holding=(gun~=nil or item~=nil or ability or vectorAbility) and not zip
 if game:GetService('RunService'):IsClient() then Hands.set(c,not zip and (item and {Right=true,Left=false} or gun~=nil) or false) end
 if zip then return end
 local joints=caches[c]
 if not joints then joints={};for _,j in c:GetDescendants() do if j:IsA('Motor6D') or j:IsA('AnimationConstraint') then if not j:IsDescendantOf(gun or script) then joints[j.Name]=j end end end;caches[c]=joints end
 local speed=Vector3.new(body.AssemblyLinearVelocity.X,0,body.AssemblyLinearVelocity.Z).Magnitude
 local phase=c:GetAttribute("LocalGaitPhase") or workspace:GetServerTimeNow()*7
 local function relax(side)
  for _,suffix in {'Shoulder','Elbow','Wrist'}do local j=joints[side..suffix];if j and saved[j]==nil then saved[j]=j.Transform end end
  if not ((c:GetAttribute('BodyVersion')or 0)>=3 and WorldLocomotion.freeArm(c,joints,side))then Pose.relax(joints,side,c.UpperTorso.CFrame,phase,speed,c:GetAttribute('LocalGaitRun') or 0)end
 end
 if not holding then
  local state=c:GetAttribute('MovementState');if state~='Crouch' then relax('Left');relax('Right')end
  return
 end
 local left,right
 if item then
  local base,t=H.itemFrame(c,item);left,right=H.contacts(base,item,t)
  local prop=c:FindFirstChild('HeldActionItem');local w=prop and prop.PrimaryPart:FindFirstChild('ActionItemHold');if w then w.C0=c.UpperTorso.CFrame:ToObjectSpace(base) end
 elseif gun and gun.PrimaryPart then
  -- Blade the chest so the support hand reaches the handguard; the neck turns back
  -- so the head keeps facing the target. Restored every frame like the arm joints.
  for name,angle in {Waist=Handling.Blade,Neck=-Handling.Blade*.8} do
   local j=joints[name];if j then if saved[j]==nil then saved[j]=j.Transform end;j.Transform=saved[j]*CFrame.Angles(0,angle,0) end
  end
  right=Handling.bodyGrip(c,-Handling.Blade)
  local root=gun.PrimaryPart;local goal=right*root.GripPoint.CFrame:Inverse()
  local support=root:FindFirstChild('LeftGripPoint') or root:FindFirstChild('WorldSupportPoint') or root.SupportPoint
  left=goal*support.CFrame
  if not root:FindFirstChild('LeftGripPoint') and root:GetAttribute('SupportStyle')=='Underbarrel' then left*=CFrame.Angles(0,0,math.pi/2) end
 end
 if ability then
  local pos=torso.CFrame:PointToWorldSpace(Vector3.new(-.65,.35,-1.05));local d=c:GetAttribute('VanguardAimDirection')or body.CFrame.LookVector;left=CFrame.lookAt(pos,pos+d)
  if not right then relax('Right');right=nil end
 end
 if vectorAbility then
  local shoulder=joints.LeftShoulder;local origin=shoulder and(shoulder.Part0.CFrame*shoulder.C0).Position or torso.Position
  local direction=(c:GetAttribute('GrappleAnchor')-origin).Unit
  local pos=origin+direction*1.65+torso.CFrame.RightVector*-.12
  left=CFrame.lookAt(pos,pos+direction);if not right then relax('Right')end
 end
 if not right and not left then return end
 if not left then relax('Left')end
 for side,contact in {Left=left,Right=right} do
  if not contact then continue end
  local hand=Handling.handFrame(c[side..'Hand'],contact)
  local shoulder=joints[side..'Shoulder'];if not shoulder then continue end
  local frame=shoulder.Part0.CFrame*shoulder.C0
  -- Rifle: right elbow out and down, left elbow tucked under the handguard (v2 pose test).
  local rifle=gun~=nil and item==nil
  local pole=c.UpperTorso.CFrame:VectorToWorldSpace(Vector3.new(side=='Right' and (rifle and .7 or .5) or (rifle and -.12 or -.5),-1,rifle and -.15 or -.25))
  for _,suffix in {'Shoulder','Elbow','Wrist'}do local j=joints[side..suffix];if j and saved[j]==nil then saved[j]=j.Transform end end
  Pose.arm(joints,side,hand.Position,hand.Rotation,frame:VectorToObjectSpace(pole),item and Profiles[item].Twist or .40)
 end
end
return H

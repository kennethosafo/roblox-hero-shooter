-- Edit-only pose/contact checks on copies; never changes a source template.
local SS=game.ServerStorage;local F=game.ReplicatedStorage.HeroWeapons
local W=require(game.ReplicatedStorage.HeroMovement.WorldLocomotion)
local H=require(F.CharacterHolding);local Handling=require(F.WeaponHandling);local Visual=require(F.WeaponVisual)
local folder=workspace:FindFirstChild('NewHeroPoseReview')or Instance.new('Folder');folder.Name='NewHeroPoseReview';folder.Parent=workspace
local results={}
for i,id in {'Vanguard','Echo','Vector'}do
 local template=SS.HeroRigCandidates:FindFirstChild(id);if not template then continue end
 local c=template:Clone();c.Name=id..' Rifle Pose';c:PivotTo(CFrame.new(55+(i-1)*7,template.Humanoid.HipHeight+1.03,25));c.Parent=folder
 local map,ordered,byName={},{},{}
 for _,v in c:GetDescendants()do
  if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false
  elseif v:IsA('Motor6D')then map[v.Part1]=v;byName[v.Name]=v end
 end
 local function traverse(p)for child,j in map do if j.Part0==p then table.insert(ordered,j);traverse(child)end end end;traverse(c.HumanoidRootPart)
 local function fk()for _,j in ordered do j.Part1.CFrame=j.Part0.CFrame*j.C0*j.Transform*j.C1:Inverse()end end
 local t;for _=1,30 do t=W.step(c,Vector3.new(0,0,-18),'Walk',true,1/60,c.Humanoid.HipHeight)end
 for n,v in t do byName[n].Transform=v end;fk()
 local out={Guns={},Finite=true};local existing
 for _,gunId in require(F.WeaponConfig).Order do
  H.restore();if existing then existing:Destroy()end
  local gun=Visual.build(gunId,{});gun.Name='EquippedWeapon';gun:ScaleTo(gun:GetScale()*(c:GetAttribute('WorldWeaponScale')or .85));gun.Parent=c;existing=gun
  for _,v in gun:GetDescendants()do if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false end end
  for _=1,3 do H.restore();H.apply(c);fk();local grip=c.RightHand.CFrame*Handling.contact(c.RightHand);gun:PivotTo(grip*gun.PrimaryPart.GripPoint.CFrame:Inverse())end
  local expected=Handling.bodyGrip(c,-Handling.Blade)
  local right=c.RightHand.CFrame*Handling.contact(c.RightHand)
  local root=gun.PrimaryPart;local marker=root:FindFirstChild('LeftGripPoint')or root:FindFirstChild('WorldSupportPoint')or root.SupportPoint
  local wanted=expected*root.GripPoint.CFrame:Inverse()*marker.CFrame
  local left=c.LeftHand.CFrame*Handling.contact(c.LeftHand)
  out.Guns[gunId]={RightError=(right.Position-expected.Position).Magnitude,LeftError=(left.Position-wanted.Position).Magnitude}
  for _,j in ordered do for _,n in {j.Transform:GetComponents()}do if n~=n or math.abs(n)==math.huge then out.Finite=false end end end
 end
 -- Leave a representative rifle pose for front/side visual review.
 if existing then existing:Destroy()end
 local gun=Visual.build('AR_O',{});gun.Name='EquippedWeapon';gun:ScaleTo(gun:GetScale()*(c:GetAttribute('WorldWeaponScale')or .85));gun.Parent=c
 for _,v in gun:GetDescendants()do if v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false end end
 for _=1,3 do H.restore();H.apply(c);fk();gun:PivotTo((c.RightHand.CFrame*Handling.contact(c.RightHand))*gun.PrimaryPart.GripPoint.CFrame:Inverse())end
 results[id]=out
end
return results

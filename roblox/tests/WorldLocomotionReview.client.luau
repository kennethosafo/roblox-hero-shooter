-- Play-only review fixture; NOT mapped into the game. Install into PlayerScripts.
local p=game.Players.LocalPlayer;local source=p.Character;source.Archivable=true
local W=require(game.ReplicatedStorage.HeroMovement.WorldLocomotion)
local group=Instance.new('Folder');group.Name='WorldMotionReview';group.Parent=workspace
local base=source.HumanoidRootPart.Position+Vector3.new(0,0,-14)
local pad=Instance.new('Part');pad.Size=Vector3.new(24,.3,16);pad.Anchored=true;pad.Color=Color3.fromRGB(64,72,80);pad.Position=base-Vector3.new(0,3.6,0);pad.Parent=group
local models={}
local function fk(d)
 for _,j in d.Joints do j.Part1.CFrame=j.Part0.CFrame*j.C0*j.Transform*j.C1:Inverse()end
 for _,w in d.Welds do w.B.CFrame=w.A.CFrame*w.Offset end
end
for i,name in {'Walk','Sprint','Slide'}do
 local c=source:Clone();c.Name=name..'Review';c.Parent=group
 for _,v in c:GetDescendants()do
  if v:IsA('LuaSourceContainer')or v:IsA('Animator')then v:Destroy()
  elseif v:IsA('BasePart')then v.Anchored=true;v.CanCollide=false;v.CanQuery=false;v.LocalTransparencyModifier=0 end
 end
 c.Humanoid.PlatformStand=true;c.Humanoid.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
 c:PivotTo(CFrame.new(base+Vector3.new((i-2)*6,name=='Slide'and -1.6 or 0,0)))
 local joints={};local welds={};local map={}
 for _,v in c:GetDescendants()do
  if v:IsA('Motor6D')then map[v.Part1]=v
  elseif v:IsA('WeldConstraint')and v.Part0 and v.Part1 then table.insert(welds,{A=v.Part0,B=v.Part1,Offset=v.Part0.CFrame:ToObjectSpace(v.Part1.CFrame)})end
 end
 local function traverse(part)
  for child,j in map do if j.Part0==part then table.insert(joints,j);traverse(child)end end
 end
 traverse(c.HumanoidRootPart)
 local byName={};for _,j in joints do byName[j.Name]=j end
 table.insert(models,{Character=c,Joints=joints,ByName=byName,Welds=welds,State=name})
end
workspace:SetAttribute('WorldReviewCamera','Side');workspace:SetAttribute('WorldReviewIndex',2)
game.RunService:BindToRenderStep('WorldMotionReview',Enum.RenderPriority.Last.Value+100,function(dt)
 local index=workspace:GetAttribute('WorldReviewIndex')or 2
 for i,d in models do
  local c=d.Character
  local t=W.step(c,Vector3.new(0,0,d.State=='Sprint'and -28 or -18),d.State,true,workspace:GetAttribute('WorldReviewFrozen')and 0 or dt,d.State=='Slide'and .85 or 2.45)
  for n,v in t do if d.ByName[n]then d.ByName[n].Transform=v end end
  fk(d);W.freeArm(c,d.ByName,'Left');W.freeArm(c,d.ByName,'Right');fk(d)
  for _,v in c:GetDescendants()do if v:IsA('BasePart')then v.LocalTransparencyModifier=i==index and 0 or 1 end end
 end
 local camera=workspace.CurrentCamera;camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=48
 local mode=workspace:GetAttribute('WorldReviewCamera')
 local target=models[index].Character.HumanoidRootPart.Position+Vector3.new(0,-.35,0)
 local offset=mode=='Side'and Vector3.new(12,1,0)or mode=='Left'and Vector3.new(-12,1,0)or mode=='Rear'and Vector3.new(0,1,12)or Vector3.new(0,1,-12)
 camera.CFrame=CFrame.lookAt(target+offset,target)
 for _,g in p.PlayerGui:GetChildren()do if g:IsA('ScreenGui')then g.Enabled=false end end
end)

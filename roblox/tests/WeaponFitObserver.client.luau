-- Play-only rendered-model observer; real State and native inputs drive production code.
local p=game.Players.LocalPlayer;local f=game.ReplicatedStorage.HeroWeapons
local H=require(f.WeaponHandling);local C=require(f.WeaponConfig)
local event=f:WaitForChild('WeaponFitQA');local current;local renderedReload
-- Sample after the production arms and late reload-contact presentation.
game:GetService('RunService'):BindToRenderStep('FitReloadRenderSample',Enum.RenderPriority.Camera.Value+6,function()
 if not renderedReload then return end
 local cam=workspace.CurrentCamera;local m=cam:FindFirstChild('HeroFirstPersonWeapon');local a=cam:FindFirstChild('HeroFirstPersonArms')
 if m and a then
  local hand=(a.RightHand.CFrame*H.contact(a.RightHand)).Position
  renderedReload.maxRenderedRightError=math.max(renderedReload.maxRenderedRightError,(hand-m.PrimaryPart.GripPoint.WorldPosition).Magnitude)
 end
end)
f.State.OnClientEvent:Connect(function(d)if d.Slots then current=d end end)
local function model()return workspace.CurrentCamera:FindFirstChild('HeroFirstPersonWeapon')end
local function frameSnapshot(m)
 local rows={}
 for _,part in m:GetDescendants() do if part:IsA('BasePart') and part.Name~='ReloadSupply' then rows[part:GetFullName():sub(#m:GetFullName()+2)]=m.PrimaryPart.CFrame:ToObjectSpace(part.CFrame) end end
 return rows
end
local function measure(row)
 local cam=workspace.CurrentCamera;local m=model();local c=p.Character;local arms=cam:FindFirstChild('HeroFirstPersonArms')
 assert(m and m:GetAttribute('WeaponId')==row.id,'Correct visible weapon required')
 row.captured=c:GetAttribute('InputCaptured');row.scopeHidden=c:GetAttribute('WeaponScopeActive')==true
 local sight=cam:WorldToViewportPoint(m.PrimaryPart.AimPoint.WorldPosition)
 row.sightPixels=(Vector2.new(sight.X,sight.Y)-cam.ViewportSize/2).Magnitude
 row.top=-math.huge;row.nearDepth=math.huge
 for _,part in m:GetDescendants() do if part:IsA('BasePart') and (part:GetAttribute('RestTransparency') or part.Transparency)<.99 then
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local q=cam.CFrame:PointToObjectSpace(part.CFrame*Vector3.new(x*part.Size.X/2,y*part.Size.Y/2,z*part.Size.Z/2))
   row.nearDepth=math.min(row.nearDepth,-q.Z);row.top=math.max(row.top,q.Y/math.max(.01,-q.Z))
  end end end
 end end
 row.maxGripError=0;row.handsVisible=arms~=nil
 if arms then for _,side in {'Right','Left'} do
  local target=c:GetAttribute('Weapon'..side..'Grip');local hand=arms[side..'Hand']
  if target then row.maxGripError=math.max(row.maxGripError,((hand.CFrame*H.contact(hand)).Position-target.Position).Magnitude) end
  row.handsVisible=row.handsVisible and hand.Transparency<.01 and arms[side..'LowerArm'].Transparency<.01 and arms[side..'UpperArm'].Transparency==1
 end end
 return row
end
local function request(case)
 local start=os.clock();repeat task.wait(.03) until p.Character:GetAttribute('InputCaptured') or os.clock()-start>10
 assert(p.Character:GetAttribute('InputCaptured'),'Viewport focus lost')
 local row={id=case.id,optic=case.optic or 'Iron',mode=case.mode}
 if case.mode~='Reload' then task.wait(.65);return measure(row) end
 local m=assert(model());local before=frameSnapshot(m)
 local ready=os.clock();repeat task.wait(.02) until (current and current.Reloading) or os.clock()-ready>4
 assert(current and current.Reloading,'Reload did not start')
 local duration=current.ReloadDuration;row.duration=duration;row.maxRenderedRightError=0;renderedReload=row;row.maxPartTravel=0;row.maxHandTravel=0;row.propSeen=false
 local baseHand=m.PrimaryPart.CFrame:PointToObjectSpace(p.Character:GetAttribute('WeaponLeftGrip').Position)
 repeat
  task.wait(.02)
  for _,part in m:GetDescendants() do if part:IsA('BasePart') and part.Name~='ReloadSupply' then
   local localCF=m.PrimaryPart.CFrame:ToObjectSpace(part.CFrame);local old=before[part:GetFullName():sub(#m:GetFullName()+2)]
   row.maxPartTravel=math.max(row.maxPartTravel,(old.Position-localCF.Position).Magnitude)
  end end
  local hand=m.PrimaryPart.CFrame:PointToObjectSpace(p.Character:GetAttribute('WeaponLeftGrip').Position)
  row.maxHandTravel=math.max(row.maxHandTravel,(hand-baseHand).Magnitude)
  local prop=m:FindFirstChild('ReloadSupply');row.propSeen=row.propSeen or (prop and prop.Transparency==0)
 until not current.Reloading or os.clock()-ready>duration+4
 assert(not current.Reloading,'Reload failed to complete');renderedReload=nil;task.wait(.35)
 row.maxRestDrift=0
 for _,part in m:GetDescendants() do if part:IsA('BasePart') and part.Name~='ReloadSupply' then local now=m.PrimaryPart.CFrame:ToObjectSpace(part.CFrame);local old=before[part:GetFullName():sub(#m:GetFullName()+2)];row.maxRestDrift=math.max(row.maxRestDrift,(old.Position-now.Position).Magnitude) end end
 row.magazine=current.Slots[current.Active].Magazine
 return measure(row)
end
event.OnClientEvent:Connect(function(case)
 local ok,row=xpcall(function()return request(case)end,debug.traceback)
 event:FireServer(case.sequence,{ok=ok,result=row})
end)

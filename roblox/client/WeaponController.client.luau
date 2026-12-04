local Players=game:GetService('Players')
local UIS=game:GetService('UserInputService')
local GuiService=game:GetService('GuiService')
local RunService=game:GetService('RunService')
local Debris=game:GetService('Debris')
local player=Players.LocalPlayer
local folder=game.ReplicatedStorage:WaitForChild('HeroWeapons')
local Config=require(folder.WeaponConfig)
local Visual=require(folder.WeaponVisual)
local Effects=require(folder.WeaponEffects)
local Pose=require(folder.WeaponPose)
local Handling=require(folder.WeaponHandling)
local HandPose=require(folder.WeaponHandPose)
local Presentation=require(folder.WeaponPresentation)
local Scope=require(folder.WeaponScope)
local Firing=require(folder.WeaponFiring)
local predictedGun=nil
local state={Slots={false,false},Active=1,Ammo={Light=0,Heavy=0,Energy=0,Shells=0}}
local holding,aiming=false,false
local nextShot=0;local recoil=0;local recoilYaw=0;local shotIndex=0
local phase,blend,equipBlend=0,0,0
local obstruction,lastAimSent=0,nil
local model,signature,reloadProp
local magParts,boltParts={},{}
local messageUntil,hitUntil,hitDamage=0,0,0
local reloadClick=false
local reloadAudioPhase=0
local xPressedAt,xHoldHandled=nil,false
local function active()return not state.Holstered and state.Slots[state.Active] or nil end
local function captured()
 local c=player.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 return c and h and h.Health>0 and c:GetAttribute('InputCaptured')==true and not player:GetAttribute('InventoryOpen') and not c:GetAttribute('FragEquipped') and not c:GetAttribute('UsingSupply') and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox()
end
local function stats(gun)
 local def=table.clone(Config.Weapons[gun.Id]);local tuning=folder.Tuning:FindFirstChild(gun.Id)
 if tuning then for _,key in {'Damage','RPM','Magazine','Reload','Range','Spread','Recoil'} do local n=tuning:GetAttribute(key);if type(n)=='number' and n==n and n>0 and n<10000 then def[key]=n end end end
 return def
end
local function modifiers(gun)
 local result={Spread=1,Recoil=1,Zoom=1,Quiet=false}
 for _,id in gun.Attachments do local a=Config.Attachments[id];if not Config.canAttach(gun.Id,id) then continue end;if a.Slot~='Optic' then result.Spread*=a.Spread end;result.Recoil*=a.Recoil;result.Quiet=result.Quiet or a.Quiet==true;if a.Slot=='Optic' then result.Zoom=a.Zoom end end
 return result
end
local gui=Instance.new('ScreenGui');gui.Name='HeroWeaponHUD';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.Parent=player:WaitForChild('PlayerGui')
local panel=Instance.new('TextLabel');panel.Name='Inventory';panel.AnchorPoint=Vector2.new(1,1);panel.Position=UDim2.new(1,-24,1,-22);panel.Size=UDim2.fromOffset(450,152);panel.BackgroundColor3=Color3.fromRGB(15,22,30);panel.BackgroundTransparency=.22;panel.TextColor3=Color3.fromRGB(234,244,251);panel.Font=Enum.Font.GothamMedium;panel.TextSize=14;panel.TextXAlignment=Enum.TextXAlignment.Left;panel.TextYAlignment=Enum.TextYAlignment.Center;panel.Parent=gui
local padding=Instance.new('UIPadding');padding.PaddingLeft=UDim.new(0,14);padding.Parent=panel
local notice=Instance.new('TextLabel');notice.Name='Notice';notice.AnchorPoint=Vector2.new(.5,0);notice.Position=UDim2.fromScale(.5,.23);notice.Size=UDim2.fromOffset(650,40);notice.BackgroundTransparency=1;notice.TextColor3=Color3.fromRGB(255,222,151);notice.Font=Enum.Font.GothamBold;notice.TextSize=18;notice.Parent=gui
local hit=Instance.new('TextLabel');hit.Name='HitFeedback';hit.AnchorPoint=Vector2.new(.5,.5);hit.Position=UDim2.fromScale(.5,.47);hit.Size=UDim2.fromOffset(130,35);hit.BackgroundTransparency=1;hit.TextColor3=Color3.fromRGB(255,221,137);hit.Font=Enum.Font.GothamBold;hit.TextSize=21;hit.Parent=gui
panel.Visible=false;panel.ZIndex=30;notice.ZIndex=30;hit.ZIndex=31
local magnified=Scope.gui(gui)
local hipCross={}
for i=1,4 do local p=Instance.new('Frame');p.Name='HipSpread_'..i;p.AnchorPoint=Vector2.new(.5,.5);p.BorderSizePixel=0;p.BackgroundColor3=Color3.fromRGB(220,235,240);p.BackgroundTransparency=.25;p.Size=UDim2.fromOffset(i<=2 and 7 or 2,i<=2 and 2 or 7);p.Parent=gui;hipCross[i]=p end
local reticle=Instance.new('Frame');reticle.Name='OpticReticle';reticle.AnchorPoint=Vector2.new(.5,.5);reticle.Position=UDim2.fromScale(.5,.5);reticle.Size=UDim2.fromOffset(1,1);reticle.BackgroundTransparency=1;reticle.Visible=false;reticle.Parent=gui
local dot=Instance.new('Frame');dot.Name='Dot';dot.AnchorPoint=Vector2.new(.5,.5);dot.Size=UDim2.fromOffset(3,3);dot.BackgroundColor3=Color3.fromRGB(255,72,66);dot.BorderSizePixel=0;dot.Parent=reticle
local circle=Instance.new('UICorner');circle.CornerRadius=UDim.new(1,0);circle.Parent=dot
local scopeMarks={}
for i=1,4 do local tick=Instance.new('Frame');tick.BorderSizePixel=0;tick.BackgroundColor3=Color3.fromRGB(245,184,97);tick.AnchorPoint=Vector2.new(.5,.5);tick.Position=UDim2.fromOffset(0,i*11);tick.Size=UDim2.fromOffset(12-i*2,1);tick.Parent=reticle;scopeMarks[i]=tick end
local function updateHUD()
 local lines={}
 for slot=1,2 do local gun=state.Slots[slot];local def=gun and stats(gun)
  table.insert(lines,(slot==state.Active and '> ' or '   ')..slot..': '..(gun and (gun.Id..'  '..(def.UsesReserve and 'ENERGY FEED' or (gun.Magazine..'/'..def.Magazine))..'  '..def.Ammo) or 'EMPTY'))
 end
 local gun=active();local names={}
 if gun then for _,slot in {'Optic','Muzzle','Grip'} do local id=gun.Attachments[slot];if id then table.insert(names,Config.Attachments[id].Name) end end end
 table.insert(lines,state.Holstered and 'STOWED · tap X or 1/2 to draw' or state.Reloading and 'RELOADING...' or (#names>0 and table.concat(names,' | ') or 'Base weapon'))
 if gun then
  local def=stats(gun)
  if def.Heat then table.insert(lines,string.format('HEAT %d%% · %s',math.floor((gun.Heat or 0)*100+.5),gun.Overheated and 'OVERHEATED · release to cool' or 'no magazine reload'))
  elseif def.Charge then table.insert(lines,string.format('CHARGE %d%% · accelerating bursts',math.floor((gun.Charge or 0)*100+.5)))
  elseif def.Dual then table.insert(lines,'AKIMBO · alternating hands · combined 30-round magazine') end
 end
 table.insert(lines,string.format('Light %d   Heavy %d   Energy %d   Shells %d',state.Ammo.Light or 0,state.Ammo.Heavy or 0,state.Ammo.Energy or 0,state.Ammo.Shells or 0))
 table.insert(lines,'F loot | X switch · hold X stow | 1/2 draw | R reload | RMB aim')
 panel.Text=table.concat(lines,'\n')
end
local function clearModel()
 predictedGun=nil
 if model then model:Destroy() end;model=nil;signature=nil;reloadProp=nil;table.clear(magParts);table.clear(boltParts)
end
local function rebuild()
 local gun=active();local key=gun and gun.Uid..':'..(gun.Attachments.Optic or '')..':'..(gun.Attachments.Muzzle or '')..':'..(gun.Attachments.Grip or '')
 if key==signature then return end
 clearModel();lastAimSent=nil;nextShot=os.clock()+Config.SwitchDelay;equipBlend=0;blend=0
 if gun then
  predictedGun={NextShot=nextShot,Heat=gun.Heat or 0,Charge=gun.Charge or 0,Overheated=gun.Overheated,Hand=gun.Hand or 0,LastFired=os.clock(),ThermalAt=os.clock()}
  model=Visual.build(gun.Id,gun.Attachments)
  if model then
   model.Name='HeroFirstPersonWeapon';model:ScaleTo(model:GetScale()*.65);model.Parent=workspace.CurrentCamera;signature=key
   for _,p in model:GetDescendants() do if p:IsA('BasePart') then
    local name=p.Name:lower();local item={Part=p,Local=model.PrimaryPart.CFrame:ToObjectSpace(p.CFrame),Transparency=p.Transparency}
    if name:find('_mag',1,true) then table.insert(magParts,item)
    elseif name:find('_bolt',1,true) then table.insert(boltParts,item) end
   end end
   reloadProp=Instance.new('Part');reloadProp.Name='ReloadSupply';reloadProp.Size=Vector3.new(.10,.22,.13)
   reloadProp.Color=Config.Ammo[Config.Weapons[gun.Id].Ammo].Color;reloadProp.Material=Enum.Material.Metal
   reloadProp.Anchored=true;reloadProp.CanCollide=false;reloadProp.CanTouch=false;reloadProp.CanQuery=false;reloadProp.Transparency=1;reloadProp:SetAttribute('RestTransparency',1);reloadProp.Parent=model
  end
 end
end
folder.State.OnClientEvent:Connect(function(data)
 if data.Message then notice.Text=data.Message;messageUntil=os.clock()+2;return end
 if data.Reloading and not state.Reloading then reloadClick=false;reloadAudioPhase=0 end
 if state.Reloading and not data.Reloading and model then
  for _,items in {magParts,boltParts} do for _,item in items do
   if item.Part.Parent then item.Part.CFrame=model.PrimaryPart.CFrame*item.Local;item.Part.Transparency=item.Transparency end
  end end
 end
 state=data;rebuild()
 local gun=active()
 if gun and predictedGun then
  predictedGun.Heat=gun.Heat or 0;predictedGun.Charge=gun.Charge or 0
  if gun.Overheated then predictedGun.Overheated=true end
  if state.Reloading then Firing.cancel(predictedGun,stats(gun),os.clock()) end
 end
 updateHUD()
end)
local function fire()
 local gun=active();local now=os.clock();local c=player.Character
 if not gun or not captured() or state.Reloading or now<nextShot then return end
 local movement=c:GetAttribute('LocalMovementState');if movement=='Zipline' or obstruction>.08 then return end
 local def=stats(gun)
 if not predictedGun or not Firing.ready(predictedGun,def,now) then return end
 if (def.UsesReserve and (state.Ammo[def.Ammo] or 0)<=0) or (not def.UsesReserve and gun.Magazine<=0) then
  Firing.cancel(predictedGun,def,now);notice.Text='Find '..def.Ammo..' ammo'..(def.UsesReserve and '' or ', then press R');messageUntil=now+1;return end
 local interval,hand=Firing.commit(predictedGun,def,now);nextShot=predictedGun.NextShot
 local camera=workspace.CurrentCamera
 c:SetAttribute('WeaponSprintBlockUntilLocal',now+math.max(Config.SprintFireRecovery,interval+.03))
 folder.Action:FireServer('Fire',{Uid=gun.Uid,Origin=camera.CFrame.Position,Direction=camera.CFrame.LookVector,Aiming=aiming,AimBlend=blend})
 local mods=modifiers(gun);shotIndex+=1
 recoil=math.min(recoil+def.Recoil*mods.Recoil,5)
 recoilYaw+=math.sin(shotIndex*2.4)*def.Recoil*mods.Recoil*.18
 Effects.muzzle(hand=='Left' and model:FindFirstChild('AkimboLeft') or model,def,mods.Quiet)
end
UIS.InputBegan:Connect(function(input,processed)
 if processed or not captured() then return end
 if input.UserInputType==Enum.UserInputType.MouseButton1 then holding=true;fire()
 elseif input.UserInputType==Enum.UserInputType.MouseButton2 then aiming=true
 elseif input.KeyCode==Enum.KeyCode.R then folder.Action:FireServer('Reload')
 elseif input.KeyCode==Enum.KeyCode.One then folder.Action:FireServer('Switch',1)
 elseif input.KeyCode==Enum.KeyCode.Two then folder.Action:FireServer('Switch',2)
 elseif input.KeyCode==Enum.KeyCode.X then xPressedAt=os.clock();xHoldHandled=false end
end)
UIS.InputEnded:Connect(function(input)
 if input.KeyCode==Enum.KeyCode.X and xPressedAt then
  if not xHoldHandled and captured() then
   if os.clock()-xPressedAt>=Config.HolsterHoldDuration then folder.Action:FireServer('Stow')
   else local slot=state.Holstered and state.Active or (state.Active==1 and 2 or 1);folder.Action:FireServer('Switch',slot) end
  end
  xPressedAt=nil;xHoldHandled=false
 end
 if input.UserInputType==Enum.UserInputType.MouseButton1 then holding=false end
 if input.UserInputType==Enum.UserInputType.MouseButton2 then aiming=false end
end)
UIS.WindowFocusReleased:Connect(function()holding=false;aiming=false;xPressedAt=nil;xHoldHandled=false end)
GuiService.MenuOpened:Connect(function()holding=false;aiming=false;xPressedAt=nil;xHoldHandled=false end)
player.CharacterAdded:Connect(function()clearModel();holding=false;aiming=false;xPressedAt=nil;xHoldHandled=false;recoil=0;recoilYaw=0;folder.Action:FireServer('Sync')end)
folder.Shot.OnClientEvent:Connect(function(data)
 local from=data.From
 if data.Player==player and model then from=Visual.muzzle(model,data.Hand) or from else Effects.remoteShot(data) end
 local impacts=data.Pellets or {data}
 for _,pellet in impacts do
  Effects.tracer(from,pellet.To,data)
  Effects.impact(pellet)
 end
 if data.Player==player and data.Blocked then notice.Text="MUZZLE BLOCKED";messageUntil=os.clock()+.65 end
 if data.Player==player and data.Damage>0 then hitUntil=os.clock()+.3;hitDamage=data.Damage end
end)
-- Full-body holding is applied once, after locomotion, by CharacterHolding.
RunService:BindToRenderStep('HeroWeaponRender',Enum.RenderPriority.Camera.Value+3,function(dt)
 local c=player.Character;local camera=workspace.CurrentCamera;local gun=active()
 if not c or not camera then return end
 local usable=captured();local movement=c:GetAttribute('LocalMovementState');local visible=usable and movement~='Zipline' and not c:GetAttribute('InspectRig')
 if (not usable or movement=='Zipline') and predictedGun and gun and (predictedGun.BurstIndex or 0)>0 then Firing.cancel(predictedGun,stats(gun),os.clock()) end
 if not usable then holding=false;aiming=false;xPressedAt=nil;xHoldHandled=false else aiming=UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
 if usable and xPressedAt and not xHoldHandled and os.clock()-xPressedAt>=Config.HolsterHoldDuration then xHoldHandled=true;holding=false;folder.Action:FireServer('Stow') end
 local canAim=aiming and visible and gun and not state.Reloading and obstruction<.08
 if (not not canAim)~=lastAimSent then lastAimSent=not not canAim;folder.Action:FireServer('Aim',lastAimSent) end
 local mods=gun and modifiers(gun);local zoom=mods and mods.Zoom or 1
 local fov=math.deg(2*math.atan(math.tan(math.rad(Config.BaseAimFOV/2))/zoom))
 c:SetAttribute('WeaponAimFOV',canAim and fov or nil)
 c:SetAttribute('WeaponEquippedLocal',gun~=nil and gun~=false)
 blend+=( (canAim and 1 or 0)-blend)*(1-math.exp(-dt*17))
 local optic=gun and gun.Attachments.Optic and Config.Attachments[gun.Attachments.Optic]
 local tube=optic and optic.Tube==true
 local scoped=magnified:update(camera,visible and tube and not state.Reloading,blend,zoom,c)
 c:SetAttribute('WeaponScopeActive',scoped)
 equipBlend=math.min(1,equipBlend+dt/Config.SwitchDelay)
 recoil*=math.exp(-dt*9);recoilYaw*=math.exp(-dt*12)
 c:SetAttribute('WeaponRecoilPitch',visible and recoil*.6 or 0);c:SetAttribute('WeaponRecoilYaw',visible and recoilYaw or 0)
 phase+=dt*9
 if model then
  model.Parent=visible and camera or nil
  local root=model.PrimaryPart;local grip=root.GripPoint;local aim=root.AimPoint
  local offset=Handling.HipOffset
  if movement=='Sprint' then offset+=Vector3.new(.12,-.25,.1) end
  offset+=Vector3.new(.15*(1-equipBlend),-.3*(1-equipBlend),.25*(1-equipBlend))
  local reloadProgress=0
  if state.Reloading then reloadProgress=math.clamp(1-(state.ReloadEnds-workspace:GetServerTimeNow())/(state.ReloadDuration or stats(gun).Reload),0,1) end
  local reloadPose=state.Reloading and math.sin(math.pi*reloadProgress) or 0
  local reloadPhase=Presentation.reload(state.Reloading and reloadProgress or 0,stats(gun).ReloadKind,state.ReloadRounds)
  offset+=Vector3.new(.04,-.04,.04)*reloadPose
  local body=c:FindFirstChild('HumanoidRootPart');local speed=body and Vector3.new(body.AssemblyLinearVelocity.X,0,body.AssemblyLinearVelocity.Z).Magnitude or 0
  local bob=math.sin(phase)*math.min(speed/27,1)*.014*(1-blend)*(gun.Attachments.Grip and .7 or 1)
  local extra=CFrame.new(offset-Handling.HipOffset+Vector3.new(0,bob,0))*reloadPhase.Gun*CFrame.Angles(math.rad(recoil),0,0)
  local markers=Handling.markers(root)
  local target=Handling.frame(camera.CFrame,markers,blend,extra)
  local required,wall=Handling.obstruction(camera.CFrame,target,markers,Handling.params(c,camera))
  obstruction+=(required-obstruction)*(1-math.exp(-dt*(required>obstruction and 35 or 12)))
  local lowered=camera.CFrame*CFrame.new(Handling.HipOffset+Vector3.new(.05,-.4,.15))*CFrame.Angles(math.rad(-65),0,math.rad(20))*grip.CFrame:Inverse()
  target=target:Lerp(lowered,math.clamp(obstruction*2,0,1))
  model:PivotTo(target)
  local fade=(scoped or (wall and (state.Reloading or not Handling.clearOfPlane(model,wall.Position,wall.Normal)))) and 1 or 0
  for _,part in model:GetDescendants() do if part:IsA('BasePart') then
   if part:GetAttribute('RestTransparency')==nil then part:SetAttribute('RestTransparency',part.Transparency) end
   part.Transparency=math.max(part:GetAttribute('RestTransparency'),fade)
  end end
  c:SetAttribute('WeaponOcclusion',fade);c:SetAttribute('WeaponObstruction',obstruction)
  if obstruction>.08 then notice.Text='WEAPON LOWERED · OBSTRUCTION';messageUntil=os.clock()+.15 end
  local dual=root:FindFirstChild('LeftGripPoint')
  local left=dual and dual.WorldCFrame or Handling.supportFrame(root)
  local reloadContact=nil
  for _,item in magParts do
   item.Part.CFrame=root.CFrame*CFrame.new(0,-reloadPhase.Drop*.55,reloadPhase.Drop*.08)*item.Local*CFrame.Angles(0,0,math.rad(-8*reloadPhase.Drop))
   item.Part.Transparency=(state.Reloading and reloadPhase.Hide) and 1 or math.max(item.Transparency,fade)
   -- Multiple magazines are supported without a last-part-wins hand target.
   if not reloadContact then reloadContact=Presentation.magazineContact(item.Part) end
  end
  if state.Reloading and not dual then
   local contact=reloadContact
   if not contact then
    local feed=root.GripPoint.Position+Vector3.new(-.20,.12,-.28)
    contact=CFrame.new(root.CFrame:PointToWorldSpace(feed+Vector3.new(-.12*reloadPhase.Drop,-.65*reloadPhase.Drop,.1*reloadPhase.Bolt)))*left.Rotation
   end
   left=left:Lerp(contact,reloadPhase.Grab)
  end
  if reloadProp then reloadProp.CFrame=left*CFrame.new(.015,.02,-.04);reloadProp.Transparency=(state.Reloading and reloadPhase.Prop and fade==0) and 0 or 1 end
  for _,item in boltParts do local travel=state.Reloading and reloadProgress>.82 and math.sin((reloadProgress-.82)/.18*math.pi)*.08 or 0;item.Part.CFrame=root.CFrame*item.Local*CFrame.new(0,0,travel) end
  if state.Reloading then local target=reloadProgress>.82 and 3 or reloadProgress>.48 and 2 or reloadProgress>.08 and 1 or 0;if target>reloadAudioPhase then reloadAudioPhase=target;Effects.reload(root,target,stats(gun).ReloadKind)end end
  c:SetAttribute('WeaponRightGrip',visible and grip.WorldCFrame or nil)
  c:SetAttribute('WeaponLeftGrip',visible and left or nil)
 else c:SetAttribute('WeaponRightGrip',nil);c:SetAttribute('WeaponLeftGrip',nil);c:SetAttribute('WeaponOcclusion',0);obstruction=0 end
 if gun and predictedGun then
  -- Bounded catch-up preserves rapid SMG cadence on a slower render frame.
  for _=1,3 do
   if (holding and (stats(gun).Automatic or stats(gun).Burst)) or (stats(gun).Burst and (predictedGun.BurstIndex or 0)>0) then fire() else break end
  end
 end
 local spread=gun and stats(gun).Spread*(mods and mods.Spread or 1) or 1
 local radius=8+spread*6+recoil*3
 for i,p in hipCross do p.Visible=visible and gun~=false and gun~=nil and blend<.2;local dx=i==1 and -radius or (i==2 and radius or 0);local dy=i==3 and -radius or (i==4 and radius or 0);p.Position=UDim2.new(.5,dx,.5,dy) end
 reticle.Visible=not not (visible and gun and (gun.Attachments.Optic or stats(gun).Dual) and not tube and blend>.98 and obstruction<.08)
 for _,mark in scopeMarks do mark.Visible=zoom>=2 and not tube end
 if os.clock()>messageUntil then notice.Text='' end
 hit.Text=os.clock()<hitUntil and ('× '..tostring(math.floor(hitDamage))) or ''
end)
-- Weapon and magazine poses own the camera action. Template arms consume their
-- contacts on the next render priority; there is no hand-to-weapon feedback loop.
updateHUD();folder.Action:FireServer('Sync')

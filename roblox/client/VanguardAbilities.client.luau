-- Vanguard input/aim and cosmetic effects. No client damage or accepted positions.
local Players=game:GetService('Players');local UIS=game:GetService('UserInputService');local Run=game:GetService('RunService');local Gui=game:GetService('GuiService');local Tween=game:GetService('TweenService');local Debris=game:GetService('Debris')
local p=Players.LocalPlayer;local F=game.ReplicatedStorage:WaitForChild('HeroAbilities');local C=require(F.VanguardConfig);local B=require(F.VanguardTrajectory);local Visual=require(F.VanguardVisual);local Smoke=require(F.VanguardSmoke)
local world=workspace:WaitForChild('VanguardAbilities');local preview=require(game.ReplicatedStorage.HeroWeapons.ThrowPreview).new('VanguardAimPreview')
local held;local launcher;local recoilUntil=0;local lastAim=0;local footprint={};local warnings={};local reloading=false
game.ReplicatedStorage.HeroWeapons.State.OnClientEvent:Connect(function(data)if data.Reloading~=nil then reloading=data.Reloading end end)
local function allowed()
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 return not reloading and c and c:GetAttribute('HeroId')=='Vanguard'and h and h.Health>0 and c:GetAttribute('InputCaptured')and not c:GetAttribute('UsingSupply')and not c:GetAttribute('FragEquipped')and c:GetAttribute('MovementState')~='Zipline'and not p:GetAttribute('InventoryOpen')and not Gui.MenuIsOpen and not UIS:GetFocusedTextBox()
end
local function send(action)F.VanguardAction:FireServer(action,{Direction=workspace.CurrentCamera.CFrame.LookVector})end
local function clear(keepLauncher)
 held=nil;preview:hide();if not keepLauncher then if launcher then launcher:Destroy();launcher=nil end;recoilUntil=0
 if p.Character then p.Character:SetAttribute('AbilityLeftGrip',nil)end end
 for _,v in footprint do v.Transparency=1 end
end
local function cancel()if held then send('Cancel')end;clear()end
UIS.InputBegan:Connect(function(input,processed)
 if processed or held or not allowed()then return end
 local c=p.Character
 if input.KeyCode==Enum.KeyCode.Q and(c:GetAttribute('SmokeCharges')or 0)>0 then held='Smoke';send('AimSmoke')
 elseif input.KeyCode==Enum.KeyCode.Z and workspace:GetServerTimeNow()>=(c:GetAttribute('VanguardUltimateAt')or math.huge)then held='Ultimate';send('AimUltimate')end
end)
UIS.InputEnded:Connect(function(input)
 if not held then return end
 local released=input.KeyCode==Enum.KeyCode.Q and held=='Smoke'or input.KeyCode==Enum.KeyCode.Z and held=='Ultimate'
 if not released then return end
 local kind=held
 if allowed()then
  send(kind)
  if kind=='Smoke'then recoilUntil=os.clock()+.25;clear(true)else clear()end
 else send('Cancel');clear()end
end)
UIS.WindowFocusReleased:Connect(cancel);Gui.MenuOpened:Connect(cancel);p.CharacterAdded:Connect(function()clear()end)
local function query()
 local r=RaycastParams.new();r.FilterType=Enum.RaycastFilterType.Exclude;r.FilterDescendantsInstances={p.Character,world,workspace.CurrentCamera,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities')};return r
end
local function dot(name,pos,parent)
 local x=Instance.new('Part');x.Name=name;x.Size=Vector3.new(.5,.05,.5);x.Anchored=true;x.CanCollide=false;x.CanQuery=false;x.CanTouch=false;x.Material=Enum.Material.Neon;x.Color=Color3.fromRGB(247,180,91);x.Transparency=.35;x.Position=pos;x.Parent=parent;return x
end
local function addWarning(part)
 if warnings[part]then return end
 local folder=Instance.new('Folder');folder.Name='ArtilleryLandingWarning';folder.Parent=workspace.CurrentCamera
 local ring={};for i=1,24 do local a=(i-1)*math.pi*2/24;local b=i*math.pi*2/24;local f=part.Position+Vector3.new(math.cos(a)*2.2,.07,math.sin(a)*2.2);local t=part.Position+Vector3.new(math.cos(b)*2.2,.07,math.sin(b)*2.2);local x=dot('WarningRing',f,folder);x.Size=Vector3.new(.09,.045,(t-f).Magnitude);x.CFrame=CFrame.lookAt((f+t)/2,t);ring[i]=x end
 local pole=dot('WarningBeacon',part.Position+Vector3.new(0,1,0),folder);pole.Size=Vector3.new(.1,2,.1)
 warnings[part]={Folder=folder,Ring=ring,Pole=pole}
end
local function register(v)
 task.spawn(function()for _=1,30 do if not v.Parent then return end;if v:GetAttribute('SmokeZone')then Smoke.add(v);return elseif v:GetAttribute('MissileWarning')then addWarning(v);return end;task.wait(.05)end end)
end
world.ChildAdded:Connect(register);for _,v in world:GetChildren()do register(v)end
local function explosion(position)
 local root=Instance.new('Part');root.Name='ArtilleryBlastFX';root.Size=Vector3.one*.1;root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanQuery=false;root.CanTouch=false;root.Position=position;root.Parent=workspace;Debris:AddItem(root,4)
 local light=Instance.new('PointLight');light.Color=Color3.fromRGB(255,174,76);light.Brightness=5;light.Range=30;light.Parent=root;Tween:Create(light,TweenInfo.new(.3),{Brightness=0}):Play()
 local fire=Instance.new('ParticleEmitter');fire.Texture='rbxasset://textures/particles/fire_main.dds';fire.Color=ColorSequence.new(Color3.fromRGB(255,213,124),Color3.fromRGB(218,85,30));fire.Lifetime=NumberRange.new(.25,.55);fire.Speed=NumberRange.new(10,24);fire.SpreadAngle=Vector2.new(180,180);fire.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,3),NumberSequenceKeypoint.new(.35,5),NumberSequenceKeypoint.new(1,0)});fire.Transparency=NumberSequence.new(0,1);fire.LightEmission=.8;fire.Rate=0;fire.Parent=root;fire:Emit(25)
 local dust=Instance.new('ParticleEmitter');dust.Texture='rbxasset://textures/particles/smoke_main.dds';dust.Color=ColorSequence.new(Color3.fromRGB(114,101,86),Color3.fromRGB(90,93,96));dust.Lifetime=NumberRange.new(1,2.4);dust.Speed=NumberRange.new(8,22);dust.Drag=4;dust.SpreadAngle=Vector2.new(180,180);dust.Size=NumberSequence.new(2,9);dust.Transparency=NumberSequence.new(.15,1);dust.Rate=0;dust.Parent=root;dust:Emit(35)
 local ring=dot('BlastShockwave',position+Vector3.new(0,.12,0),workspace);ring.Shape=Enum.PartType.Cylinder;ring.Size=Vector3.new(.06,1,1);ring.CFrame=CFrame.new(ring.Position)*CFrame.Angles(0,0,math.pi/2);ring.Color=Color3.fromRGB(220,197,152);Tween:Create(ring,TweenInfo.new(.35),{Size=Vector3.new(.06,22,22),Transparency=1}):Play();Debris:AddItem(ring,.4)
end
game.ReplicatedStorage.HeroWeapons.SoundCue.OnClientEvent:Connect(function(cue,pos)if cue=='ArtilleryBlast'and typeof(pos)=='Vector3'then explosion(pos)end end)
Run:BindToRenderStep('VanguardAbilityPresentation',Enum.RenderPriority.Camera.Value+2,function(dt)
 Smoke.step(dt,p)
 for part,w in warnings do
  if not part.Parent then w.Folder:Destroy();warnings[part]=nil else
   local remain=(part:GetAttribute('ExplodeAt')or 0)-workspace:GetServerTimeNow();local blink=.2+.4*(.5+.5*math.sin(workspace:GetServerTimeNow()*(remain<1 and 24 or 10)))
   for _,v in w.Ring do v.Transparency=blink end;w.Pole.Transparency=blink
  end
 end
 if held and not allowed()then cancel()end
 if not held then
  if launcher and os.clock()<recoilUntil and p.Character then
   local t=1-(recoilUntil-os.clock())/.25;local camera=workspace.CurrentCamera
   local cf=camera.CFrame*CFrame.new(-.61,-.53-t*.45,-1.20+math.sin(t*math.pi)*.10)*CFrame.Angles(math.rad(-5+t*8),math.rad(-5),math.rad(5));launcher:PivotTo(cf);p.Character:SetAttribute('AbilityLeftGrip',cf*CFrame.new(0,-.20,.30))
  elseif launcher then clear()end
  return
 end
 local c=p.Character;local camera=workspace.CurrentCamera;local head=c:FindFirstChild('Head');if not head then cancel();return end
 local points,target,valid=B.predict(c,camera.CFrame.LookVector,held,query());preview:update(points,target,valid,Vector3.yAxis,held=='Smoke'and C.Tactical.Radius or 2)
 if held=='Smoke'then
  if not launcher then launcher=Visual.build('SmokeLauncher');launcher.Name='FirstPersonSmokeLauncher';launcher:ScaleTo(launcher:GetScale()*.65);launcher.Parent=camera end
  local cf=camera.CFrame*CFrame.new(-.61,-.53,-1.20)*CFrame.Angles(math.rad(-5),math.rad(-5),math.rad(5));launcher:PivotTo(cf);c:SetAttribute('AbilityLeftGrip',cf*CFrame.new(0,-.20,.30))
 else
  for i,slot in B.grid(target,camera.CFrame.LookVector)do if not footprint[i]then footprint[i]=dot('BarrageFootprint',slot.Position,preview.Model)end;local floor=workspace:Raycast(slot.Position+Vector3.new(0,8,0),Vector3.new(0,-28,0),query());footprint[i].Position=(floor and floor.Position or slot.Position)+Vector3.new(0,.09,0);footprint[i].Transparency=valid and .25 or .8 end
 end
 if os.clock()-lastAim>.15 then lastAim=os.clock();send(held=='Smoke'and'AimSmoke'or'AimUltimate')end
end)

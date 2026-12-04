-- Input and cosmetic gas only. The server owns placement, triggers and damage.
local Players=game:GetService('Players');local UIS=game:GetService('UserInputService');local Run=game:GetService('RunService');local GuiService=game:GetService('GuiService')
local p=Players.LocalPlayer;local F=game.ReplicatedStorage:WaitForChild('HeroAbilities')
local world=workspace:WaitForChild('MiasmaAbilities');local render=Instance.new('Folder');render.Name='LocalGasClouds';render.Parent=workspace.CurrentCamera
local clouds={};local trapTags={}
local gui=Instance.new('ScreenGui');gui.Name='MiasmaAbilityFeedback';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=35;gui.Parent=p:WaitForChild('PlayerGui')
local notice=Instance.new('TextLabel');notice.Name='AbilityNotice';notice.BackgroundTransparency=1;notice.Position=UDim2.fromScale(.25,.18);notice.Size=UDim2.fromScale(.5,.05);notice.Font=Enum.Font.GothamMedium;notice.TextSize=17;notice.TextColor3=Color3.fromRGB(237,231,167);notice.Text='';notice.Parent=gui
local exposure=Instance.new('Frame');exposure.Name='GasTint';exposure.Size=UDim2.fromScale(1,1);exposure.BackgroundColor3=Color3.fromRGB(170,191,78);exposure.BackgroundTransparency=.9;exposure.BorderSizePixel=0;exposure.Visible=false;exposure.Parent=gui
local expiry=0
F.Feedback.OnClientEvent:Connect(function(message)if type(message)=='string' then notice.Text=message;expiry=os.clock()+2 end end)
local qPressed,zPressed
local recallTarget
local Ballistics=require(F.GasTrajectory)
local Config=require(F.GasAbilityConfig)
local function captured()
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 return c and c:GetAttribute('HeroId')=='Miasma' and not GuiService.MenuIsOpen and not UIS:GetFocusedTextBox() and not p:GetAttribute('InventoryOpen') and h and h.Health>0 and c:GetAttribute('InputCaptured')==true
end
UIS.InputBegan:Connect(function(input,processed)
 if processed or not captured() then return end
 if input.KeyCode==Enum.KeyCode.Q then qPressed=os.clock();zPressed=nil
 elseif input.KeyCode==Enum.KeyCode.Z then zPressed=os.clock();qPressed=nil
 elseif input.KeyCode==Enum.KeyCode.T and recallTarget and not qPressed and not zPressed then F.Action:FireServer('RecallTrap',{Model=recallTarget,Direction=workspace.CurrentCamera.CFrame.LookVector}) end
end)
UIS.InputEnded:Connect(function(input)
 local action,held
 if input.KeyCode==Enum.KeyCode.Q and qPressed then
  held=os.clock()-qPressed;qPressed=nil;action=held>=Config.Toss.HoldThreshold and 'TacticalToss' or 'Tactical'
 elseif input.KeyCode==Enum.KeyCode.Z and zPressed then held=os.clock()-zPressed;zPressed=nil;action='Ultimate' end
 if action and captured() then F.Action:FireServer(action,{Direction=workspace.CurrentCamera.CFrame.LookVector,Held=math.min(held,Config.Toss.MaxHold)}) end
end)
local function cancelAim()qPressed=nil;zPressed=nil;recallTarget=nil end
UIS.WindowFocusReleased:Connect(cancelAim);GuiService.MenuOpened:Connect(cancelAim);p.CharacterAdded:Connect(cancelAim)
local indicator=require(game.ReplicatedStorage.HeroWeapons.ThrowPreview).new('GasThrowPreview')
local preview=indicator.Model;local ghost;local lastKind
local function hidePreview()
 indicator:hide()
 if ghost then ghost:Destroy();ghost=nil end;lastKind=nil
end
local function queryParams()
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={world,p.Character,workspace.CurrentCamera,workspace:FindFirstChild('WeaponLoot')};return params
end
local function friendly(ownerId)
 if ownerId==p.UserId then return true end
 local owner=Players:GetPlayerByUserId(ownerId)
 return owner~=nil and not owner.Neutral and not p.Neutral and owner.Team==p.Team
end
local function colorTrap(model)
 local color=friendly(model:GetAttribute('OwnerId') or 0) and Color3.fromRGB(94,237,134) or Color3.fromRGB(246,71,65)
 for _,part in model:GetDescendants() do if part:IsA('MeshPart') and part:GetAttribute('TeamColorBand') then
  part.Color=color;local appearance=part:FindFirstChildOfClass('SurfaceAppearance');if appearance then appearance.Color=color end
 end end
end
local recallHint=Instance.new('TextLabel');recallHint.Name='RecallTrapPrompt';recallHint.BackgroundTransparency=1;recallHint.AnchorPoint=Vector2.new(.5,0);recallHint.Position=UDim2.fromScale(.5,.58);recallHint.Size=UDim2.fromOffset(460,32);recallHint.Font=Enum.Font.GothamBold;recallHint.TextSize=17;recallHint.TextColor3=Color3.fromRGB(148,248,174);recallHint.TextStrokeTransparency=.5;recallHint.Visible=false;recallHint.Parent=gui
local selection=Instance.new('Highlight');selection.Name='RecallTrapHighlight';selection.FillTransparency=1;selection.OutlineColor=Color3.fromRGB(94,237,134);selection.DepthMode=Enum.HighlightDepthMode.Occluded;selection.Enabled=false;selection.Parent=render
local function updateAim()
 if not captured() then hidePreview();recallHint.Visible=false;selection.Enabled=false;return end
 local ch=p.Character;local head=ch and ch:FindFirstChild('Head');if not head then hidePreview();return end
 local held=qPressed and os.clock()-qPressed or 0
 local kind=zPressed and 'Ultimate' or qPressed and 'Tactical' or nil
 local params=queryParams();local camera=workspace.CurrentCamera
 if kind then
  recallHint.Visible=false;selection.Enabled=false;recallTarget=nil
  local points,target,valid
  if kind=='Tactical' and held<Config.Toss.HoldThreshold then
   local root=ch:FindFirstChild('HumanoidRootPart');local d=camera.CFrame.LookVector
   local flat=Vector3.new(d.X,0,d.Z);if flat.Magnitude<.01 then flat=root.CFrame.LookVector end
   local proposed=root.Position+Vector3.new(flat.X,0,flat.Z).Unit*2.8
   local floor=workspace:Raycast(proposed+Vector3.new(0,2,0),Vector3.new(0,-10,0),params)
   target=floor and floor.Position+Vector3.new(0,Config.Tactical.ModelHeight/2,0)or proposed
   valid=floor~=nil and floor.Normal.Y>=.65 and not workspace:Raycast(head.Position,target-head.Position,params)
   points={target,target}
  else points,target,valid=Ballistics.predict(head.Position,camera.CFrame.LookVector,kind,held,params)end
  local available=kind=='Tactical' and (ch:GetAttribute('GasCharges') or 0)>0 or kind=='Ultimate' and (ch:GetAttribute('GasUltimateReadyAt') or 0)<=workspace:GetServerTimeNow()
  valid=valid and available;local color=valid and Color3.fromRGB(157,249,202) or Color3.fromRGB(255,113,101)
  preview:SetAttribute('Active',true);preview:SetAttribute('Kind',kind);preview:SetAttribute('Landing',target);preview:SetAttribute('Valid',valid)
  local footprint=kind=='Tactical' and .95 or 1.25
  local ground=target-Vector3.new(0,kind=='Tactical' and Config.Tactical.ModelHeight/2 or 0,0)
  local surface=workspace:Raycast(ground+Vector3.new(0,.3,0),Vector3.new(0,-1,0),params)
  indicator:update(points,surface and surface.Position or ground,valid,surface and surface.Normal or Vector3.yAxis,footprint)
  preview:SetAttribute('Landing',target)
  if lastKind~=kind then if ghost then ghost:Destroy()end;ghost=require(F.GasVisual).canister(kind=='Ultimate');ghost.Name='LandingGhost';ghost:SetAttribute('OwnerId',p.UserId);colorTrap(ghost);for _,part in ghost:GetDescendants() do if part:IsA('BasePart') and part.Transparency<.99 then part.Transparency=.82 end end;ghost.Parent=preview;lastKind=kind end
  ghost:PivotTo(CFrame.new(target));return
 end
 hidePreview();local best;local bestScore=math.huge;local distance
 for model in trapTags do
  if model.Parent and model:GetAttribute('OwnerId')==p.UserId and not model:GetAttribute('Triggered') and model.PrimaryPart then
   local delta=model.PrimaryPart.Position-head.Position;local along=delta:Dot(camera.CFrame.LookVector);local side=(delta-camera.CFrame.LookVector*along).Magnitude
   if along>0 and delta.Magnitude<=Config.Tactical.RecallRange and side<=math.max(1.1,delta.Magnitude*.025) then
    local score=side/math.max(1,along)
    if score<bestScore and not workspace:Raycast(head.Position,delta,params) then best=model;distance=delta.Magnitude;bestScore=score end
   end
  end
 end
 recallTarget=best;recallHint.Visible=best~=nil;selection.Adornee=best;selection.Enabled=best~=nil
 if best then recallHint.Text='T  Recall gas trap  ·  '..math.floor(distance)..' studs' end
end
local function add(model)
 if not model:IsA('Model') or not model.PrimaryPart then return end
 if model:GetAttribute('GasZone') then
  local container=Instance.new('Folder');container.Name=model.Name..'Visual';container.Parent=render
  local points={}
  for i=0,12 do
   local part=Instance.new('Part');part.Name='GasPuff';part.Size=Vector3.new(.05,.05,.05);part.Transparency=1;part.Anchored=true;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Transparency=.94;part.Shape=Enum.PartType.Ball;part.Color=Color3.fromRGB(165,190,70);part.CastShadow=false;part.Parent=container
   local smoke=Instance.new('ParticleEmitter');smoke.Name='BoundedGas';smoke.Texture='rbxasset://textures/particles/smoke_main.dds'
   smoke.Lifetime=NumberRange.new(.9,1.2);smoke.Rate=8;smoke.Speed=NumberRange.new(0);smoke.SpreadAngle=Vector2.zero
   smoke.Color=ColorSequence.new(Color3.fromRGB(180,203,79),Color3.fromRGB(106,135,49));smoke.LightEmission=.08;smoke.LightInfluence=.65
   smoke.Rotation=NumberRange.new(0,360);smoke.RotSpeed=NumberRange.new(-12,12);smoke.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.2,.63),NumberSequenceKeypoint.new(.7,.71),NumberSequenceKeypoint.new(1,1)})
   smoke.Enabled=false;smoke.Parent=part;table.insert(points,{Part=part,Smoke=smoke,Index=i})
  end
  clouds[model]={Container=container,Points=points}
 elseif model:GetAttribute('Trap') then
  colorTrap(model)
  local tag=Instance.new('BillboardGui');tag.Name='GasTrapStatus';tag.Size=UDim2.fromOffset(150,35);tag.StudsOffset=Vector3.new(0,1.2,0);tag.MaxDistance=250;tag.AlwaysOnTop=false;tag.Parent=model.PrimaryPart
  local text=Instance.new('TextLabel');text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Font=Enum.Font.GothamMedium;text.TextSize=12;text.TextColor3=Color3.fromRGB(200,225,118);text.TextStrokeTransparency=.6;text.Parent=tag
  trapTags[model]={Gui=tag,Label=text}
 end
end
-- A replicated Model can arrive before its attributes/PrimaryPart.
local function queue(model)
 task.spawn(function()
  for _=1,40 do
   if not model.Parent then return end
   if model.PrimaryPart and (model:GetAttribute('GasZone') or model:GetAttribute('Trap')) then add(model);return end
   if model:GetAttribute('Projectile') then colorTrap(model);return end
   task.wait(.05)
  end
 end)
end
for _,m in world:GetChildren() do queue(m) end
world.ChildAdded:Connect(queue)
local elapsed=0
Run.RenderStepped:Connect(function(dt)
 if render.Parent~=workspace.CurrentCamera then render.Parent=workspace.CurrentCamera end
 if (qPressed or zPressed) and not captured() then cancelAim() end
 if zPressed then notice.Text='Release Z to throw the gas canister';expiry=os.clock()+.15
 elseif qPressed and os.clock()-qPressed>=Config.Toss.HoldThreshold then notice.Text='Release Q to toss the gas trap';expiry=os.clock()+.15
 elseif os.clock()>expiry then notice.Text='' end
 local c=p.Character;exposure.Visible=c~=nil and c:GetAttribute('InputCaptured')==true and workspace:GetServerTimeNow()<(c:GetAttribute('GasExposureUntil') or 0)
 updateAim()
 elapsed+=dt;if elapsed<.05 then return end;elapsed=0
 local time=workspace:GetServerTimeNow()
 for model,cloud in clouds do
  if not model.Parent or time>=(model:GetAttribute('EndAt') or 0) then cloud.Container:Destroy();clouds[model]=nil;continue end
  local radius=(model:GetAttribute('MaxRadius') or 12)*math.clamp((time-(model:GetAttribute('StartAt') or time))/(model:GetAttribute('Growth') or 1),0,1)
  local position=model.PrimaryPart.Position;local fade=math.clamp(((model:GetAttribute('EndAt') or time)-time)/1,0,1)
  local caster=Players:GetPlayerByUserId(model:GetAttribute('OwnerId') or 0)
  local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={render,world,caster and caster.Character or model,workspace:FindFirstChild('WeaponLoot')}
  for _,point in cloud.Points do
   local i=point.Index;local angle=(i%6)*math.pi/3+(i<=6 and .25 or .75)
   local distance=i==0 and 0 or radius*(i<=6 and .32 or .65)
   local offset=Vector3.new(math.cos(angle)*distance,0,math.sin(angle)*distance)
   local origin=position+Vector3.new(0,.6,0);local hit=offset.Magnitude>.01 and workspace:Raycast(origin,offset,params) or nil
   if hit then offset=offset.Unit*math.max(0,hit.Distance-.3) end
   point.Part.Position=origin+offset+Vector3.new(0,.4+.2*math.sin(time+i),0)
   -- Zero particle velocity and bounded centre/size keep all puffs within max radius.
   local size=math.max(.05,math.min(14,radius*.65));point.Part.Size=Vector3.new(size,math.min(4,size*.75),size);point.Part.Transparency=1-.075*fade;point.Smoke.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,size*.45),NumberSequenceKeypoint.new(.5,size),NumberSequenceKeypoint.new(1,size*.8)})
   point.Smoke.Rate=8*fade;point.Smoke.Enabled=radius>1 and fade>0
  end
 end
 for model,tag in trapTags do
  if not model.Parent then tag.Gui:Destroy();trapTags[model]=nil;continue end
  local left=math.max(0,math.ceil((model:GetAttribute('EndAt') or time)-time))
  colorTrap(model)
  tag.Label.Text=model:GetAttribute('Triggered') and ('Gas released · '..left..'s') or model:GetAttribute('Armed') and 'Gas trap' or 'Arming…'
 end
end)

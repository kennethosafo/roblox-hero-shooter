-- Dense neutral smoke with optical-depth character concealment and inside fog.
local S={};local zones={};local hidden={};local fog;local opacity=0;local elapsed=0
local spatial={};local spatialSaved={};local humanoids={}
local lighting=game:GetService('Lighting');local originalFog
local function restoreLighting()
 if not originalFog then return end
 lighting.FogStart=originalFog.Start;lighting.FogEnd=originalFog.End;lighting.FogColor=originalFog.Color
 for _,a in originalFog.Atmospheres do if not a.Parent then a.Parent=lighting end end
 originalFog=nil
end
script.Destroying:Connect(restoreLighting)
local function track(v)if v:IsA('Humanoid')then humanoids[v]=true end;if v:IsA('BillboardGui')or v:IsA('SurfaceGui')or v:IsA('ProximityPrompt')then spatial[v]=true end end
for _,v in workspace:GetDescendants()do track(v)end;workspace.DescendantAdded:Connect(track)
local function restore(c)
 local list=hidden[c];if not list then return end
 for p,value in list do if p.Parent then if p:IsA('BasePart')then p.LocalTransparencyModifier=value else p.Enabled=value end end end;hidden[c]=nil
end
local function depth(from,to)
 local ray=to-from;local length=ray.Magnitude;if length<.001 then return 0 end
 local dir=ray/length;local total=0;local time=workspace:GetServerTimeNow()
 for part in zones do if part.Parent then
  local growth=math.clamp((time-(part:GetAttribute('StartAt')or time))/.85,0,1)
  local fade=math.clamp(((part:GetAttribute('EndAt')or time)-time)/1.5,0,1)
  local r=(part:GetAttribute('Radius')or 12)*growth;local center=part.Position+Vector3.new(0,3.5,0)
  -- Ellipsoid flattened vertically so smoke reads as ground cover, not a sphere.
  local scale=Vector3.new(1,.48,1);local o=(from-center)/scale;local v=dir/scale
  local a=v:Dot(v);local b=2*o:Dot(v);local cc=o:Dot(o)-r*r;local disc=b*b-4*a*cc
  if disc>0 then local root=math.sqrt(disc);local enter=math.max(0,(-b-root)/(2*a));local leave=math.min(length,(-b+root)/(2*a));total+=math.max(0,leave-enter)*fade end
 end end
 return total
end
function S.add(part)
 if zones[part]then return end
 local group=Instance.new('Folder');group.Name='LocalVanguardSmoke';group.Parent=workspace.CurrentCamera;zones[part]=group
 local r=part:GetAttribute('Radius')or 12
 for i=1,7 do
  local angle=(i-1)*math.pi/3;local offset=i==7 and Vector3.new(0,3.5,0)or Vector3.new(math.cos(angle)*r*.35,2.8,math.sin(angle)*r*.35)
  local p=Instance.new('Part');p.Size=Vector3.one*.1;p.Transparency=1;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Position=part.Position+offset;p.Parent=group
  local e=Instance.new('ParticleEmitter');e.Name='DenseSmoke';e.Texture='rbxasset://textures/particles/smoke_main.dds';e.Color=ColorSequence.new(Color3.fromRGB(190,193,194),Color3.fromRGB(141,147,151));e.LightInfluence=.25;e.LightEmission=.04
  e.Rate=12;e.Lifetime=NumberRange.new(2.4,3.3);e.Speed=NumberRange.new(.25,1.2);e.SpreadAngle=Vector2.new(180,180);e.Rotation=NumberRange.new(0,360);e.RotSpeed=NumberRange.new(-12,12);e.Drag=2;e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,4),NumberSequenceKeypoint.new(.3,10),NumberSequenceKeypoint.new(1,13)})
  e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.10,.05),NumberSequenceKeypoint.new(.75,.09),NumberSequenceKeypoint.new(1,1)});e.Parent=p;e:Emit(18)
 end
end
function S.step(dt,player)
 for part,group in zones do
  if not part.Parent then group:Destroy();zones[part]=nil
  else group.Parent=workspace.CurrentCamera;local left=(part:GetAttribute('EndAt')or 0)-workspace:GetServerTimeNow();for _,v in group:GetDescendants()do if v:IsA('ParticleEmitter')then v.Enabled=left>2 end end end
 end
 local camera=workspace.CurrentCamera;if not camera then return end
 local obscured=depth(camera.CFrame.Position,camera.CFrame.Position+camera.CFrame.LookVector*5)
 -- Only inside fog fills the screen; looking at distant smoke retains peripheral vision.
 local inside=depth(camera.CFrame.Position-camera.CFrame.LookVector*.05,camera.CFrame.Position+camera.CFrame.LookVector*.05)>.04
 local wanted=inside and math.clamp(obscured/4,0,.97)or 0
 opacity+=(wanted-opacity)*(1-math.exp(-dt*12))
 if not fog then
  local gui=Instance.new('ScreenGui');gui.Name='VanguardSmokeFog';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=4;gui.Parent=player.PlayerGui
  fog=Instance.new('Frame');fog.Name='DenseFog';fog.Size=UDim2.fromScale(1,1);fog.BackgroundColor3=Color3.fromRGB(151,157,161);fog.BorderSizePixel=0;fog.Parent=gui
 end
 -- Depth fog leaves nearby camera weapons readable; the full-screen layer is subtle.
 if opacity>.005 then
  if not originalFog then
   originalFog={Start=lighting.FogStart,End=lighting.FogEnd,Color=lighting.FogColor,Atmospheres={}}
   for _,a in lighting:GetChildren()do if a:IsA('Atmosphere')then table.insert(originalFog.Atmospheres,a);a.Parent=nil end end
  end
  lighting.FogColor=Color3.fromRGB(155,161,165);lighting.FogStart=1;lighting.FogEnd=6+(1-opacity)*80
 else restoreLighting()end
 fog.BackgroundTransparency=1-opacity*.12;fog.Visible=opacity>.005
 fog:SetAttribute('OpticalDensity',opacity)
 elapsed+=dt;if elapsed<.10 then return end;elapsed=0
 local targets={};for _,p in game.Players:GetPlayers()do if p~=player and p.Character then targets[p.Character]=true end end
 if next(zones)then for h in humanoids do if not h.Parent then humanoids[h]=nil elseif h.Parent:GetAttribute('WeaponTarget')then targets[h.Parent]=true end end end
 for gui in spatial do
  if not gui.Parent then spatial[gui]=nil;spatialSaved[gui]=nil;continue end
  local host=gui:IsA('ProximityPrompt')and gui.Parent or gui.Adornee or gui.Parent
  local position=host and(host:IsA('BasePart')and host.Position or host:IsA('Attachment')and host.WorldPosition or nil)
  if position and depth(camera.CFrame.Position,position)>1.2 then
   if spatialSaved[gui]==nil then spatialSaved[gui]=gui.Enabled end;gui.Enabled=false
  elseif spatialSaved[gui]~=nil then gui.Enabled=spatialSaved[gui];spatialSaved[gui]=nil end
 end
 for c in hidden do if not targets[c]then restore(c)end end
 for c in targets do
  local root=c:FindFirstChild('HumanoidRootPart');local d=root and depth(camera.CFrame.Position,root.Position)or 0
  if d>1.2 then
   hidden[c]=hidden[c]or{}
   for _,v in c:GetDescendants()do
    if v:IsA('BasePart')then if hidden[c][v]==nil then hidden[c][v]=v.LocalTransparencyModifier end;v.LocalTransparencyModifier=math.clamp(d/3,0,1)
    elseif v:IsA('BillboardGui')or v:IsA('Highlight')then if hidden[c][v]==nil then hidden[c][v]=v.Enabled end;v.Enabled=false end
   end
  else restore(c)end
 end
end
S.depth=depth
return S

-- Supervised one-time asset preparation. Original imported collections remain unchanged.
local ReplicatedStorage=game:GetService('ReplicatedStorage')
local folder=assert(ReplicatedStorage:FindFirstChild('HeroWeapons'))
local Config=require(folder.WeaponConfig)
local library=game.ServerStorage.WeaponAssets
assert(not folder:FindFirstChild('Models'),'Weapon templates exist; inspect before rebuilding')
assert(not workspace:FindFirstChild('WeaponLoot'),'Weapon loot exists; inspect before rebuilding')
local models=Instance.new('Folder');models.Name='Models';models.Parent=folder
local attachmentModels=Instance.new('Folder');attachmentModels.Name='AttachmentModels';attachmentModels.Parent=folder
local loot=Instance.new('Folder');loot.Name='WeaponLoot';loot.Parent=workspace
local scenery=Instance.new('Folder');scenery.Name='WeaponLootLab';scenery.Parent=workspace
local function clean(model)
 for _,n in model:GetDescendants() do
  if n:IsA('PackageLink') or n:IsA('LuaSourceContainer') or n:IsA('ProximityPrompt') or n:IsA('SurfaceGui') or n:IsA('BillboardGui') then n:Destroy()
  elseif n:IsA('BasePart') then n.Anchored=true;n.CanCollide=false;n.CanTouch=false;n.CanQuery=false;n.CastShadow=false end
 end
end
local function anchor(model)
 local p=Instance.new('Part');p.Name='WeaponRoot';p.Size=Vector3.new(.05,.05,.05);p.Transparency=1;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.CFrame=model:GetPivot();p.Parent=model;model.PrimaryPart=p;return p
end
local function point(root,name,position)
 local a=Instance.new('Attachment');a.Name=name;a.Position=root.CFrame:PointToObjectSpace(position);a.Parent=root
end
local function bounds(model)
 local min,max=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
 for _,p in model:GetDescendants() do if p:IsA('MeshPart') then
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do local v=p.CFrame*Vector3.new(x*p.Size.X/2,y*p.Size.Y/2,z*p.Size.Z/2);min=min:Min(v);max=max:Max(v) end end end
 end end return min,max
end
for index,id in Config.Order do
 local def=Config.Weapons[id];local pack=def.Class=='Rifle' and 'AR3' or (def.Class=='SMG' and 'SMG2' or (id<'Pistol_K' and 'Pistol2' or 'Pistol3'))
 local source=def.Class=='Sniper' and game.ServerStorage.GeneratedWeaponSources:FindFirstChild(id) or library[pack]:FindFirstChild(id)
 local gun=assert(source,id):Clone();gun.Name=id;clean(gun);gun:PivotTo(CFrame.identity)
 for _,n in gun:GetDescendants() do if n:IsA('MeshPart') and n.Name:find('_Muzzle',1,true) then n:Destroy() end end
 local existingRoot=gun:FindFirstChild('WeaponRoot');if existingRoot then existingRoot:Destroy() end
 local root=anchor(gun);local low,high=bounds(gun)
 local parts={};for _,p in gun:GetDescendants() do if p:IsA('MeshPart') then table.insert(parts,p) end end
 local function find(pattern)
  for _,p in parts do if p.Name:find(pattern,1,true) then return p end end
 end
 local trigger=find('_Trigger');local barrel=gun:FindFirstChild(id..'_Barrel',true) or find('_Barrel') or find('_Receiver')
 local rail=nil;local top=-math.huge
 for _,part in parts do if part.Name:find('_Rail',1,true) or part.Name:find('_Receiver',1,true) or part.Name:find('_BarrelGuard',1,true) then local y=part.Position.Y+part.Size.Y/2;if y>top then top=y;rail=part end end end
 local sight=find('_Sight_Back') or find('_Sight')
 point(root,'AimPoint',sight and sight.Position+Vector3.new(0,sight.Size.Y*.15,0) or Vector3.new(0,high.Y-.04,trigger and trigger.Position.Z or 0))
 point(root,'GripPoint',trigger and trigger.Position+Vector3.new(0,-.05,0) or Vector3.new(0,-.2,-.1))
 point(root,'SupportPoint',trigger and trigger.Position+Vector3.new(0,-.12,def.Class=='Pistol' and .02 or -.25) or Vector3.new(0,-.15,-.35))
 point(root,'MuzzleMount',Vector3.new(barrel and barrel.Position.X or 0,barrel and barrel.Position.Y or .1,low.Z))
 point(root,'OpticMount',Vector3.new(rail and rail.Position.X or 0,rail and rail.Position.Y+rail.Size.Y/2+.025 or high.Y,rail and rail.Position.Z or 0))
 point(root,'GripMount',Vector3.new(0,rail and rail.Position.Y-rail.Size.Y/2-.04 or -.2,(trigger and trigger.Position.Z or 0)-.4))
 gun.Parent=models
 local tuning=Instance.new('Folder');tuning.Name=id;for _,key in {'Damage','RPM','Magazine','Reload','Range','Spread','Recoil'} do tuning:SetAttribute(key,def[key]) end tuning.Parent=folder.Tuning
 if index%5==0 then task.wait() end
end
for id,item in Config.Attachments do
 for _,class in {'Rifle','Pistol'} do
  if item.Tube then if class=='Rifle' then local native=require(folder.WeaponScope).model(id);native.Parent=attachmentModels end;continue end
  local name=item.RifleModel;if class=='Pistol' then name=item.PistolModel end
  if not name and not (item.Tube and class=='Rifle') then continue end
  local source=item.Tube and require(folder.WeaponScope).model(id) or assert(library[class=='Pistol' and 'Pistol2' or 'AR3']:FindFirstChild(name),name)
  local copy=source:Clone();copy.Name=id..'_'..class;clean(copy);copy:PivotTo(CFrame.identity)
  local low,high=bounds(copy);local centre=(low+high)/2
  local mount=Vector3.new(centre.X,item.Slot=='Optic' and low.Y or (item.Slot=='Grip' and high.Y or centre.Y),item.Slot=='Muzzle' and high.Z or centre.Z)
  copy.WorldPivot=CFrame.new(mount);copy:PivotTo(CFrame.identity);copy.Parent=attachmentModels
 end
end
local old=workspace:FindFirstChild('WeaponImportReview');if old then old.Name='WeaponImportReview_Archive';old.Parent=game.ServerStorage end
local function ground(x,z)
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={loot,scenery}
 return assert(workspace:Raycast(Vector3.new(x,100,z),Vector3.new(0,-300,0),params),'Missing ground').Position.Y
end
local function label(part,text,color)
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromOffset(190,45);gui.StudsOffset=Vector3.new(0,1.4,0);gui.MaxDistance=30;gui.AlwaysOnTop=false;gui.Parent=part
 local t=Instance.new('TextLabel');t.Size=UDim2.fromScale(1,1);t.BackgroundColor3=Color3.fromRGB(18,24,31);t.BackgroundTransparency=.2;t.TextColor3=color;t.TextSize=13;t.Font=Enum.Font.GothamBold;t.Text=text;t.Parent=gui
end
local function pad(x,z,name)
 local p=Instance.new('Part');p.Name=name;p.Size=Vector3.new(4,.3,5);p.Position=Vector3.new(x,ground(x,z)+.15,z);p.Anchored=true;p.Color=Color3.fromRGB(26,34,45);p.Parent=scenery;return p
end
for i,id in Config.Order do
 local x,z=-12-6*((i-1)%4),8+6*math.floor((i-1)/4);local stand=pad(x,z,id..'_Pad')
 local gun=models[id]:Clone();gun:SetAttribute('LootKind','Weapon');gun:SetAttribute('LootItem',id);gun:SetAttribute('LabRespawn',true)
 gun:PivotTo(CFrame.new(x,stand.Position.Y+1.25,z)*CFrame.Angles(0,math.pi/2,0));gun.Parent=loot
 label(stand,id..' | '..Config.Weapons[id].Ammo..'\n'..Config.Weapons[id].Damage..' damage',Config.Ammo[Config.Weapons[id].Ammo].Color)
end
for i,kind in {'Light','Heavy','Energy','Shells'} do
 local x,z=-7,4+i*5;local model=require(folder.SupplyVisual).ammo(kind);model.Name=kind..'_Ammo';model:PivotTo(CFrame.new(x,ground(x,z)+.6,z));local p=model.PrimaryPart;clean(model)
 model:SetAttribute('LootKind','Ammo');model:SetAttribute('LootItem',kind);model:SetAttribute('Amount',Config.Ammo[kind].Pickup);model:SetAttribute('LabRespawn',true);model.Parent=loot;label(p,kind..' AMMO',Config.Ammo[kind].Color)
end
for i,id in {'RedDot','Scope2x','Scope4x','Suppressor','Brake','Grip','Scope6x'} do
 local model=attachmentModels[id..'_Rifle']:Clone();model.Name=id;anchor(model);model:PivotTo(CFrame.new(-4,ground(-4,8+i*5)+1.1,8+i*5))
 model:SetAttribute('LootKind','Attachment');model:SetAttribute('LootItem',id);model:SetAttribute('LabRespawn',true);model.Parent=loot;label(model.PrimaryPart,Config.Attachments[id].Name,Color3.fromRGB(143,196,255))
end
for i=1,3 do
 local m=Instance.new('Model');m.Name='WeaponTarget_'..i;m:SetAttribute('WeaponTarget',true)
 local x,z=-12-(i-1)*8,-20;local y=ground(x,z)
 for _,item in {{'HumanoidRootPart',Vector3.new(2,2,1),Vector3.new(x,y+3,z)},{'Torso',Vector3.new(2.2,3,1),Vector3.new(x,y+2.5,z)},{'Head',Vector3.new(1.2,1.2,1.2),Vector3.new(x,y+4.6,z)}} do
  local p=Instance.new('Part');p.Name=item[1];p.Size=item[2];p.Position=item[3];p.Anchored=true;p.CanCollide=false;p.Color=Color3.fromRGB(174,78,68);p.Parent=m
  if p.Name=='HumanoidRootPart' then p.Transparency=1;p.CanQuery=false;m.PrimaryPart=p end
 end
 local h=Instance.new('Humanoid');h.RequiresNeck=false;h.BreakJointsOnDeath=false;h.MaxHealth=3000;h.Health=3000;h.DisplayName='WEAPON TEST TARGET';h.Parent=m;m.Parent=scenery
end
game:GetService('ChangeHistoryService'):SetWaypoint('Prepare twenty modular weapon templates and loot lab')
return {guns=#Config.Order,attachments=7,ammo=3,targets=3}

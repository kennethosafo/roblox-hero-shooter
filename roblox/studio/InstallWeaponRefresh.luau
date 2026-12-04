-- Run once in Edit after syncing source. Preserve original templates and loot.
assert(game.PlaceId==126676433392842,'Wrong place')
local SS=game.ServerStorage
assert(not SS:FindFirstChild('WeaponRefreshInstalled'),'Refresh already installed')
local folder=game.ReplicatedStorage.HeroWeapons
local C=require(folder.WeaponConfig)
local V=require(folder.WeaponVisual)
local candidates=SS.WeaponRefreshCandidates
local backup=Instance.new('Folder');backup.Name='PreRefreshActiveTemplates';backup.Parent=SS.GeneratedWeaponSources
local lootBackup=Instance.new('Folder');lootBackup.Name='PreRefreshLoot';lootBackup.Parent=backup
for _,model in folder.Models:GetChildren() do model:Clone().Parent=backup end
for _,model in workspace.WeaponLoot:GetChildren() do model:Clone().Parent=lootBackup end
for _,id in C.Order do if id~='SR_A' then
 local source=assert(candidates:FindFirstChild(id),'Missing candidate '..id)
 local copy=source:Clone();copy:SetAttribute('RefreshActive',true)
 local root=copy.PrimaryPart
 -- Fit merged grips against the inspected silhouette; source meshes stay intact.
 if id=='Pistol_G' then
  root.GripPoint.Position=Vector3.new(.01,-.14,.42)
  root.MuzzleMount.Position=Vector3.new(.01,.448,-.725)
  root.AimPoint.Position=Vector3.new(.01,.508,.2)
 elseif id=='SG_AUTO' then root.GripPoint.Position=Vector3.new(0,-.25,.55)
 elseif id=='AR_M' then root.MuzzleMount.Position=Vector3.new(0,.56,-1.65) end
 local old=folder.Models:FindFirstChild(id);if old then old:Destroy() end
 copy.Parent=folder.Models
end end
local positions={}
for _,m in workspace.WeaponLoot:GetChildren() do
 if m:GetAttribute('LootKind')=='Weapon' and m:GetAttribute('LootItem')~='SR_A' then
  positions[m:GetAttribute('LootItem')]=m:GetPivot();m:Destroy()
 end
end
for index,id in C.Order do
 local def=C.Weapons[id]
 local tuning=folder.Tuning:FindFirstChild(id)
 if not tuning then tuning=Instance.new('Folder');tuning.Name=id;tuning.Parent=folder.Tuning end
 for _,key in {'Damage','RPM','Magazine','Reload','Range','Spread','Recoil'} do tuning:SetAttribute(key,def[key]) end
 if id~='SR_A' then
  local m=assert(V.build(id,{}),'Cannot build '..id);m.Name=id
  m:SetAttribute('LootKind','Weapon');m:SetAttribute('LootItem',id);m:SetAttribute('LabRespawn',true)
  local placement=positions[id] or CFrame.new(-42,1.4,8+(index-10)*7)*CFrame.Angles(0,math.pi/2,0)
  m:PivotTo(placement);m.Parent=workspace.WeaponLoot
 end
end
-- Fourth ammunition family: native authored fixture; no generation/upload.
local shells=Instance.new('Model');shells.Name='Shells_Ammo'
local p=Instance.new('Part');p.Name='ShellBox';p.Size=Vector3.new(.8,.5,.65)
p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Color=C.Ammo.Shells.Color;p.Material=Enum.Material.SmoothPlastic
p.CFrame=CFrame.new(-7,.6,24);p.Parent=shells;shells.PrimaryPart=p
shells:SetAttribute('LootKind','Ammo');shells:SetAttribute('LootItem','Shells');shells:SetAttribute('Amount',C.Ammo.Shells.Pickup);shells:SetAttribute('LabRespawn',true);shells.Parent=workspace.WeaponLoot
-- Update retained pad labels to the new roster/tuning and add four new pads.
for _,v in workspace.WeaponLootLab:GetDescendants() do
 if v:IsA('TextLabel') then
  local id=v.Text:match('^(%w+_%w+)')
  if id and C.Weapons[id] then local d=C.Weapons[id];v.Text=id..' | '..d.Ammo..'\n'..(d.Pellets and (d.Damage..' × '..d.Pellets..' pellets') or (d.Damage..' / round')) end
 end
end
for index,id in {'SG_PUMP','SG_AUTO','EN_HEAT','EN_BURST'} do
 local pad=Instance.new('Part');pad.Name=id..'_Pad';pad.Size=Vector3.new(5,.25,5.5);pad.Anchored=true
 pad.Position=Vector3.new(-42,.125,8+(index-1)*7);pad.Color=Color3.fromRGB(30,39,50);pad.Parent=workspace.WeaponLootLab
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromScale(4.8,.9);gui.StudsOffset=Vector3.new(0,2.8,0);gui.MaxDistance=45;gui.Parent=pad
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(17,24,32);label.BackgroundTransparency=.2;label.TextColor3=C.Ammo[C.Weapons[id].Ammo].Color;label.Font=Enum.Font.GothamBold;label.TextScaled=true;label.Text=id..' | '..C.Weapons[id].Ammo..'\n'..(C.Weapons[id].Heat and 'HEAT FEED' or C.Weapons[id].Burst and 'CHARGED BURSTS' or C.Weapons[id].Automatic and 'AUTOMATIC' or 'PUMP');label.Parent=gui
end
local installed=Instance.new('BoolValue');installed.Name='WeaponRefreshInstalled';installed.Value=true;installed.Parent=SS
game:GetService('ChangeHistoryService'):SetWaypoint('Install authorized generated weapon refresh')
return {weapons=#C.Order,ammoTypes=4,originalsPreserved=true}

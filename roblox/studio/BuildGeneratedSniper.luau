-- Prepare the single user-authorized native Roblox generation. Original asset
-- 101215119943626 is retained in ServerStorage.GeneratedWeaponSources.
local f=game.ReplicatedStorage.HeroWeapons
local sources=game.ServerStorage.GeneratedWeaponSources
assert(not f.Models:FindFirstChild('SR_A'),'SR_A already prepared; inspect before replacing')
local raw=assert(sources:FindFirstChild('GeneratedSniperOriginal'))
local gun=raw:Clone();gun.Name='SR_A';gun:PivotTo(CFrame.identity)
for _,v in gun:GetDescendants() do
 if v:IsA('LuaSourceContainer') or v:IsA('PackageLink') then v:Destroy()
 elseif v:IsA('BasePart') then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.CastShadow=false end
end
local bakedScope=gun:FindFirstChild('scope_geom',true);if bakedScope then bakedScope:Destroy() end
local barrel=assert(gun:FindFirstChild('barrel_geom',true));barrel.Name='SR_A_Barrel'
local grip=assert(gun:FindFirstChild('grip_geom',true));grip.Name='SR_A_Grip'
local receiver=assert(gun:FindFirstChild('frame_geom',true));receiver.Name='SR_A_Receiver_Down'
-- Keep the generated receiver/grip identity; extend the barrel into a readable
-- long-range silhouette instead of restyling the already approved gun roster.
local breech=barrel.Position.Z+barrel.Size.Z/2
barrel.Size=Vector3.new(barrel.Size.X,barrel.Size.Y,barrel.Size.Z*1.8)
barrel.Position=Vector3.new(barrel.Position.X,barrel.Position.Y,breech-barrel.Size.Z/2)
local bolt=Instance.new('Part');bolt.Name='SR_A_Bolt';bolt.Shape=Enum.PartType.Cylinder;bolt.Size=Vector3.new(.19,.055,.055);bolt.CFrame=CFrame.new(.18,.08,.34);bolt.Color=Color3.fromRGB(99,108,117);bolt.Material=Enum.Material.Metal;bolt.Anchored=true;bolt.CanCollide=false;bolt.CanTouch=false;bolt.CanQuery=false;bolt.Parent=gun
local knob=bolt:Clone();knob.Name='SR_A_Bolt_Knob';knob.Shape=Enum.PartType.Ball;knob.Size=Vector3.one*.09;knob.Position=Vector3.new(.275,.08,.34);knob.Parent=gun
local root=Instance.new('Part');root.Name='WeaponRoot';root.Size=Vector3.one*.05;root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false;root.CFrame=CFrame.identity;root.Parent=gun;gun.PrimaryPart=root
local function point(name,p)local a=Instance.new('Attachment');a.Name=name;a.Position=p;a.Parent=root end
point('GripPoint',grip.Position);point('SupportPoint',grip.Position+Vector3.new(0,.24,-.5))
point('MuzzleMount',barrel.Position-Vector3.new(0,0,barrel.Size.Z/2))
point('OpticMount',Vector3.new(0,.24,.05));point('GripMount',Vector3.new(0,-.05,-.05));point('AimPoint',Vector3.new(0,.25,.55))
gun:ScaleTo(gun:GetScale()*1.4)
gun:SetAttribute('GenerationAsset',101215119943626);gun:SetAttribute('OriginalName','Longwatch');gun.Parent=f.Models
local saved=gun:Clone();saved.Name='SR_A';saved.Parent=sources
local tuning=Instance.new('Folder');tuning.Name='SR_A';local def=require(f.WeaponConfig).Weapons.SR_A
for _,key in {'Damage','RPM','Magazine','Reload','Range','Spread','Recoil'} do tuning:SetAttribute(key,def[key]) end;tuning.Parent=f.Tuning
local pad=Instance.new('Part');pad.Name='SR_A_Pad';pad.Size=Vector3.new(4,.3,5);pad.CFrame=CFrame.new(-12,.15,38);pad.Anchored=true;pad.Color=Color3.fromRGB(26,34,45);pad.Parent=workspace.WeaponLootLab
local loot=gun:Clone();loot.Name='SR_A';loot:SetAttribute('LootKind','Weapon');loot:SetAttribute('LootItem','SR_A');loot:SetAttribute('LabRespawn',true);loot:PivotTo(CFrame.new(-12,1.4,38)*CFrame.Angles(0,math.pi/2,0));loot.Parent=workspace.WeaponLoot
local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromOffset(210,45);gui.StudsOffset=Vector3.new(0,1.4,0);gui.MaxDistance=30;gui.Parent=pad
local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(18,24,31);label.BackgroundTransparency=.2;label.TextColor3=Color3.fromRGB(83,200,166);label.TextSize=13;label.Font=Enum.Font.GothamBold;label.Text='SR_A · LONGWATCH\nHeavy · 6x sniper optic';label.Parent=gui
local review=workspace:FindFirstChild('SniperReview');if review then review:Destroy() end
game:GetService('ChangeHistoryService'):SetWaypoint('Prepare generated Longwatch sniper and loot fixture')
return {id='SR_A',sourceAsset=101215119943626,removedGeneratedScope=true,ammo='Heavy',scope='Scope6x'}

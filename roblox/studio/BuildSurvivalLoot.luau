-- Idempotent local test fixtures. Models are generated from native parts.
local F=game.ReplicatedStorage.HeroWeapons
local temp=Instance.new('Folder');temp.Name='SurvivalBuildModules';temp.Parent=game.ServerStorage
local config=F.SurvivalConfig:Clone();config.Parent=temp;local generated=F.GeneratedPropVisual:Clone();generated.Parent=temp;local visual=F.SupplyVisual:Clone();visual.Parent=temp
local V=require(visual);local C=require(config)
local loot=workspace.WeaponLoot;local scenery=workspace:FindFirstChild('SurvivalLab')
if scenery then scenery:Destroy() end
scenery=Instance.new('Folder');scenery.Name='SurvivalLab';scenery.Parent=workspace
for _,m in loot:GetChildren() do if m:GetAttribute('SurvivalFixture') then m:Destroy() end end
local spawn=workspace:FindFirstChildWhichIsA('SpawnLocation',true);local origin=spawn and spawn.Position or Vector3.new(0,1,0)
local function plate(name,pos,color)
 local p=Instance.new('Part');p.Name=name;p.Size=Vector3.new(3,.18,2.5);p.CFrame=CFrame.new(pos);p.Color=Color3.fromRGB(25,34,44);p.Anchored=true;p.Parent=scenery
 local light=Instance.new('Part');light.Size=Vector3.new(3,.035,.08);light.CFrame=p.CFrame*CFrame.new(0,.11,1.1);light.Color=color;light.Material=Enum.Material.Neon;light.Anchored=true;light.CanCollide=false;light.Parent=scenery
 return p
end
for index,id in C.Order do
 local pos=origin+Vector3.new(8+(index-1)*3.8,0,8)
 local ray=workspace:Raycast(pos+Vector3.new(0,30,0),Vector3.new(0,-70,0))
 if ray then pos=Vector3.new(pos.X,ray.Position.Y+.2,pos.Z) end
 plate(id..'Pedestal',pos,C.Items[id].Color)
 local m=V.build(id);m:PivotTo(CFrame.new(pos+Vector3.new(0,.7,0)));m:SetAttribute('LootKind','Supply');m:SetAttribute('LootItem',id);m:SetAttribute('SurvivalFixture',true);m:SetAttribute('LabRespawn',true);m.Parent=loot
 local tag=Instance.new('BillboardGui');tag.Name='SupplyLabel';tag.Size=UDim2.fromOffset(180,40);tag.StudsOffset=Vector3.new(0,1.15,0);tag.AlwaysOnTop=false;tag.MaxDistance=35;tag.Parent=m.PrimaryPart
 local text=Instance.new('TextLabel');text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text=C.Items[id].Name;text.TextColor3=C.Items[id].Color;text.Font=Enum.Font.GothamBold;text.TextSize=14;text.Parent=tag
end
for index,id in {'Blue','Purple'} do
 local def=C.Backpacks[index+1];local pos=origin+Vector3.new(10+(index-1)*5,0,13)
 local ray=workspace:Raycast(pos+Vector3.new(0,30,0),Vector3.new(0,-70,0));if ray then pos=Vector3.new(pos.X,ray.Position.Y+.2,pos.Z) end
 plate(id..'BackpackPedestal',pos,def.Color)
 local model=V.backpack(id);model:PivotTo(CFrame.new(pos+Vector3.new(0,.75,0)))
 model:SetAttribute('LootKind','Backpack');model:SetAttribute('LootItem',id);model:SetAttribute('SurvivalFixture',true);model:SetAttribute('LabRespawn',true);model.Parent=loot
 local tag=Instance.new('BillboardGui');tag.Name='BackpackLabel';tag.Size=UDim2.fromOffset(210,40);tag.StudsOffset=Vector3.new(0,1,0);tag.MaxDistance=35;tag.Parent=model.PrimaryPart
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.Text=def.Name..' • '..def.Slots..' slots';label.TextColor3=def.Color;label.Font=Enum.Font.GothamBold;label.TextSize=14;label.Parent=tag
end
-- A clearly labelled, opt-in shield/health test prompt, never an ambient hazard.
local p=plate('DamageTest',origin+Vector3.new(5,0,8),Color3.fromRGB(255,105,105))
local prompt=Instance.new('ProximityPrompt');prompt.Name='DamageTest';prompt.ActionText='Test: take 25 damage';prompt.ObjectText='Shield / healing test';prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.HoldDuration=.5;prompt.MaxActivationDistance=7;prompt.Parent=p
temp:Destroy()
return 'Created four supplies, blue/purple backpack upgrades and labelled damage test'

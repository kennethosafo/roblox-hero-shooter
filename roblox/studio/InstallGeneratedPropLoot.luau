-- Replaces only supply/backpack/ammo presentation. Preserve original quantities/rules.
local F=game.ReplicatedStorage.HeroWeapons
local temp=Instance.new('Folder');temp.Name='GeneratedPropInstallModules';temp.Parent=game.ServerStorage
for _,name in {'SurvivalConfig','GeneratedPropVisual','SupplyVisual'} do local m=F[name]:Clone();m.Parent=temp end
local V=require(temp.SupplyVisual);local config=require(temp.SurvivalConfig)
local archive=game.ServerStorage:FindFirstChild('ArchivedSimplePropLoot') or Instance.new('Folder');archive.Name='ArchivedSimplePropLoot';archive.Parent=game.ServerStorage
local changed={}
for _,old in workspace.WeaponLoot:GetChildren() do
 local kind=old:GetAttribute('LootKind');local item=old:GetAttribute('LootItem');local m
 if kind=='Supply' then m=V.build(item) elseif kind=='Backpack' then m=V.backpack(item) elseif kind=='Ammo' then m=V.ammo(item) end
 if not m then continue end
 local pivot=old:GetPivot();m.Name=old.Name
 for k,value in old:GetAttributes() do m:SetAttribute(k,value) end
 m:PivotTo(pivot);old.Parent=archive;m.Parent=workspace.WeaponLoot
 local gui=Instance.new('BillboardGui');gui.Name='GeneratedLootLabel';gui.Size=UDim2.fromOffset(200,34);local _,size=m:GetBoundingBox();gui.StudsOffset=Vector3.new(0,size.Y/2+.35,0);gui.MaxDistance=24;gui.Parent=m.PrimaryPart
 local t=Instance.new('TextLabel');t.Size=UDim2.fromScale(1,1);t.BackgroundTransparency=1;t.Text=kind=='Supply' and config.Items[item].Name or kind=='Backpack' and item..' backpack' or item..' ammo';t.TextColor3=Color3.fromRGB(222,238,246);t.Font=Enum.Font.GothamMedium;t.TextSize=13;t.Parent=gui
 table.insert(changed,{name=m.Name,kind=kind,item=item,generated=m:GetAttribute('GeneratedProp'),amount=m:GetAttribute('Amount')})
end
temp:Destroy();return changed

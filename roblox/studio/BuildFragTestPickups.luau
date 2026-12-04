-- Re-runnable near-spawn frag supply station; uses the normal inventory/loot path.
local loot=workspace:WaitForChild('WeaponLoot')
local visual=require(game.ReplicatedStorage.HeroWeapons.SupplyVisual)
local spawn=workspace:FindFirstChildWhichIsA('SpawnLocation',true);assert(spawn,'Spawn missing')
for _,m in loot:GetChildren()do if m:GetAttribute('FragTestPickup')then m:Destroy()end end
local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={loot}
for i=1,6 do
 local pos=spawn.Position+Vector3.new((i-3.5)*1.5,0,-6)
 local hit=workspace:Raycast(pos+Vector3.new(0,4,0),Vector3.new(0,-18,0),rp)
 local m=visual.build('FragGrenade');m.Name='TestFrag'..i
 local _,size=m:GetBoundingBox();local y=hit and hit.Position.Y or spawn.Position.Y-spawn.Size.Y/2
 m:PivotTo(CFrame.new(pos.X,y+size.Y/2+.08,pos.Z))
 m:SetAttribute('LootKind','Supply');m:SetAttribute('LootItem','FragGrenade');m:SetAttribute('LabRespawn',true);m:SetAttribute('FragTestPickup',true)
 local tag=Instance.new('BillboardGui');tag.Name='FragTestLabel';tag.Size=UDim2.fromOffset(150,40);tag.StudsOffset=Vector3.new(0,1,0);tag.MaxDistance=35;tag.Parent=m.PrimaryPart
 local text=Instance.new('TextLabel');text.Size=UDim2.fromScale(1,1);text.BackgroundTransparency=1;text.Text='FRAG • F TO PICK UP';text.TextColor3=Color3.fromRGB(225,235,185);text.Font=Enum.Font.GothamBold;text.TextSize=12;text.Parent=tag
 m.Parent=loot
end
return 'Six respawning frag pickups in front of spawn'

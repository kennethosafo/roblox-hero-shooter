-- Replace only the rejected 4x and add 6x. The liked 1x/2x remain byte-for-byte
-- unchanged. Native geometry only; no uploads or generation services.
local f=game.ReplicatedStorage.HeroWeapons
local Scope=require(f.WeaponScope)
for _,id in {'Scope4x','Scope6x'} do
 local old=f.AttachmentModels:FindFirstChild(id..'_Rifle')
 local model=Scope.model(id);model.Parent=f.AttachmentModels
 if old then old:Destroy() end
 local loot=workspace.WeaponLoot
 local existing=loot:FindFirstChild(id)
 local cf=existing and existing:GetPivot() or CFrame.new(-4,1.2,43)
 local copy=model:Clone();copy.Name=id;copy:PivotTo(cf)
 copy:SetAttribute('LootKind','Attachment');copy:SetAttribute('LootItem',id);copy:SetAttribute('LabRespawn',true)
 local gui=Instance.new('BillboardGui');gui.Size=UDim2.fromOffset(190,45);gui.StudsOffset=Vector3.new(0,1.4,0);gui.MaxDistance=30;gui.Parent=copy.PrimaryPart
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,1);label.BackgroundColor3=Color3.fromRGB(18,24,31);label.BackgroundTransparency=.2;label.TextColor3=Color3.fromRGB(143,196,255);label.TextSize=13;label.Font=Enum.Font.GothamBold;label.Text=id=='Scope4x' and '4x scope' or '6x sniper scope · rifles';label.Parent=gui
 copy.Parent=loot;if existing then existing:Destroy() end;task.wait()
end
game:GetService('ChangeHistoryService'):SetWaypoint('Tubular 4x and 6x optics; preserve original 1x and 2x')
return {updated='Scope4x',added='Scope6x',preserved={'RedDot','Scope2x'}}

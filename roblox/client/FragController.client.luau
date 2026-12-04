local p=game.Players.LocalPlayer;local UIS=game:GetService('UserInputService');local F=game.ReplicatedStorage:WaitForChild('HeroWeapons')
local function captured()local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid');return h and h.Health>0 and c:GetAttribute('InputCaptured') and not p:GetAttribute('InventoryOpen') and not game:GetService('GuiService').MenuIsOpen and not UIS:GetFocusedTextBox() end
UIS.InputBegan:Connect(function(input,processed)
 if processed or not captured() then return end
 if input.KeyCode==Enum.KeyCode.Three then F.Action:FireServer('EquipFrag')
 elseif input.UserInputType==Enum.UserInputType.MouseButton1 and p.Character:GetAttribute('FragEquipped') then F.Action:FireServer('ThrowFrag',{Direction=workspace.CurrentCamera.CFrame.LookVector}) end
end)

local Run=game:GetService('RunService');local Flight=require(F.FragTrajectory)
local indicator=require(F.ThrowPreview).new('FragThrowPreview')
Run:BindToRenderStep('FragAimPreview',Enum.RenderPriority.Camera.Value+6,function()
 local c=p.Character;local head=c and c:FindFirstChild('Head')
 if not captured() or not head or not c:GetAttribute('FragEquipped') or c:GetAttribute('InspectRig')then indicator:hide();return end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude
 rp.FilterDescendantsInstances={c,workspace.CurrentCamera,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities')}
 local points,target,valid=Flight.predict(head.Position,workspace.CurrentCamera.CFrame.LookVector,rp)
 local ground=workspace:Raycast(target+Vector3.new(0,.4,0),Vector3.new(0,-3,0),rp)
 indicator:update(points,ground and ground.Position or target,valid,ground and ground.Normal or Vector3.yAxis,1)
 indicator.Model:SetAttribute('Detonation',target)
end)

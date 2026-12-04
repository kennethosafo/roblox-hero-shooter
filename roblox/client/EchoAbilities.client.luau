local Players=game:GetService('Players');local UIS=game:GetService('UserInputService');local Run=game:GetService('RunService');local Gui=game:GetService('GuiService')
local p=Players.LocalPlayer;local F=game.ReplicatedStorage:WaitForChild('HeroAbilities');local C=require(F.EchoConfig)
local gui=Instance.new('ScreenGui');gui.Name='EchoControlHint';gui.ResetOnSpawn=false;gui.Parent=p:WaitForChild('PlayerGui')
local hint=Instance.new('TextLabel');hint.BackgroundTransparency=1;hint.AnchorPoint=Vector2.new(.5,.5);hint.Position=UDim2.fromScale(.5,.59);hint.Size=UDim2.fromOffset(340,30);hint.Font=Enum.Font.GothamMedium;hint.TextSize=14;hint.TextColor3=Color3.fromRGB(151,240,255);hint.TextStrokeTransparency=.6;hint.Visible=false;hint.Parent=gui
local target
local function allowed()
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 return c and c:GetAttribute('HeroId')=='Echo'and h and h.Health>0 and c:GetAttribute('InputCaptured')and not c:GetAttribute('UsingSupply')and not c:GetAttribute('FragEquipped')and not p:GetAttribute('InventoryOpen')and not Gui.MenuIsOpen and not UIS:GetFocusedTextBox()
end
Run:BindToRenderStep('EchoDecoyTarget',Enum.RenderPriority.Camera.Value+4,function()
 target=nil;hint.Visible=false;if not allowed()then return end
 local folder=workspace:FindFirstChild('EchoDecoys');local cam=workspace.CurrentCamera;if not folder or not cam then return end
 local score=.97;local query=RaycastParams.new();query.FilterType=Enum.RaycastFilterType.Exclude;query.FilterDescendantsInstances={p.Character,folder,workspace:FindFirstChild('WeaponLoot'),workspace:FindFirstChild('MiasmaAbilities'),workspace:FindFirstChild('VanguardAbilities')}
 for _,m in folder:GetChildren()do
  local r=m:FindFirstChild('HumanoidRootPart');if not r or m:GetAttribute('OwnerId')~=p.UserId or m:GetAttribute('DecoyKind')~='Tactical'then continue end
  local delta=r.Position-cam.CFrame.Position;local dot=delta.Magnitude>.1 and cam.CFrame.LookVector:Dot(delta.Unit)or 0
  if delta.Magnitude<C.Tactical.ControlRange and dot>score and not workspace:Raycast(cam.CFrame.Position,delta,query)then score=dot;target=m end
 end
 if target then hint.Text=target:GetAttribute('Mimicking')and 'T  ·  Stop mimic control'or 'T  ·  Control decoy';hint.Visible=true end
end)
UIS.InputBegan:Connect(function(input,processed)
 if processed or not allowed()then return end
 if input.KeyCode==Enum.KeyCode.Q then F.EchoAction:FireServer('Tactical')
 elseif input.KeyCode==Enum.KeyCode.Z then F.EchoAction:FireServer('Ultimate')
 elseif input.KeyCode==Enum.KeyCode.T and target then F.EchoAction:FireServer('Toggle',{Target=target,Direction=workspace.CurrentCamera.CFrame.LookVector})end
end)
-- Mimic firing is a replicated visual/audio bluff; it never sends Fire or damage.
local effects=require(game.ReplicatedStorage.HeroWeapons.WeaponEffects)
local weapons=require(game.ReplicatedStorage.HeroWeapons.WeaponConfig)
game.ReplicatedStorage.HeroWeapons.Shot.OnClientEvent:Connect(function(data)
 if type(data)~='table'or typeof(data.Player)~='Instance'or not data.Player:IsA('Player')then return end
 local folder=workspace:FindFirstChild('EchoDecoys');if not folder then return end
 for _,m in folder:GetChildren()do
  if m:GetAttribute('Mimicking')and m:GetAttribute('OwnerId')==data.Player.UserId then
   local gun=m:FindFirstChild('EquippedWeapon');local def=weapons.Weapons[data.WeaponId]
   if gun and def then effects.muzzle(gun,def,data.Quiet,true)end
  end
 end
end)

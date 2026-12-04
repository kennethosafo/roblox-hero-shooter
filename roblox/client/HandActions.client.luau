-- Camera items and simple arm-end targets. No hero hand mesh/skin dependency.
local p=game.Players.LocalPlayer;local Run=game:GetService('RunService')
local F=game.ReplicatedStorage:WaitForChild('HeroWeapons');local Config=require(F.SurvivalConfig)
local Visual=require(F.SupplyVisual);local Profiles=require(F.FirstPersonItemPoses)
local prop,id,started,lastCharacter
local function clear(c)
 if prop then prop:Destroy();prop=nil end;id=nil
 if c then c:SetAttribute('HandActionActive',nil);c:SetAttribute('HandActionLeftGrip',nil);c:SetAttribute('HandActionRightGrip',nil) end
end
p.CharacterAdded:Connect(function()clear(lastCharacter)end)
Run:BindToRenderStep('HeroHandActions',Enum.RenderPriority.Camera.Value+3,function()
 local c=p.Character;if not c then clear(lastCharacter);return end;lastCharacter=c
 local h=c:FindFirstChildOfClass('Humanoid');local item=c:GetAttribute('UsingSupply')or(c:GetAttribute('FragEquipped')and'FragGrenade')
 if not h or h.Health<=0 or c:GetAttribute('MovementState')=='Zipline' or not item or not Profiles[item] or not c:GetAttribute('InputCaptured') or p:GetAttribute('InventoryOpen') or c:GetAttribute('InspectRig')then clear(c);return end
 local profile=Profiles[item]
 if id~=item then
  clear(c);id=item;prop=Visual.build(item);prop.Name='HandActionItem'
  local _,size=prop:GetBoundingBox();prop:ScaleTo(prop:GetScale()*profile.Height/size.Y);started=os.clock()
 end
 prop.Parent=workspace.CurrentCamera
 local t=os.clock()-started;local entry=math.clamp(t/.22,0,1);entry=entry*entry*(3-2*entry)
 local base=workspace.CurrentCamera.CFrame*CFrame.new(0,-(1-entry)*.6,0)*profile.Frame
 prop:PivotTo(base);c:SetAttribute('HandActionActive',true)
 local left=profile.Left and base*profile.Left or nil
 local right=base*profile.Right
 if Config.Items[item].Kind=='Shield' then
  right*=CFrame.new(math.sin(t*4)*.025,math.sin(t*4)*.012,0)
 elseif item~='FragGrenade'then
  right*=CFrame.new(0,0,math.sin(t*5)*.025)
 end
 c:SetAttribute('HandActionLeftGrip',left);c:SetAttribute('HandActionRightGrip',right)
 prop:SetAttribute('Action',item)
end)

-- Play-only observer measurement after the production client pose solver/physics step.
local p=game.Players.LocalPlayer;local F=game.ReplicatedStorage.HeroWeapons;local H=require(F.CharacterHolding);local B=require(F.WeaponHandling)
local results={};local frames=0
local con=game:GetService('RunService').PostSimulation:Connect(function()
 local c=p.Character;local label=c and c:GetAttribute('HoldingQAState');if not label then return end
 local item=H.item(c);local gun=c:FindFirstChild('EquippedWeapon');local left,right
 if item then local base,t=H.itemFrame(c,item);left,right=H.contacts(base,item,t)
 elseif gun then right=B.bodyGrip(c,B.Blade and -B.Blade or nil);local root=gun.PrimaryPart;local base=right*root.GripPoint.CFrame:Inverse();local support=root:FindFirstChild('LeftGripPoint') or root:FindFirstChild('WorldSupportPoint') or root.SupportPoint;left=base*support.CFrame;if not root:FindFirstChild('LeftGripPoint') and root:GetAttribute('SupportStyle')=='Underbarrel' then left*=CFrame.Angles(0,0,math.pi/2)end end
 if not right then return end
 local row=results[label] or {samples=0,maxError=0};results[label]=row;row.samples+=1
 row.gripErrors=row.gripErrors or 0
 for _,side in {'Left','Right'}do
  local expected=(item and side=='Right') or (not item and gun~=nil)
  if c[side..'Hand']:GetAttribute('WeaponGripPose')~=(expected and 'Closed' or 'Relaxed')then row.gripErrors+=1 end
 end
 for side,target in {Left=left,Right=right}do local actual=c[side..'Hand'].CFrame*B.contact(c[side..'Hand']);row.maxError=math.max(row.maxError,(actual.Position-target.Position).Magnitude)end
 frames+=1
 p:SetAttribute('HoldingQAResults',game.HttpService:JSONEncode(results))
end)
task.delay(30,function()con:Disconnect()end)

-- Called after real-player locomotion/holding. Never changes real player joints.
local E={};local Players=game:GetService('Players');local W=require(game.ReplicatedStorage.HeroMovement.WorldLocomotion)
local H=require(game.ReplicatedStorage.HeroWeapons.CharacterHolding);local P=require(game.ReplicatedStorage.HeroMovement.HeroPosture)
local cache=setmetatable({},{__mode='k'})
function E.step(dt)
 local folder=workspace:FindFirstChild('EchoDecoys');if not folder then return end
 for _,c in folder:GetChildren()do
  local r=c:FindFirstChild('HumanoidRootPart');local h=c:FindFirstChildOfClass('Humanoid');if not r or not h then continue end
  local data=cache[c];if not data then data={};cache[c]=data end
  local mine=c:GetAttribute('OwnerId')==Players.LocalPlayer.UserId
  for _,v in c:GetDescendants()do
   if v:IsA('BasePart')and not data[v]then
    data[v]=true
    if mine and v.Name~='HumanoidRootPart'then v.LocalTransparencyModifier=.40;v.Color=v.Color:Lerp(Color3.fromRGB(83,233,255),.6)end
   end
  end
  if mine and not data.Highlight then
   local light=Instance.new('Highlight');light.Name='OwnerHologram';light.FillColor=Color3.fromRGB(67,213,255);light.FillTransparency=.70;light.OutlineColor=Color3.fromRGB(144,246,255);light.OutlineTransparency=.25;light.DepthMode=Enum.HighlightDepthMode.Occluded;light.Parent=c;data.Highlight=light
  end
  local joints=P.joints(c)
  for _,j in joints do j.Transform=CFrame.identity end
  local owner=Players:GetPlayerByUserId(c:GetAttribute('OwnerId')or 0);local source=owner and owner.Character
  if c:GetAttribute('Mimicking')and source then
   for n,j in P.joints(source)do if joints[n]then joints[n].Transform=j.Transform;if n=='ActionItemHold'then joints[n].C0=j.C0 end end end
  else
   local velocity=c:GetAttribute('DecoyVelocity')or Vector3.zero;local state=c:GetAttribute('MovementState')or 'Idle'
   local targets=W.step(c,r.CFrame:VectorToObjectSpace(velocity),state,c:GetAttribute('DecoyGrounded')~=false,dt,h.HipHeight)
   if targets then for n,t in targets do if joints[n]then joints[n].Transform=t end end end
   H.apply(c)
  end
 end
end
return E

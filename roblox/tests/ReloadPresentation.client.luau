-- Play-only observer for repeated reload recovery on every weapon.
local p=game.Players.LocalPlayer;local f=game.ReplicatedStorage.HeroWeapons
local remote=f:WaitForChild('ReloadPresentationQA');local rows={};local base={}
local result=Instance.new('StringValue');result.Name='ReloadPresentationResults';result.Parent=p.PlayerScripts
local function snapshot(model)
 local out={};for _,part in model:GetDescendants() do if part:IsA('BasePart') then
  out[part.Name]={CF=model.PrimaryPart.CFrame:ToObjectSpace(part.CFrame),Alpha=part.Transparency}
 end end;return out
end
remote.OnClientEvent:Connect(function(action,uid,cycle)
 task.wait(.4)
 local camera=workspace.CurrentCamera;local model=camera:FindFirstChild('HeroFirstPersonWeapon');local c=p.Character
 local row={uid=uid,cycle=cycle or 0}
 if not model or not c:GetAttribute('InputCaptured') then row.error='Visible weapon/capture missing'
 elseif action=='Capture' then base[uid]=snapshot(model)
 else
  local now=snapshot(model);local position,angle,alpha=0,0,0
  for name,b in base[uid] or {} do
   local a=now[name];if not a then row.error='Missing part '..name;break end
   local delta=b.CF:ToObjectSpace(a.CF);local _,r=delta:ToAxisAngle();position=math.max(position,delta.Position.Magnitude);angle=math.max(angle,math.abs(r));alpha=math.max(alpha,math.abs(b.Alpha-a.Alpha))
  end
  row.maxPartPositionDrift=position;row.maxPartAngleDrift=angle;row.maxTransparencyDrift=alpha
  local arms=camera:FindFirstChild('HeroFirstPersonArms');row.forearmsOpaque=arms~=nil
  if arms then
   for _,side in {'Right','Left'} do
    local lower=arms[side..'LowerArm'];row.forearmsOpaque=row.forearmsOpaque and lower.Transparency==0 and lower.DoubleSided
    local cap=arms:FindFirstChild(side..'SleeveLining');row.forearmsOpaque=row.forearmsOpaque and cap~=nil and cap.Transparency==0
   end
   row.rightContactError=(arms.RightHand.RightGripAttachment.WorldPosition-c:GetAttribute('WeaponRightGrip').Position).Magnitude
   row.leftContactError=(arms.LeftHand.LeftGripAttachment.WorldPosition-c:GetAttribute('WeaponLeftGrip').Position).Magnitude
  end
  table.insert(rows,row)
 end
 result.Value=game.HttpService:JSONEncode({rows=rows});remote:FireServer(uid,action,cycle,row.error)
end)

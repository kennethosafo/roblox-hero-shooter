-- Playtest-only observer. Real State events drive the actual weapon controller.
local F=game.ReplicatedStorage.HeroWeapons
local C=require(F.WeaponConfig)
local H=require(F.WeaponHandling)
local p=game.Players.LocalPlayer
local result=Instance.new('StringValue');result.Name='WeaponPresentationResults';result.Parent=p.PlayerScripts
local ack=F:WaitForChild("PresentationAck")
local rows={};local pending=0;local seen={}
local function publish()result.Value=game:GetService('HttpService'):JSONEncode({cases=rows,pending=pending})end
F.State.OnClientEvent:Connect(function(data)
 local gun=data.Slots and data.Slots[data.Active]
 if not gun or not string.find(gun.Uid,'MountCheck_',1,true) or seen[gun.Uid] then return end
 seen[gun.Uid]=true
 pending+=1
 task.spawn(function()
  local started=os.clock()
  repeat task.wait(.03) until (p.Character:GetAttribute('InputCaptured')==true and workspace.CurrentCamera:FindFirstChild('HeroFirstPersonWeapon')) or os.clock()-started>12
  task.wait(.7)
  local camera=workspace.CurrentCamera;local m=camera:FindFirstChild('HeroFirstPersonWeapon');local c=p.Character
  local row={id=gun.Id,optic=gun.Attachments.Optic or 'Iron',uid=gun.Uid}
  if not m or m:GetAttribute('WeaponId')~=gun.Id then row.error='Visual missing or wrong gun'
  else
   local a=m.PrimaryPart.AimPoint;local viewport=camera.ViewportSize;local v,inView=camera:WorldToViewportPoint(a.WorldPosition)
   row.sightErrorPixels=(Vector2.new(v.X,v.Y)-viewport/2).Magnitude;row.inView=inView;row.fov=camera.FieldOfView
   local zoom=gun.Attachments.Optic and C.Attachments[gun.Attachments.Optic].Zoom or 1
   row.expectedFov=math.deg(2*math.atan(math.tan(math.rad(C.BaseAimFOV/2))/zoom))
   row.muzzleInFront=camera.CFrame:PointToObjectSpace(m.PrimaryPart.MuzzleMount.WorldPosition).Z<0
   row.magazineParts=0;for _,part in m:GetDescendants() do if part:IsA('MeshPart') and part.Name:lower():find('_mag',1,true) then row.magazineParts+=1 end end
   local arms=camera:FindFirstChild('HeroFirstPersonArms')
   if arms then
    row.rightGripError=((arms.RightHand.CFrame*H.contact(arms.RightHand)).Position-c:GetAttribute('WeaponRightGrip').Position).Magnitude
    row.leftGripError=((arms.LeftHand.CFrame*H.contact(arms.LeftHand)).Position-c:GetAttribute('WeaponLeftGrip').Position).Magnitude
    row.originalGloves=arms.RightHand.MeshId==c.RightHand.MeshId and arms.LeftHand.MeshId==c.LeftHand.MeshId
    row.closedGloves=arms.RightHand:GetAttribute('WeaponGripPose')=='Closed' and arms.LeftHand:GetAttribute('WeaponGripPose')=='Closed'
   end
  end
  table.insert(rows,row);pending-=1;publish();ack:FireServer(gun.Uid)
 end)
end)
publish()

-- Shared spatial conventions: source meshes point down local -Z.
local Handling={Scale=.65,HipOffset=Vector3.new(.46,-1.08,-.95),HipRotation=CFrame.Angles(math.rad(10),math.rad(8),0),AimDistance=.9}
-- Native grip attachments describe the glove's diagonal bind pose. A yaw-only
-- wrist correction cannot align the palm or the fingers on this generated rig.
function Handling.contact(hand)
 local a=hand:FindFirstChild(hand.Name:gsub('Hand$','GripAttachment'))
 return a and a.CFrame*CFrame.Angles(math.pi/2,0,0) or CFrame.identity
end
function Handling.handFrame(hand,contactFrame)
 return contactFrame*Handling.contact(hand):Inverse()
end
function Handling.supportFrame(root)
 local style=root:GetAttribute('SupportStyle') or 'Underbarrel'
 return root.SupportPoint.WorldCFrame*(style=='Underbarrel' and CFrame.Angles(0,0,math.pi/2) or CFrame.identity)
end
-- Third-person rifle hold measured on the re-proportioned Miasma v2 rig (Blender pose
-- test with the real AR_L): grip ahead of the right chest, just below shoulder height.
-- Blade turns the chest so the support shoulder comes forward; `unblade` cancels that
-- yaw here so the gun still points where the hips face.
Handling.BodyGripOffset=Vector3.new(.40,-.40,-1.08)
Handling.BodyAimOffset=Vector3.new(.40,-.26,-1.05)
Handling.Blade=math.rad(-20)
function Handling.bodyGrip(character,unblade)
 local t=character.UpperTorso
 local r,l=t:FindFirstChild('RightShoulderRigAttachment'),t:FindFirstChild('LeftShoulderRigAttachment')
 local centre=r and l and (r.WorldPosition+l.WorldPosition)/2 or t.Position
 local hip=character:GetAttribute('BodyGripOffset')or Handling.BodyGripOffset
 local aim=character:GetAttribute('BodyAimOffset')or Handling.BodyAimOffset
 return CFrame.new(centre)*t.CFrame.Rotation*CFrame.Angles(0,unblade or 0,0)*CFrame.new(character:GetAttribute('WeaponAiming')and aim or hip)
end
function Handling.markers(root,scale)
 scale=scale or 1
 local function frame(name)return CFrame.new(root[name].Position*scale)*root[name].CFrame.Rotation end
 local markers={Grip=frame('GripPoint'),Aim=frame('AimPoint'),Muzzle=frame('MuzzleMount')}
 if root:FindFirstChild('LeftMuzzleMount') then markers.LeftMuzzle=frame('LeftMuzzleMount') end
 -- Fit the entire silhouette, including a tall stock, below the sight line.
 -- The same pose is used for server muzzles and the visible camera weapon.
 local points={};local rear=-math.huge
 local grip=markers.Grip.Position
 for _,part in root.Parent:GetDescendants() do if part:IsA('BasePart') and (part:GetAttribute('RestTransparency') or part.Transparency)<.99 then
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local raw=root.CFrame:PointToObjectSpace(part.CFrame*Vector3.new(x*part.Size.X/2,y*part.Size.Y/2,z*part.Size.Z/2))*scale
   local point=Handling.HipRotation:VectorToWorldSpace(raw-grip)
   table.insert(points,point);rear=math.max(rear,point.Z)
  end end end
 end end
 markers.HipLead=math.max(0,rear+Handling.HipOffset.Z+1.0)
 local drop=0
 for _,point in points do
  local posed=point+Handling.HipOffset-Vector3.new(0,0,markers.HipLead)
  drop=math.max(drop,posed.Y-.06*posed.Z)
 end
 markers.HipDrop=math.max(0,drop)
 return markers
end
function Handling.frame(camera,markers,blend,extra)
 local hip=CFrame.new(Handling.HipOffset-Vector3.new(0,markers.HipDrop or 0,markers.HipLead or 0))*Handling.HipRotation*(extra or CFrame.identity)*markers.Grip:Inverse()
 local ads=CFrame.new(0,0,-Handling.AimDistance)*markers.Aim:Inverse()
 return camera*hip:Lerp(ads,math.clamp(blend,0,1))
end
-- A moving client's current camera can lead its replicated body along travel.
-- Allow a bounded longitudinal lead, never a wider sideways peek or wall bypass.
function Handling.validOrigin(head,origin,velocity,maxSpeed,leadSeconds)
 local delta=origin-head
 if math.abs(delta.Y)>2.25 then return false end
 local flat=Vector3.new(delta.X,0,delta.Z);local travel=Vector3.new(velocity.X,0,velocity.Z)
 if travel.Magnitude<.1 then return flat.Magnitude<=.8 end
 local along=flat:Dot(travel.Unit);local sideways=flat-travel.Unit*along
 return sideways.Magnitude<=.8 and along>=-.8 and along<=.8+math.min(travel.Magnitude,maxSpeed)*leadSeconds
end
function Handling.params(character,camera)
 local p=RaycastParams.new();p.FilterType=Enum.RaycastFilterType.Exclude
 local ignored={character};if camera then table.insert(ignored,camera) end
 local loot=workspace:FindFirstChild('WeaponLoot');if loot then table.insert(ignored,loot) end
 p.FilterDescendantsInstances=ignored;return p
end
function Handling.obstruction(camera,gunFrame,markers,params)
 local required,nearest=0,nil
 for _,marker in {markers.Muzzle,markers.LeftMuzzle} do
  local delta=(gunFrame*marker).Position-camera.Position
  if delta.Magnitude<.02 then return 1 end
  local hit=workspace:Spherecast(camera.Position,.14,delta,params)
  if hit then
   local value=math.clamp((delta.Magnitude-hit.Distance+.15)/math.max(.5,delta.Magnitude),0,1)
   if value>required then required=value;nearest=hit end
  end
 end
 return required,nearest
end
function Handling.clearOfPlane(model,point,normal)
 for _,part in model:GetDescendants() do if part:IsA('BasePart') and (part:GetAttribute('RestTransparency') or 0)<.99 then
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local corner=part.CFrame*Vector3.new(x*part.Size.X/2,y*part.Size.Y/2,z*part.Size.Z/2)
   if (corner-point):Dot(normal)<.025 then return false end
  end end end
 end end
 return true
end
return Handling

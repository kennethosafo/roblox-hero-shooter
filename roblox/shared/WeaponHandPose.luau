-- Authored closed-grip variant of the original glove, with original UVs,
-- materials and body-chain skin weights. This is a baked curl, not a finger rig.
-- Uses baked project-owned MeshParts. No runtime mesh editing, new permissions,
-- external generation service, or per-frame mesh allocation.
local HandPose={}
local records=setmetatable({},{__mode='k'})
local sourceMeshes={Right='rbxassetid://138649458442466',Left='rbxassetid://121965161678626'}
local poses=script.Parent:WaitForChild('GloveGripPoses')
function HandPose.prepareRig(copy,source)
 -- A character can already be gripping when the FPS rig is cloned.
 for _,side in {'Right','Left'} do
  local from=source:FindFirstChild(side..'Hand');local to=copy:FindFirstChild(side..'Hand')
  local record=from and records[from]
  if to and record then local texture=to.TextureContent;to:ApplyMesh(record.Original);to.TextureContent=texture end
 end
end
function HandPose.set(rig,closed)
 for _,side in {'Right','Left'} do
  local hand=rig:FindFirstChild(side..'Hand')
  if not hand or not hand:IsA('MeshPart') then continue end
  if hand:GetAttribute('GloveStyle')=='Rounded' then hand:SetAttribute('WeaponGripPose','Rounded');continue end
  local record=records[hand]
  if not record then
   local original=hand:Clone();original.Parent=nil
   local fitted=poses:FindFirstChild('V3'..side)
   local pose=fitted and fitted:GetAttribute('OriginalMesh')==original.MeshId and fitted or (original.MeshId==sourceMeshes[side] and poses:FindFirstChild(side))
   record={Original=original,Closed=false,Pose=pose};records[hand]=record
   hand.Destroying:Once(function() original:Destroy();records[hand]=nil end)
  end
  local request=type(closed)=='table' and closed[side] or type(closed)~='table' and closed
  local desired=not not (request and record.Pose)
  if desired~=record.Closed then
   local texture=hand.TextureContent
   hand:ApplyMesh(desired and record.Pose or record.Original)
   hand.TextureContent=texture;record.Closed=desired
  end
  hand:SetAttribute('WeaponGripPose',record.Closed and 'Closed' or 'Relaxed')
 end
end
return HandPose

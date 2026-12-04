local Config=require(script.Parent.WeaponConfig)
local Fits=require(script.Parent.WeaponFit)
local Visual={}
function Visual.build(id,attachments)
 local def=assert(Config.Weapons[id]);local models=script.Parent:FindFirstChild('Models')
 local template=models and models:FindFirstChild(id)
 if not template then return nil end
 local model=template:Clone();local root=model.PrimaryPart
 model:SetAttribute('WeaponId',id)
 -- Fit to the pistol-grip mesh, not the trigger's centre.
 local pistolGrip=model:FindFirstChild(id..'_Grip',true)
 if pistolGrip and pistolGrip:IsA('BasePart') then
  root.GripPoint.Position=root.CFrame:PointToObjectSpace(pistolGrip.Position)
 elseif not model:GetAttribute('ReviewCandidate') then
  root.GripPoint.Position+=Vector3.new(0,-.12,.17)
 end
 local guard=model:FindFirstChild(id..'_BarrelGuard',true)
 if def.Class=='Pistol' then
  root.SupportPoint.Position=root.GripPoint.Position+Vector3.new(-.12,-.03,.02)
  root:SetAttribute('SupportStyle','Pistol')
 elseif guard and guard:IsA('BasePart') then
  local localCF=root.CFrame:ToObjectSpace(guard.CFrame)
  root.SupportPoint.Position=localCF.Position+Vector3.new(0,-guard.Size.Y*.48,guard.Size.Z*.4)
  root:SetAttribute('SupportStyle','Underbarrel')
 elseif not model:GetAttribute('RefreshActive') then
  root.SupportPoint.Position=root.GripPoint.Position+Vector3.new(0,.2,-.45)
  root:SetAttribute('SupportStyle','Underbarrel')
 end
 local fit=Fits[id]
 if fit then root.SupportPoint.Position=fit.Support;root:SetAttribute('SupportStyle','Underbarrel') end
 for slot,attachmentId in attachments or {} do
  local item=Config.Attachments[attachmentId]
  if not Config.canAttach(id,attachmentId) then continue end
  local suffix=def.Class=='Pistol' and '_Pistol' or '_Rifle'
  local source=script.Parent.AttachmentModels:FindFirstChild(attachmentId..suffix)
  local mount=root:FindFirstChild(slot..'Mount')
  if source and mount then
   local copy=source:Clone();copy.Name='Equipped'..slot;copy:PivotTo(mount.WorldCFrame);copy.Parent=model
   if slot=='Optic' then
    local lens=nil
    for _,p in copy:GetDescendants() do if p:IsA('BasePart') and p.Name:lower():find('lens',1,true) then p.Transparency=.96;if not lens or p.Position.Z>lens.Position.Z then lens=p end end end
    local cf,size=copy:GetBoundingBox();local centre=lens and lens.Position or cf.Position+Vector3.new(0,size.Y*.05,0)
    root.AimPoint.Position=root.CFrame:PointToObjectSpace(centre)
    for _,p in model:GetDescendants() do if p:IsA('BasePart') and p.Name:find('_Sight',1,true) and not p:IsDescendantOf(copy) then p.Transparency=1 end end
   elseif slot=='Muzzle' then
    local tip=mount.Position.Z
    for _,p in copy:GetDescendants() do if p:IsA('BasePart') then
     for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do local point=root.CFrame:PointToObjectSpace(p.CFrame*Vector3.new(x*p.Size.X/2,y*p.Size.Y/2,z*p.Size.Z/2));tip=math.min(tip,point.Z) end end end
    end end
    mount.Position=Vector3.new(mount.Position.X,mount.Position.Y,tip)
   elseif slot=='Grip' then
    local cf=copy:GetBoundingBox();root.SupportPoint.Position=root.CFrame:PointToObjectSpace(cf.Position);root:SetAttribute('SupportStyle','Vertical')
   end
  end
 end
 if def.Dual then
  -- Both pistols share one inventory slot and one authoritative combined magazine.
  local second=model:Clone();second.Name='AkimboLeft'
  local leftOffset=CFrame.new(-.9,0,0)
  second:PivotTo(root.CFrame*leftOffset);second.Parent=model
  local leftGrip=Instance.new('Attachment');leftGrip.Name='LeftGripPoint';leftGrip.CFrame=leftOffset*root.GripPoint.CFrame;leftGrip.Parent=root
  local leftMuzzle=Instance.new('Attachment');leftMuzzle.Name='LeftMuzzleMount';leftMuzzle.CFrame=leftOffset*root.MuzzleMount.CFrame;leftMuzzle.Parent=root
  -- Akimbo RMB focuses between the two barrels, rather than aligning a single sight.
  root.AimPoint.Position=Vector3.new(root.AimPoint.Position.X-.45,root.AimPoint.Position.Y,root.AimPoint.Position.Z)
 end
 return model
end
function Visual.muzzle(model,hand)
 local a=model and model.PrimaryPart and model.PrimaryPart:FindFirstChild(hand=='Left' and 'LeftMuzzleMount' or 'MuzzleMount')
 return a and a.WorldPosition or nil
end
function Visual.weld(model)
 local root=model.PrimaryPart
 for _,p in model:GetDescendants() do if p:IsA('BasePart') then
  p.Anchored=false;p.Massless=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
  if p~=root then local weld=Instance.new('WeldConstraint');weld.Part0=root;weld.Part1=p;weld.Parent=p end
 end end
end
return Visual

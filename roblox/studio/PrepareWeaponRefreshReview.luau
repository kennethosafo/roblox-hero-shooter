-- Review preparation only: does not change active weapon templates or loot.
-- Originals stay in ServerStorage; candidates remain separate until integration.
assert(game.PlaceId==126676433392842,'Wrong place')
local CS=game:GetService('CollectionService')
local SS=game:GetService('ServerStorage')
local function folder(parent,name)
 local v=parent:FindFirstChild(name)
 if not v then v=Instance.new('Folder');v.Name=name;v.Parent=parent end
 assert(v:IsA('Folder'),name..' is not a Folder');return v
end
local sources=folder(folder(SS,'GeneratedWeaponSources'),'WeaponRefreshOriginals')
local candidates=folder(SS,'WeaponRefreshCandidates')
assert(not workspace:FindFirstChild('WeaponRefreshReview'),'Review already exists; inspect before rebuilding')
local definitions={
 {Id='AR_L',Length=3.5,Tag='Assistant-79df42b2-1e3b-4a69-ac5a-dafbd8731d21',Asset=90471798088690},
 {Id='AR_M',Length=3.3,Tag='Assistant-149d93f1-94cd-44ce-9ee3-f293564de85e',Asset=137993274309987},
 {Id='AR_N',Length=3.8,Tag='Assistant-2e3df82a-b674-4d82-88dd-7509a2fe76ac',Asset=136357018044698},
 {Id='AR_O',Length=3.2,Tag='Assistant-a8909a4d-5f29-4853-9292-7c4955feb603',Asset=99669741795450},
 {Id='AR_P',Length=3.4,Tag='Assistant-29dea797-c83b-4952-b4a8-c6e888637b27',Asset=83473053005445},
 {Id='SMG_F',Length=2.5,Tag='Assistant-973203ad-8c6a-4494-9b9d-3b64fecb0625',Asset=98240006384544},
 {Id='SMG_H',Length=2.6,Tag='Assistant-ef1612cf-80a4-4174-9b91-f352cd8ea047',Asset=81665275712236},
 {Id='Pistol_G',Length=1.45,Tag='Assistant-590079a3-a54d-47b9-8dda-f136b8f64f1d',Asset=70475471926791},
 {Id='SG_PUMP',Length=3.5,Tag='Assistant-547f7da9-37b4-4264-85e0-9f075cb333f7',Asset=102675690427116},
 {Id='SG_AUTO',Length=3.1,Tag='Assistant-90f34e98-c8ec-4fdc-adf0-d9ee9ab35d90',Asset=82199778086968},
 {Id='EN_HEAT',Length=3.1,Tag='Assistant-ad61c428-d4ac-47c4-a8c8-9deb041919c7',Asset=138577997089469},
 {Id='EN_BURST',Length=3.3,Tag='Assistant-a90f06dc-fee4-4947-b1ad-148f73f26602',Asset=82366439584017},
}
-- Preflight all sources before touching the scene.
local originals={}
for _,d in definitions do
 local old=sources:FindFirstChild(d.Id)
 local tagged=CS:GetTagged(d.Tag)
 local source=old
 if not source then for _,v in tagged do if v:IsA('Model') and v:IsDescendantOf(workspace) then source=v;break end end end
 assert(source,'Missing generated source '..d.Id)
 assert(not candidates:FindFirstChild(d.Id),'Candidate exists '..d.Id)
 originals[d.Id]=source
end
local review=Instance.new('Folder');review.Name='WeaponRefreshReview'
local reports={}
local function bounds(model)
 local low=Vector3.new(math.huge,math.huge,math.huge)
 local high=-low
 for _,p in model:GetDescendants() do if p:IsA('BasePart') and p.Name~='WeaponRoot' then
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local v=p.CFrame*Vector3.new(x*p.Size.X/2,y*p.Size.Y/2,z*p.Size.Z/2)
   low=Vector3.new(math.min(low.X,v.X),math.min(low.Y,v.Y),math.min(low.Z,v.Z))
   high=Vector3.new(math.max(high.X,v.X),math.max(high.Y,v.Y),math.max(high.Z,v.Z))
  end end end
 end end
 return low,high
end
local function label(parent,text,offset)
 local gui=Instance.new('BillboardGui');gui.Name='ReviewLabel';gui.Size=UDim2.fromScale(5.5,.95)
 gui.StudsOffset=Vector3.new(0,offset or 2.6,0);gui.MaxDistance=65;gui.Parent=parent
 local t=Instance.new('TextLabel');t.Size=UDim2.fromScale(1,1);t.BackgroundColor3=Color3.fromRGB(16,24,34)
 t.BackgroundTransparency=.12;t.TextColor3=Color3.fromRGB(244,211,128);t.Font=Enum.Font.GothamMedium;t.TextSize=13;t.TextScaled=true;t.TextWrapped=true;t.Text=text;t.Parent=gui
end
for index,d in definitions do
 local source=originals[d.Id]
 local m=source:Clone();m.Name=d.Id
 for _,tag in m:GetTags() do m:RemoveTag(tag) end
 local first=m:FindFirstChildWhichIsA('BasePart',true);assert(first,'No mesh '..d.Id)
 local origin=CFrame.new(m:GetPivot().Position)*first.CFrame.Rotation
 local parts={}
 for _,p in m:GetDescendants() do
  if p:IsA('LuaSourceContainer') or p:IsA('PackageLink') then p:Destroy()
  elseif p:IsA('BasePart') then
   p.CFrame=origin:ToObjectSpace(p.CFrame);p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
   table.insert(parts,p)
  end
 end
 -- Remove only the unwanted generated scope on the review copy.
 local removedScope=false
 if d.Id=='AR_N' then local scope=m:FindFirstChild('scope_geom',true);if scope then scope:Destroy();removedScope=true end end
 local low,high=bounds(m);local centre=(low+high)/2
 local root=Instance.new('Part');root.Name='WeaponRoot';root.Size=Vector3.one*.04;root.Transparency=1
 root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false;root.Parent=m;m.PrimaryPart=root
 -- Reset model pivot before scaling: generated pivots may be far from the geometry.
 root.CFrame=CFrame.new(centre);m:PivotTo(CFrame.identity)
 m:ScaleTo(m:GetScale()*d.Length/(high.Z-low.Z))
 low,high=bounds(m)
 local grip=m:FindFirstChild('pistol grip_geom',true) or m:FindFirstChild('grip_geom',true)
 local barrel=m:FindFirstChild('barrel_geom',true)
 local separateBarrel=barrel~=nil
 barrel=barrel or m:FindFirstChild('receiver_geom',true) or m:FindFirstChild('frame_geom',true)
 assert(barrel,'Missing barrel/receiver '..d.Id)
 local magazine=m:FindFirstChild('magazine_geom',true)
 local provisional=grip==nil
 local gripPosition=grip and grip.Position or Vector3.new(0,low.Y+(high.Y-low.Y)*.31,high.Z-(high.Z-low.Z)*.24)
 if grip then grip.Name=d.Id..'_Grip' end
 barrel.Name=d.Id..(separateBarrel and '_Barrel' or '_Receiver')
 if magazine then magazine.Name=d.Id..'_Magazine' end
 for _,p in m:GetDescendants() do if p:IsA('BasePart') and p~=root and p~=grip and p~=barrel and p~=magazine then
  p.Name=d.Id..'_'..p.Name:gsub('_geom$',''):gsub(' ','_')
 end end
 local function point(name,position)
  local a=Instance.new('Attachment');a.Name=name;a.Position=position;a.Parent=root;return a
 end
 local muzzle=Vector3.new(barrel.Position.X,barrel.Position.Y,separateBarrel and barrel.Position.Z-barrel.Size.Z/2 or low.Z)
 local railY=barrel.Position.Y+barrel.Size.Y*.55
 point('GripPoint',gripPosition)
 point('SupportPoint',Vector3.new(0,barrel.Position.Y-barrel.Size.Y*.6,math.max(muzzle.Z+.35,gripPosition.Z-.65)))
 point('MuzzleMount',muzzle)
 point('OpticMount',Vector3.new(0,railY,gripPosition.Z-.2))
 point('GripMount',Vector3.new(0,barrel.Position.Y-barrel.Size.Y*.65,gripPosition.Z-.65))
 point('AimPoint',Vector3.new(0,railY+.04,gripPosition.Z-.2))
 root:SetAttribute('SupportStyle',d.Id=='Pistol_G' and 'Pistol' or 'Underbarrel')
 m:SetAttribute('GenerationAsset',d.Asset);m:SetAttribute('ReviewCandidate',true)
 m:SetAttribute('GripProvisional',provisional);m:SetAttribute('RemovedGeneratedScope',removedScope)
 m:SetAttribute('PreparedLength',d.Length);m:SetAttribute('MuzzleProvisional',not separateBarrel)
 m.Parent=candidates
 local display=m:Clone();display.Name=d.Id..'_Review'
 local col=(index-1)%4;local row=math.floor((index-1)/4)
 local pos=Vector3.new(-57-col*7,1.3,8+row*8)
 display:PivotTo(CFrame.new(pos)*CFrame.Angles(0,math.pi/2,0));display.Parent=review
 local pad=Instance.new('Part');pad.Name=d.Id..'_Pad';pad.Size=Vector3.new(5.5,.25,6);pad.Anchored=true
 pad.Position=Vector3.new(pos.X,.125,pos.Z);pad.Color=Color3.fromRGB(34,43,56);pad.Material=Enum.Material.SmoothPlastic;pad.Parent=review
 label(pad,d.Id..' · GENERATED CANDIDATE\n'..(provisional and 'Grip requires fitting' or 'Separate grip')..' · '..(magazine and 'separate magazine' or 'integrated magazine'))
 table.insert(reports,{id=d.Id,asset=d.Asset,parts=#parts,gripProvisional=provisional,separateMagazine=magazine~=nil,removedScope=removedScope,muzzleProvisional=not separateBarrel,length=high.Z-low.Z,muzzleAhead=muzzle.Z<gripPosition.Z})
 -- Move the untouched generated source out of the overlapping Workspace stack.
 if source.Parent~=sources then source:SetAttribute('OriginalGeneratedName',source.Name);source.Name=d.Id;source.Parent=sources end
 task.wait()
end
local sniper=game.ReplicatedStorage.HeroWeapons.Models.SR_A:Clone();sniper.Name='SR_A_StyleReference'
sniper:PivotTo(CFrame.new(-66,1.4,34)*CFrame.Angles(0,math.pi/2,0));sniper.Parent=review
label(sniper.PrimaryPart,'SR_A · APPROVED STYLE REFERENCE',2.8)
review.Parent=workspace
game:GetService('ChangeHistoryService'):SetWaypoint('Prepare generated weapon candidate review')
return reports


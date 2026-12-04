-- Caller supplies Manifest via a temporary ModuleScript, resolved without file IO.
local Manifest=require(script.Parent.GeneratedPropManifest)
local Collection=game:GetService('CollectionService')
local props=game.ReplicatedStorage:FindFirstChild('HeroProps') or Instance.new('Folder');props.Name='HeroProps';props.Parent=game.ReplicatedStorage
local models=props:FindFirstChild('Models') or Instance.new('Folder');models.Name='Models';models.Parent=props
local sources=game.ServerStorage:FindFirstChild('GeneratedPropSources') or Instance.new('Folder');sources.Name='GeneratedPropSources';sources.Parent=game.ServerStorage
local targetHeight={ShieldCell=.8,ShieldBattery=1.15,HealthPack=.45,MedKit=.75,BackpackWhite=1.2,GasTrap=1.6,GasGrenade=.65,AmmoLight=.6,AmmoHeavy=.65,AmmoEnergy=.65,AmmoShells=.5}
for _,row in Manifest do
 local id=row.id
 if models:FindFirstChild(id) then continue end
 local original=sources:FindFirstChild(id)
 if not original then
  for _,m in Collection:GetTagged(row.tag) do if m:IsA('Model') and m:IsDescendantOf(workspace) then original=m;break end end
  assert(original,'Generated source missing for '..id);original.Name=id;original.Parent=sources
 end
 local m=original:Clone();m.Name=id
 for _,v in m:GetDescendants() do
  if v:IsA('LuaSourceContainer') or v:IsA('PackageLink') then v:Destroy()
  elseif v:IsA('BasePart') then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.LocalTransparencyModifier=0 end
 end
 m:PivotTo(CFrame.identity);local cf,size=m:GetBoundingBox()
 assert(size.Y>.01,'Invalid generated size '..id)
 m:ScaleTo(m:GetScale()*targetHeight[id]/size.Y)
 local centred=m:GetBoundingBox();m:PivotTo(CFrame.new(-centred.Position)*m:GetPivot())
 local root=Instance.new('Part');root.Name='PropRoot';root.Size=Vector3.new(.02,.02,.02);root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false;root.CFrame=CFrame.identity;root.Parent=m;m.PrimaryPart=root
 m:SetAttribute('GeneratedProp',true);m:SetAttribute('SourceAssetId',row.publishedAssetId);m:SetAttribute('SourceTag',row.tag);m:SetAttribute('PropId',id)
 m.Parent=models
end
local white=models:FindFirstChild('BackpackWhite')
if white then
 white:SetAttribute('BackpackId','White')
 for _,def in {{Id='Blue',Color=Color3.fromRGB(74,150,245),Scale=1.06},{Id='Purple',Color=Color3.fromRGB(169,102,237),Scale=1.12}} do
  if models:FindFirstChild('Backpack'..def.Id) then continue end
  local m=white:Clone();m.Name='Backpack'..def.Id;m:ScaleTo(m:GetScale()*def.Scale)
  for _,part in m:GetDescendants() do if part:IsA('MeshPart') then
   local appearance=part:FindFirstChildOfClass('SurfaceAppearance')
   if not appearance and part.TextureID~='' then
    appearance=Instance.new('SurfaceAppearance');appearance.ColorMap=part.TextureID;appearance.Parent=part
   end
   if appearance then appearance.Color=def.Color;part.Color=Color3.new(1,1,1) else part.Color=def.Color end
  end end
  m:SetAttribute('BackpackId',def.Id);m:SetAttribute('PropId',m.Name);m.Parent=models
 end
end
local old=workspace:FindFirstChild('GeneratedPropReview');if old then old:Destroy() end
local board=Instance.new('Folder');board.Name='GeneratedPropReview';board.Parent=workspace
local order={'ShieldCell','ShieldBattery','HealthPack','MedKit','BackpackWhite','BackpackBlue','BackpackPurple','GasTrap','GasGrenade','AmmoLight','AmmoHeavy','AmmoEnergy','AmmoShells'}
local report={}
for index,id in order do
 local template=models:FindFirstChild(id);if not template then continue end
 local m=template:Clone();m.Name=id;local x=6+((index-1)%5)*4;local z=24+math.floor((index-1)/5)*4
 local cf,size=m:GetBoundingBox();m:PivotTo(CFrame.new(x,.3+size.Y/2,z));m.Parent=board
 local tag=Instance.new('BillboardGui');tag.Size=UDim2.fromOffset(160,32);tag.StudsOffset=Vector3.new(0,size.Y/2+.4,0);tag.MaxDistance=50;tag.Parent=m.PrimaryPart
 local label=Instance.new('TextLabel');label.Size=UDim2.fromScale(1,1);label.BackgroundTransparency=1;label.Text=id;label.TextColor3=Color3.fromRGB(222,238,245);label.TextSize=13;label.Font=Enum.Font.GothamMedium;label.Parent=tag
 local meshes=0;for _,v in template:GetDescendants() do if v:IsA('MeshPart') then meshes+=1 end end
 table.insert(report,{id=id,meshes=meshes,size=tostring(size),source=template:GetAttribute('SourceAssetId')})
end
return report

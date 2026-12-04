-- Preserve originals; replace the generated trap with the larger two-part rubber design.
local Collection=game:GetService('CollectionService')
local sources=game.ServerStorage.GeneratedPropSources
local source=sources:FindFirstChild('GasTrapRubberOriginal')
if not source then
 for _,m in Collection:GetTagged('Assistant-15bf2698-459d-4cbb-90be-cfdabb4a8c76') do if m:IsA('Model') and m:IsDescendantOf(workspace) then source=m;break end end
 assert(source,'Generated rubber trap missing');source.Name='GasTrapRubberOriginal';source.Parent=sources
end
local models=game.ReplicatedStorage.HeroProps.Models
local old=models:FindFirstChild('GasTrap');if old then old.Name='GasTrap_Previous';old.Parent=sources end
local m=source:Clone();m.Name='GasTrap'
for _,v in m:GetDescendants() do
 if v:IsA('LuaSourceContainer') or v:IsA('PackageLink') then v:Destroy()
 elseif v:IsA('BasePart') then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false;v.LocalTransparencyModifier=0 end
end
m:PivotTo(CFrame.identity);local _,size=m:GetBoundingBox();m:ScaleTo(m:GetScale()*3/size.Y)
local cf=m:GetBoundingBox();m:PivotTo(CFrame.new(-cf.Position)*m:GetPivot())
local root=Instance.new('Part');root.Name='PropRoot';root.Size=Vector3.new(.02,.02,.02);root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false;root.CFrame=CFrame.identity;root.Parent=m;m.PrimaryPart=root
local bands=0;local names={}
for _,v in m:GetDescendants() do if v:IsA('MeshPart') then
 table.insert(names,v.Name)
 if v.Name:lower():find('bottom',1,true) then
  v:SetAttribute('TeamColorBand',true);bands+=1
  -- Generation segmented the base disk; fit that generated mesh as a readable cuff.
  local a=v:FindFirstChildOfClass('SurfaceAppearance');if a then a:Destroy() end
  v.TextureID='';v.Color=Color3.fromRGB(94,237,134)
  v.Size=Vector3.new(1.64,.55,1.64);v.CFrame=CFrame.new(0,-.85,0)
 end
end end
assert(bands>0,'No separately tintable bottom mesh')
m:SetAttribute('GeneratedProp',true);m:SetAttribute('SourceAssetId','108191693292897');m:SetAttribute('PropId','GasTrap');m.Parent=models
local board=workspace:FindFirstChild('GeneratedPropReview')
if board then local old=board:FindFirstChild('GasTrap');local pos=old and old:GetPivot() or CFrame.new(14,1.5,28);if old then old:Destroy()end;local copy=m:Clone();copy:PivotTo(pos);copy.Parent=board end
return {names=names,bands=bands,size=tostring(select(2,m:GetBoundingBox()))}

-- Rebuild from preserved Studio generation, never overwrite the original.
local sources=game.ServerStorage.GeneratedPropSources
local source=sources:FindFirstChild('FragGrenadeOriginal')
if not source then
 for _,v in game.CollectionService:GetTagged('Assistant-160ad527-e06f-44f2-aa7f-96ecbba04e26') do if v:IsA('Model') then source=v;break end end
 assert(source,'Generated frag missing');source.Name='FragGrenadeOriginal';source.Parent=sources
end
local m=source:Clone();m.Name='FragGrenade';m:PivotTo(CFrame.identity)
local _,size=m:GetBoundingBox();m:ScaleTo(m:GetScale()*.9/size.Y)
local cf=m:GetBoundingBox();m:PivotTo(CFrame.new(-cf.Position)*m:GetPivot())
for _,v in m:GetDescendants() do if v:IsA('BasePart') then v.Anchored=true;v.CanCollide=false;v.CanTouch=false;v.CanQuery=false elseif v:IsA('LuaSourceContainer') then v:Destroy()end end
local r=Instance.new('Part');r.Name='PropRoot';r.Transparency=1;r.Size=Vector3.new(.02,.02,.02);r.Anchored=true;r.CanCollide=false;r.CanQuery=false;r.Parent=m;m.PrimaryPart=r
m:SetAttribute('GeneratedProp',true);m:SetAttribute('SourceAssetId','131640456494988')
local old=game.ReplicatedStorage.HeroProps.Models:FindFirstChild('FragGrenade');if old then old:Destroy()end
m.Parent=game.ReplicatedStorage.HeroProps.Models
return m

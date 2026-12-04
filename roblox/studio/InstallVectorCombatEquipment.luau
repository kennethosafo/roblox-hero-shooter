local F=game.ReplicatedStorage.HeroAbilities;local out=F.VectorModels;local raw=game.ServerStorage.VectorGeneratedSources
local defs={{'ZiplineAnchor','Deployable military combat zipline anchor mast',105007436105323,require(F.VectorConfig).Zipline.PostHeight,false},{'WallAnchor','A compact military sci-fi zipline surface anchor puck',125212806733184,1.2,true}}
local result={}
for _,d in defs do
 local source=raw:FindFirstChild(d[1]..'CombatSource')
 if not source then for _,m in workspace:GetChildren()do if m:IsA('Model')and m.Name:sub(1,#d[2])==d[2]then source=m;break end end end
 assert(source,'Missing '..d[1]);source.Name=d[1]..'CombatSource';source:SetAttribute('SourceAssetId',d[3]);source.Parent=raw
 local m=source:Clone();m.Name=d[1];local box,size=m:GetBoundingBox();local rotate=d[5]and CFrame.Angles(math.pi/2,0,0)or CFrame.identity
 for _,p in m:GetDescendants()do
  if p:IsA('BasePart')then p.CFrame=rotate*box:ToObjectSpace(p.CFrame);p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true
  elseif p:IsA('LuaSourceContainer')or p:IsA('PackageLink')then p:Destroy()end
 end
 local root=Instance.new('Part');root.Name='GeneratedRoot';root.Size=Vector3.one*.02;root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanQuery=false;root.CanTouch=false;root.CFrame=CFrame.identity;root.Parent=m;m.PrimaryPart=root
 local extent=d[5]and math.max(size.X,size.Y,size.Z)or size.Y;m:ScaleTo(m:GetScale()*d[4]/extent)
 local old=out:FindFirstChild(d[1]);if old then old.Name=d[1]..'_Rejected_'..os.time();old.Parent=raw end
 m.Parent=out;result[d[1]]={Asset=d[3],Size=tostring(m:GetExtentsSize())}
end
return result

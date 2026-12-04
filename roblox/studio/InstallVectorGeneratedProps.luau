local F=game.ReplicatedStorage.HeroAbilities
local out=F:FindFirstChild('VectorModels')or Instance.new('Folder');out.Name='VectorModels';out.Parent=F
local raw=game.ServerStorage:FindFirstChild('VectorGeneratedSources')or Instance.new('Folder');raw.Name='VectorGeneratedSources';raw.Parent=game.ServerStorage
local defs={{'GrappleHook','Original stylized sci-fi mechanical grappling hook',.85,138518903929602,'Z'}, {'ZiplineAnchor','Original stylized sci-fi deployable zipline anchor',require(F.VectorConfig).Zipline.PostHeight,95035774036728,'Y'}, {'GrappleLauncher','Original stylized sci-fi compact wrist mounted grappling',1.15,102723919140078,'Z'}}
local result={}
for _,d in defs do
 local source=raw:FindFirstChild(d[1])
 if not source then for _,m in workspace:GetChildren()do if m:IsA('Model')and m.Name:sub(1,#d[2])==d[2]then source=m;break end end end
 assert(source,'Missing generated '..d[1]);source.Name=d[1];source.Parent=raw;source:SetAttribute('SourceAssetId',d[4])
 local m=source:Clone();m.Name=d[1];local box,size=m:GetBoundingBox();local parts={}
 local rotation=CFrame.identity
 if d[1]=='GrappleHook'then rotation=CFrame.Angles(math.pi/2,0,0)end
 for _,p in m:GetDescendants()do
  if p:IsA('BasePart')then table.insert(parts,p);p.CFrame=rotation*box:ToObjectSpace(p.CFrame);p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Massless=true
  elseif p:IsA('LuaSourceContainer')or p:IsA('PackageLink')then p:Destroy()end
 end
 local root=Instance.new('Part');root.Name='GeneratedRoot';root.Size=Vector3.one*.02;root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanQuery=false;root.CanTouch=false;root.CFrame=CFrame.identity;root.Parent=m;m.PrimaryPart=root
 local extent=d[5]=='Y'and size.Y or math.max(size.X,size.Y,size.Z)
 m:ScaleTo(m:GetScale()*d[3]/extent);m:SetAttribute('SourceAssetId',d[4])
 local old=out:FindFirstChild(d[1]);if old then old.Name=d[1]..'_prior_'..os.time();old.Parent=raw end
 m.Parent=out;result[d[1]]={Asset=d[4],Size=tostring(m:GetExtentsSize())}
end
return result

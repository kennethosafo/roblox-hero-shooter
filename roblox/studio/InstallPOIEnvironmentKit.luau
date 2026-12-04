local SS=game.ServerStorage
local raw=SS:FindFirstChild('POIGeneratedSources')or Instance.new('Folder');raw.Name='POIGeneratedSources';raw.Parent=SS
local kit=SS:FindFirstChild('POIEnvironmentKit')or Instance.new('Folder');kit.Name='POIEnvironmentKit';kit.Parent=SS
local defs={{'DoorBay','DoorBayGeneratedSource',86937258907911,Vector3.new(16,14,1.1)}, {'CargoCover','High quality game environment prop: detailed military cargo barricade',120894967979603,Vector3.new(9,4,3)}, {'FilterSkid','Premium detailed industrial game environment prop: a horizontal chemical',108940638337459,Vector3.new(10,7,4)}, {'SignalKiosk','Premium detailed game environment prop: military communications kiosk',102305068944633,Vector3.new(5,7,3)}}
local results={}
for _,d in defs do
 local source=raw:FindFirstChild(d[1])
 if not source then for _,m in workspace:GetChildren()do if m:IsA('Model')and m.Name:sub(1,#d[2])==d[2]then source=m;break end end end
 assert(source,'Missing '..d[1]);source.Name=d[1];source:SetAttribute('SourceAssetId',d[3]);source.Parent=raw
 local m=source:Clone();m.Name=d[1];local box,size=m:GetBoundingBox();local scale=d[4]/size;local meshes=0
 for _,p in m:GetDescendants()do
  if p:IsA('BasePart')then local frame=box:ToObjectSpace(p.CFrame);p.CFrame=CFrame.new(frame.Position*scale)*frame.Rotation;p.Size*=scale;p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;if p:IsA('MeshPart')then meshes+=1 end
  elseif p:IsA('LuaSourceContainer')or p:IsA('PackageLink')then p:Destroy()end
 end
 local root=Instance.new('Part');root.Name='Root';root.Transparency=1;root.Size=Vector3.one*.05;root.Anchored=true;root.CanCollide=false;root.CanTouch=false;root.CanQuery=false;root.CFrame=CFrame.identity;root.Parent=m;m.PrimaryPart=root
 local old=kit:FindFirstChild(d[1]);if old then old.Parent=raw;old.Name=d[1]..'_prior_'..os.time()end;m.Parent=kit;results[d[1]]={Meshes=meshes,Asset=d[3],Size=tostring(m:GetExtentsSize())}
end
local pipes=SS['PolyHaven Industrial Pipes - Elttob']:Clone();pipes.Name='IndustrialPipes';pipes.Parent=kit
for _,p in pipes:GetDescendants()do if p:IsA('LuaSourceContainer')or p:IsA('PackageLink')then p:Destroy()elseif p:IsA('BasePart')then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end end
return results

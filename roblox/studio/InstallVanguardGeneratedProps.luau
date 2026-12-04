-- Preserve complete generation sources. Normalize mesh templates around clean roots.
local F=game.ReplicatedStorage.HeroAbilities
local out=F:FindFirstChild('VanguardModels')or Instance.new('Folder');out.Name='VanguardModels';out.Parent=F
local raw=game.ServerStorage:FindFirstChild('VanguardGeneratedSources')or Instance.new('Folder');raw.Name='VanguardGeneratedSources';raw.Parent=game.ServerStorage
local defs={{'SmokeLauncher','A compact premium stylized low-poly sci-fi forearm',1.3,72096761385681,'Z'},{'SmokeShell','A premium stylized low-poly military smoke grenade',.65,71050248222644,'Z'},{'ArtilleryMissile','A premium stylized low-poly futuristic artillery missile',2.6,86720181142455,'Y'}}
local result={}
for _,d in defs do
 local source=raw:FindFirstChild(d[1])
 if not source then for _,m in workspace:GetChildren()do if m:IsA('Model')and m.Name:sub(1,#d[2])==d[2]then source=m;break end end end
 assert(source,'Missing generated '..d[1])
 source.Name=d[1];source:SetAttribute('SourceAssetId',d[4]);source.Parent=raw
 local m=source:Clone();m.Name=d[1]
 local box,size=m:GetBoundingBox();local parts={}
 for _,p in m:GetDescendants()do
  if p:IsA('BasePart')then table.insert(parts,p);p.CFrame=box:ToObjectSpace(p.CFrame);p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false;p.Massless=true
  elseif p:IsA('LuaSourceContainer')or p:IsA('PackageLink')then p:Destroy()end
 end
 local axis=size.X>size.Y and size.X>size.Z and'X'or size.Y>size.Z and'Y'or'Z'
 local rotation=CFrame.identity
 if d[5]=='Z'then if axis=='Y'then rotation=CFrame.Angles(math.pi/2,0,0)elseif axis=='X'then rotation=CFrame.Angles(0,math.pi/2,0)end
 else if axis=='Z'then rotation=CFrame.Angles(-math.pi/2,0,0)elseif axis=='X'then rotation=CFrame.Angles(0,0,math.pi/2)end end
 for _,p in parts do p.CFrame=rotation*p.CFrame end
 local root=Instance.new('Part');root.Name='GeneratedRoot';root.Size=Vector3.one*.05;root.Transparency=1;root.Anchored=true;root.CanCollide=false;root.CanQuery=false;root.CanTouch=false;root.Parent=m;m.PrimaryPart=root;root.CFrame=CFrame.identity;root.PivotOffset=CFrame.identity
 m:ScaleTo(m:GetScale()*d[3]/math.max(size.X,size.Y,size.Z));m:SetAttribute('SourceAssetId',d[4])
 for _,p in m:GetDescendants()do if p:IsA('BasePart')then p:SetAttribute('DesignTransparency',p.Transparency)end end
 local muzzle=Instance.new('Attachment');muzzle.Name='Muzzle';muzzle.Position=d[5]=='Z'and Vector3.new(0,0,-d[3]/2)or Vector3.new(0,d[3]/2,0);muzzle.Parent=root
 local old=out:FindFirstChild(d[1]);if old then old.Name=d[1]..'_prior_'..os.time();old.Parent=raw end
 m.Parent=out;result[d[1]]={Asset=d[4],Size=tostring(m:GetExtentsSize())}
end
return result

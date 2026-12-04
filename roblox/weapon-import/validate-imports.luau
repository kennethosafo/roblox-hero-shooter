local storage=game.ServerStorage.WeaponAssets
local expected={AR3=169,Guns=16,Pistol2=69,Pistol3=69,SMG2=154}
local report={packs={},mainWeapons=0,meshParts=0,missingTextures=0,unanchored=0,scripts=0,meshIds={},textureIds={}}
for key,count in expected do
 local pack=assert(storage:FindFirstChild(key));local actual=0;local main=0
 for _,n in pack:GetDescendants() do
  if n:IsA('MeshPart') then
   actual+=1;report.meshParts+=1;report.meshIds[n.MeshId]=true
   if not n.Anchored then report.unanchored+=1 end
   local sa=n:FindFirstChildWhichIsA('SurfaceAppearance')
   if n.TextureID=='' and (not sa or sa.ColorMap=='') then report.missingTextures+=1 end
   if n.TextureID~='' then report.textureIds[n.TextureID]=true end
   if sa then if sa.ColorMap~='' then report.textureIds[sa.ColorMap]=true end if sa.NormalMap~='' then report.textureIds[sa.NormalMap]=true end end
  elseif n:IsA('LuaSourceContainer') then report.scripts+=1 end
 end
 for _,n in pack:GetChildren() do if n:IsA('Model') and n:GetAttribute('IsMainWeapon') then main+=1 end end
 assert(actual==count,key..' mesh mismatch');report.packs[key]={meshes=actual,main=main};report.mainWeapons+=main
end
assert(report.mainWeapons==34);assert(report.meshParts==477);assert(report.missingTextures==0);assert(report.unanchored==0);assert(report.scripts==0)
local gallery=workspace.WeaponImportReview;local displays=0;report.galleryBounds={}
for _,m in gallery:GetChildren() do if m:IsA('Model') then
 displays+=1;local cf,size=m:GetBoundingBox();report.galleryBounds[m.Name]={center={cf.X,cf.Y,cf.Z},size={size.X,size.Y,size.Z}}
 for _,p in workspace:GetDescendants() do if p:IsA('SpawnLocation') then assert((Vector3.new(cf.X,0,cf.Z)-Vector3.new(p.Position.X,0,p.Position.Z)).Magnitude>8,'Display too near spawn') end end
end end
assert(displays==34);report.displays=displays
return game:GetService('HttpService'):JSONEncode(report)

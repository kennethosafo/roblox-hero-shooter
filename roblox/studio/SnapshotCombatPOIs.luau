-- Geometry/material snapshot for review and reconstruction; no scripts are exported.
local records={};local index={};local skipped={}
local function vec(v)return {v.X,v.Y,v.Z}end
local function frame(v)return {v:GetComponents()}end
local function encode(v)
 local t=typeof(v);if t=='Vector3'then return {Type=t,Value=vec(v)}elseif t=='CFrame'then return {Type=t,Value=frame(v)}elseif t=='Color3'then return {Type=t,Value={v.R,v.G,v.B}}elseif t=='number'or t=='string'or t=='boolean'then return v end
end
local supported={Folder=true,Model=true,SurfaceAppearance=true,Texture=true,Decal=true,SpecialMesh=true,SurfaceGui=true,TextLabel=true,PointLight=true,SpotLight=true,Attachment=true}
local function visit(v,parent)
 local keep=v:IsA('BasePart')or supported[v.ClassName]
 if v:IsA('LuaSourceContainer')then return end
 local id=parent
 if keep then
  local r={Class=v.ClassName,Name=v.Name,Parent=parent,Attributes={}};records[#records+1]=r;id=#records;index[v]=id
  for k,value in v:GetAttributes()do r.Attributes[k]=encode(value)end
  if v:IsA('BasePart')then
   r.Frame=frame(v.CFrame);r.Size=vec(v.Size);r.Color={v.Color.R,v.Color.G,v.Color.B};r.Material=v.Material.Name;r.Variant=v.MaterialVariant;r.Transparency=v.Transparency;r.Reflectance=v.Reflectance;r.CanCollide=v.CanCollide;r.CanQuery=v.CanQuery;r.Anchored=v.Anchored;r.CastShadow=v.CastShadow
   if v:IsA('Part')then r.Shape=v.Shape.Name end
   if v:IsA('MeshPart')then r.Mesh=v.MeshId;r.Texture=v.TextureID;r.DoubleSided=v.DoubleSided;r.Collision=v.CollisionFidelity.Name end
  elseif v:IsA('Model')then r.Pivot=frame(v:GetPivot())
  elseif v:IsA('SurfaceAppearance')then r.ColorMap=v.ColorMap;r.NormalMap=v.NormalMap;r.RoughnessMap=v.RoughnessMap;r.MetalnessMap=v.MetalnessMap;r.AlphaMode=v.AlphaMode.Name;r.Tint={v.Color.R,v.Color.G,v.Color.B}
  elseif v:IsA('Decal')then r.Texture=v.Texture;r.Face=v.Face.Name;r.Transparency=v.Transparency;if v:IsA('Texture')then r.StudsU=v.StudsPerTileU;r.StudsV=v.StudsPerTileV end
  elseif v:IsA('SpecialMesh')then r.Mesh=v.MeshId;r.Texture=v.TextureId;r.MeshType=v.MeshType.Name;r.Scale=vec(v.Scale);r.Offset=vec(v.Offset)
  elseif v:IsA('SurfaceGui')then r.Face=v.Face.Name;r.PixelsPerStud=v.PixelsPerStud;r.AlwaysOnTop=v.AlwaysOnTop
  elseif v:IsA('TextLabel')then r.Text=v.Text;r.TextSize=v.TextSize;r.Font=v.Font.Name;r.BackgroundTransparency=v.BackgroundTransparency;r.TextColor={v.TextColor3.R,v.TextColor3.G,v.TextColor3.B};r.Size2={v.Size.X.Scale,v.Size.X.Offset,v.Size.Y.Scale,v.Size.Y.Offset}
  elseif v:IsA('Light')then r.Brightness=v.Brightness;r.Range=v.Range;r.Color={v.Color.R,v.Color.G,v.Color.B}
  elseif v:IsA('Attachment')then r.Frame=frame(v.CFrame)end
 else skipped[v.ClassName]=(skipped[v.ClassName]or 0)+1 end
 for _,c in v:GetChildren()do visit(c,id)end
end
visit(workspace.CombatPOIs,0)
for obj,id in index do if obj:IsA('Model')and obj.PrimaryPart then records[id].Primary=index[obj.PrimaryPart]end end
local payload=game.HttpService:JSONEncode({Version=1,Date='2026-11-29',Records=records,Skipped=skipped})
local compressed=game.EncodingService:CompressBuffer(buffer.fromstring(payload),Enum.CompressionAlgorithm.Zstd,9)
local bytes=buffer.tostring(game.EncodingService:Base64Encode(compressed))
local old=game.ServerStorage:FindFirstChild('POISnapshotCache');if old then old:Destroy()end
local cache=Instance.new('Folder');cache.Name='POISnapshotCache';cache.Parent=game.ServerStorage
local chunks=0
for offset=1,#bytes,150000 do chunks+=1;local chunk=Instance.new('StringValue');chunk.Name='Chunk'..chunks;chunk.Value=bytes:sub(offset,offset+149999);chunk.Parent=cache end
return {CacheBytes=#bytes,Chunks=chunks,Records=#records,JSONBytes=#payload,CompressedBytes=buffer.len(compressed),Skipped=skipped}

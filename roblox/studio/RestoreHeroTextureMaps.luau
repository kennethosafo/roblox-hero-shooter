-- Restore verified original per-mesh colour textures. Preserve full PBR maps in sources.
-- Six generated runtime texture-pack assets are still reporting representation pending;
-- direct albedo textures load successfully and retain the original suit details.
local SS=game.ServerStorage
local originals={Miasma=SS.HeroCharacterBackups.MiasmaBeforeRoundedGloves,Vanguard=SS.GeneratedHeroSources.Vanguard,Echo=SS.GeneratedHeroSources.Echo}
local archive=Instance.new('Folder');archive.Name='BeforeTextureMapRestore_'..os.time();archive.Parent=SS
local targets={SS.HeroCharacters,SS.HeroRigCandidates,game.StarterPlayer:FindFirstChild('StarterCharacter'),workspace:FindFirstChild('NewHeroCandidates'),workspace:FindFirstChild('Miasma Prototype')}
local report={Restored=0,Mismatches={},Heroes={}}
for _,root in targets do if root then for _,p in root:GetDescendants()do if p:IsA('MeshPart')and p.Name~='Head'then
 local character=p:FindFirstAncestorOfClass('Model');while character and not originals[character:GetAttribute('HeroId')]do character=character.Parent and character.Parent:FindFirstAncestorOfClass('Model')end
 local id=character and character:GetAttribute('HeroId')or root:GetAttribute('HeroId');local source=id and originals[id];local original=source and source:FindFirstChild(p.Name)
 if original and original:IsA('MeshPart')then
  if original.MeshId~=p.MeshId then table.insert(report.Mismatches,p:GetFullName());continue end
  local appearance=original:FindFirstChildOfClass('SurfaceAppearance')
  if appearance and appearance.ColorMap~=''then
   local backup=Instance.new('Folder');backup.Name=tostring(report.Restored+1)..'_'..p.Name;backup:SetAttribute('OriginalPath',p:GetFullName());backup:SetAttribute('TextureID',p.TextureID);backup:SetAttribute('Color',p.Color);backup:SetAttribute('Material',p.Material.Name);backup.Parent=archive
   for _,child in p:GetChildren()do if child:IsA('SurfaceAppearance')or child:IsA('Texture')or child:IsA('Decal')then child.Parent=backup end end
   p.TextureID=appearance.ColorMap;p.Material=Enum.Material.SmoothPlastic;p.MaterialVariant='';p.Color=Color3.new(1,1,1)
   backup:SetAttribute('SourceColorMap',appearance.ColorMap);backup:SetAttribute('SourceRoughnessMap',appearance.RoughnessMap);backup:SetAttribute('SourceMetalnessMap',appearance.MetalnessMap);backup:SetAttribute('SourceNormalMap',appearance.NormalMap)
   p:SetAttribute('CleanMaterialRevision',nil);p:SetAttribute('TextureRestoreRevision',3);p:SetAttribute('PBRRestoreRevision',nil);p:SetAttribute('SourceColourMap',appearance.ColorMap)
   report.Restored+=1;report.Heroes[id]=(report.Heroes[id]or 0)+1
  end
 end
end end end end
return report

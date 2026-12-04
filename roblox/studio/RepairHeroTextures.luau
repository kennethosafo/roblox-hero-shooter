-- Run in Edit. Preserve original PBR appearances; use their working source colour
-- maps directly while Roblox reports generated texture-pack representations pending.
local backup=Instance.new('Folder');backup.Name='BeforeHeroTextureRepair_'..os.time();backup.Parent=game.ServerStorage
local targets={game.ServerStorage.HeroCharacters,game.StarterPlayer:FindFirstChild('StarterCharacter'),workspace:FindFirstChild('NewHeroCandidates'),workspace:FindFirstChild('Miasma Prototype')}
local count=0
for _,target in targets do if target then for _,v in target:GetDescendants()do
 if v:IsA('MeshPart')then
  local sa=v:FindFirstChildOfClass('SurfaceAppearance')
  if sa and sa.ColorMap~=''then
   local record=Instance.new('Folder');record.Name=tostring(count+1)..'_'..v.Name;record:SetAttribute('OriginalPath',v:GetFullName());record:SetAttribute('OriginalTexture',v.TextureID);record.Parent=backup
   v.TextureID=sa.ColorMap;v:SetAttribute('SourceColourMap',sa.ColorMap);sa.Parent=record;count+=1
  end
 end
end end end
return {Repaired=count,Backup=backup.Name}

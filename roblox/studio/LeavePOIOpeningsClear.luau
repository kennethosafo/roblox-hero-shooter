-- User correction: doorways and windows remain permanently open for this playtest.
local archive=game.ServerStorage:FindFirstChild('DeferredPOIOpenings')or Instance.new('Folder');archive.Name='DeferredPOIOpenings';archive.Parent=game.ServerStorage
local results={}
for _,sector in workspace.CombatPOIs:GetChildren()do
 local remove={};local doors,glass=0,0
 for _,v in sector:GetDescendants()do
  if v:IsA('Model')and(v.Name:find('InteractiveDoor',1,true)or v.Name=='ArmoredPortalFrame')then remove[#remove+1]=v;if v.Name:find('InteractiveDoor',1,true)then doors+=1 end
  elseif v:IsA('BasePart')and(v.Material==Enum.Material.Glass or v.Name=='BreakableGlass'or v.Parent.Name=='BreakableGlass')then remove[#remove+1]=v;glass+=1 end
 end
 local folder=Instance.new('Folder');folder.Name=sector.Name;folder.Parent=archive
 for _,v in remove do if v:IsDescendantOf(sector)then v:SetAttribute('OriginalPath',v:GetFullName());v.Parent=folder end end
 sector:SetAttribute('DoorCount',0);sector:SetAttribute('GlassCount',0);sector:SetAttribute('OpenDoorways',true);sector:SetAttribute('OpenWindows',true)
 results[sector.Name]={DoorLeavesRemoved=doors,GlassPanesRemoved=glass}
end
for _,name in {'HeroEnvironmentServer','HeroEnvironmentService'}do local v=game.ServerScriptService:FindFirstChild(name);if v then v.Parent=archive end end
return results

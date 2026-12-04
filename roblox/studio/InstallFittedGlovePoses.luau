-- Reconstruct from approved model asset 76305390947352 inserted into ServerStorage.
-- Runtime changes only cosmetic hand meshes; physical rig joints and gear stay intact.
local source=game.ServerStorage:WaitForChild('MiasmaV3GripPoseSource')
local active=game.ServerStorage.HeroCharacters.Miasma
local folder=game.ReplicatedStorage.HeroWeapons.GloveGripPoses
local out={}
for _,side in {'Left','Right'}do
 local imported=source[side..'Hand'];local original=active[side..'Hand']
 local a=imported:FindFirstChildOfClass('Motor6D');local b=original:FindFirstChildOfClass('Motor6D')
 assert(a and b,'Imported wrist motor missing')
 assert((a.C1.Position-b.C1.Position).Magnitude<.02,'Unexpected wrist origin change')
 local p=imported:Clone();p.Name='V3'..side
 for _,d in p:GetChildren()do d:Destroy()end
 p:SetAttribute('OriginalMesh',original.MeshId)
 p:SetAttribute('SourceAssetId','76305390947352')
 p:SetAttribute('BindOffset',a.C1.Position-b.C1.Position)
 p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false
 local old=folder:FindFirstChild(p.Name);if old then old:Destroy()end
 p.Parent=folder;out[side]=p.MeshId
end
game.ChangeHistoryService:SetWaypoint('Install fitted Miasma v3 glove variants')
return out

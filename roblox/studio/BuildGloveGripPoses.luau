-- Edit-time reconstruction from the two approved, project-owned baked meshes.
-- Does not upload assets or enable runtime mesh/image APIs. Original rig untouched.
local assets=game:GetService('AssetService')
local folder=game.ReplicatedStorage.HeroWeapons:FindFirstChild('GloveGripPoses')
if not folder then folder=Instance.new('Folder');folder.Name='GloveGripPoses';folder.Parent=game.ReplicatedStorage.HeroWeapons end
local meshes={Right=82001217992714,Left=116489445240039}
for side,id in meshes do
 local source=game.ServerStorage.HeroCharacters.Miasma[side..'Hand']
 local imported=assets:CreateMeshPartAsync(Content.fromAssetId(id))
 local pose=source:Clone()
 for _,child in pose:GetChildren() do if not child:IsA('SurfaceAppearance') then child:Destroy() end end
 local texture=pose.TextureContent;pose:ApplyMesh(imported);pose.TextureContent=texture
 pose.Name=side;pose.Size=source.Size;pose.Anchored=true
 pose.CanCollide=false;pose.CanTouch=false;pose.CanQuery=false
 pose:SetAttribute('OriginalMesh',source.MeshId)
 local previous=folder:FindFirstChild(side);if previous then previous:Destroy() end
 pose.Parent=folder;imported:Destroy();task.wait()
end
game:GetService('ChangeHistoryService'):SetWaypoint('Restore baked Miasma glove grip poses')
return 'Both original-glove grip variants reconstructed'

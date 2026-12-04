-- Obsolete: the user requested original suit textures, not flat material palettes.
if true then return 'Superseded by RestoreHeroTextureMaps.luau; no appearance changes made.'end
-- Replace scrambled suit maps with clean hero palette materials. Preserve face maps,
-- source rigs and every previous appearance for reversible art review.
local SS=game.ServerStorage
local archive=Instance.new('Folder');archive.Name='BeforeCleanHeroMaterials_'..os.time();archive.Parent=SS
local charcoal=Color3.fromRGB(35,40,49);local steel=Color3.fromRGB(83,89,99);local yellow=Color3.fromRGB(210,174,34)
local palettes={
 Miasma={UpperTorso=yellow,LeftUpperArm=yellow,RightUpperArm=yellow,LeftUpperLeg=charcoal,RightUpperLeg=charcoal,LowerTorso=charcoal,LeftLowerArm=yellow,RightLowerArm=yellow,LeftHand=charcoal,RightHand=charcoal,LeftLowerLeg=yellow,RightLowerLeg=yellow,LeftFoot=charcoal,RightFoot=charcoal},
 Vanguard={UpperTorso=steel,LeftUpperArm=steel,RightUpperArm=steel,LowerTorso=charcoal,LeftLowerArm=steel,RightLowerArm=steel,LeftHand=charcoal,RightHand=charcoal,LeftUpperLeg=charcoal,RightUpperLeg=charcoal,LeftLowerLeg=steel,RightLowerLeg=steel,LeftFoot=charcoal,RightFoot=charcoal},
 Echo={UpperTorso=yellow,LeftUpperArm=yellow,RightUpperArm=yellow,LeftUpperLeg=charcoal,RightUpperLeg=charcoal,LowerTorso=charcoal,LeftLowerArm=steel,RightLowerArm=steel,LeftHand=charcoal,RightHand=charcoal,LeftLowerLeg=charcoal,RightLowerLeg=charcoal,LeftFoot=charcoal,RightFoot=charcoal},
}
local roots={SS.HeroCharacters,SS.HeroRigCandidates,game.StarterPlayer:FindFirstChild('StarterCharacter'),workspace:FindFirstChild('NewHeroCandidates'),workspace:FindFirstChild('Miasma Prototype')};local changed=0
for _,root in roots do if root then for _,p in root:GetDescendants()do if p:IsA('MeshPart')then
 local c=p:FindFirstAncestorOfClass('Model');while c and not palettes[c:GetAttribute('HeroId')]do c=c.Parent and c.Parent:FindFirstAncestorOfClass('Model')end
 local id=c and c:GetAttribute('HeroId');if not id and root:GetAttribute('HeroId')then id=root:GetAttribute('HeroId')end
 local color=id and palettes[id]and palettes[id][p.Name]
 if color then local b=p:Clone();b.Name=tostring(changed+1)..'_'..p.Name;b:SetAttribute('OriginalPath',p:GetFullName());b.Parent=archive
  p.TextureID='';p.MaterialVariant='';for _,a in p:GetChildren()do if a:IsA('SurfaceAppearance')or a:IsA('Texture')or a:IsA('Decal')then a:Destroy()end end
  p.Color=color;p.Material=Enum.Material.SmoothPlastic;p:SetAttribute('CleanMaterialRevision',1);changed+=1
 end
end end end end
return {Cleaned=changed,Backup=archive.Name}

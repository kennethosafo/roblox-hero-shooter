-- Give each tribute sector its own material language; collision walls cast the
-- architectural shadows, so decorative skins do not duplicate shadow work.
local tints={Vanguard=Color3.fromRGB(146,157,168),Echo=Color3.fromRGB(184,145,92),Miasma=Color3.fromRGB(138,157,124)}
local result={}
for _,sector in workspace.CombatPOIs:GetChildren()do
 local count=0
 for _,m in sector.AuthoredMeshDetail:GetChildren()do if m:IsA('Model')and(m.Name=='WallPanel'or m.Name:find('UtilityCluster',1,true))then
  for _,p in m:GetDescendants()do if p:IsA('MeshPart')then
   local a=p:FindFirstChildOfClass('SurfaceAppearance');if a then a.Color=tints[sector.Name]else p.Color=tints[sector.Name]end
   if m.Name=='WallPanel'then p.CastShadow=false end;count+=1
  end end
 end end
 sector:SetAttribute('ThemeMaterialRevision',1);result[sector.Name]=count
end
return result

local function worldSize(p)
 local s=p.Size;local r,u,l=p.CFrame.RightVector,p.CFrame.UpVector,p.CFrame.LookVector
 return Vector3.new(math.abs(r.X)*s.X+math.abs(u.X)*s.Y+math.abs(l.X)*s.Z,math.abs(r.Y)*s.X+math.abs(u.Y)*s.Y+math.abs(l.Y)*s.Z,math.abs(r.Z)*s.X+math.abs(u.Z)*s.Y+math.abs(l.Z)*s.Z)
end
local results={}
for _,sector in workspace.CombatPOIs:GetChildren()do
 local details=sector.AuthoredMeshDetail;local floorParts={};local moved=0
 for _,p in sector:GetDescendants()do if p:IsA('BasePart')and p.CanCollide and not p:IsDescendantOf(details)then local fs=worldSize(p);if fs.Y<=8 and fs.X*fs.Z>=100 and math.min(fs.X,fs.Z)>=5 then floorParts[#floorParts+1]=p end end end
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=floorParts
 for _,m in details:GetChildren()do if m:IsA('Model')and(m.Name=='CargoCover'or m.Name=='SpawnSightlineBaffle'or m.Name:find('UtilityCluster',1,true))then
  local box,size=m:GetBoundingBox();local hit=workspace:Raycast(Vector3.new(box.X,8,box.Z),-Vector3.yAxis*40,ray)
  if hit then local dy=hit.Position.Y-(box.Y-size.Y*.5);m:PivotTo(m:GetPivot()+Vector3.yAxis*dy);moved+=1
   for _,p in details:GetChildren()do if p:IsA('BasePart')and(p.Name=='MeshCoverCollider'or p.Name=='SpawnBaffleCollider')and(p.Position-box.Position).Magnitude<.2 then p.CFrame+=Vector3.yAxis*dy end end
  end
  if m.Name:find('UtilityCluster',1,true)then for _,p in m:GetDescendants()do if p:IsA('MeshPart')and p.Name~='MeshPressureManifold'then p.CanQuery=true;p.CanCollide=true end end end
 end end
 results[sector.Name]=moved
end
return results

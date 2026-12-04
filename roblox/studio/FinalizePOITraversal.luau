local root=workspace.CombatPOIs;local kit=game.ServerStorage.POIEnvironmentKit
local results={}
for _,sector in root:GetChildren()do
 if sector:GetAttribute('TraversalRevision')then continue end
 local details=sector.AuthoredMeshDetail;local fixed=0
 -- The generated containment doors were narrow retracted decorative leaves.
 for _,model in sector:GetDescendants()do if model:IsA('Model')and model.Name:find('InteractiveDoor Retracted',1,true)then
  local box,size=model:GetBoundingBox();local scale=Vector3.new(7,10.5,.7)/size;local biggest;local volume=0
  for _,p in model:GetDescendants()do if p:IsA('BasePart')then local rel=box:ToObjectSpace(p.CFrame);p.CFrame=box*CFrame.new(rel.Position*scale)*rel.Rotation;p.Size*=scale;local v=p.Size.X*p.Size.Y*p.Size.Z;if v>volume then volume=v;biggest=p end end end
  model.Name='InteractiveDoor';model.PrimaryPart=biggest
  local bay=kit.DoorBay:Clone();bay.Name='ArmoredPortalFrame';bay:PivotTo(box*CFrame.new(0,1.75,-.3));bay.Parent=details;fixed+=1
 end end
 for i,spawn in sector.Spawns:GetChildren()do
  local centre=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig).Maps[sector.Name].Center
  local dir=Vector3.new(centre.X-spawn.Position.X,0,centre.Z-spawn.Position.Z).Unit
  local pos=spawn.Position+dir*8-Vector3.yAxis*1.8
  local m=kit.CargoCover:Clone();local frame=CFrame.lookAt(pos,pos+dir);m:PivotTo(frame)
  for _,p in m:GetDescendants()do if p:IsA('BasePart')then local rel=frame:ToObjectSpace(p.CFrame);p.Size*=Vector3.new(1,1.6,1);p.CFrame=frame*CFrame.new(rel.Position*Vector3.new(1,1.6,1))*rel.Rotation end end
  m.Name='SpawnSightlineBaffle';m.Parent=details
  local box,size=m:GetBoundingBox();local collider=Instance.new('Part');collider.Name='SpawnBaffleCollider';collider.Size=size;collider.CFrame=box;collider.Transparency=1;collider.Anchored=true;collider.CanCollide=true;collider.CanQuery=true;collider.Parent=details
 end
 if sector.Name=='Miasma'then
  local pipeSources=kit.IndustrialPipes:GetDescendants();local source
  for _,v in pipeSources do if v:IsA('MeshPart')and v.Name=='Straight Long'then source=v;break end end
  if source then for _,cluster in details:GetChildren()do if cluster.Name=='MiasmaUtilityCluster'then
   for _,offset in {Vector3.new(-2.2,-.2,0),Vector3.new(2.2,-.2,0)}do local p=source:Clone();p.Name='MeshPressureManifold';p.CFrame=cluster:GetPivot()*CFrame.new(offset)*CFrame.Angles(math.pi/2,0,0);p.Size=Vector3.new(.8,.8,5);p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.Parent=cluster end
  end end end
 end
 local doors,panes,meshes=0,0,0
 for _,p in sector:GetDescendants()do if p:IsA('Model')and p.Name=='InteractiveDoor'then doors+=1 elseif p:IsA('BasePart')and p.Material==Enum.Material.Glass then panes+=1 end;if p:IsA('MeshPart')then meshes+=1 end end
 sector:SetAttribute('DoorCount',doors);sector:SetAttribute('GlassCount',panes);sector:SetAttribute('TraversalRevision',1)
 results[sector.Name]={Doors=doors,Glass=panes,Meshes=meshes,NormalizedDoors=fixed}
end
return results

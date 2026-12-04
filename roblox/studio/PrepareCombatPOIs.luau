-- Curate generated layouts, add authored mesh detail, and expose modular spawn/socket data.
local SS=game.ServerStorage;local kit=SS.POIEnvironmentKit
local root=workspace:FindFirstChild('CombatPOIs')or Instance.new('Folder');root.Name='CombatPOIs';root.Parent=workspace
local C=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig)
local names={Vanguard='Vanguard Relay Depot Sector',Echo='Echo Signal Exchange Sector',Miasma='Miasma Containment Works Sector'}
local function part(parent,name,cf,size,color,transparency)
 local p=Instance.new('Part');p.Name=name;p.CFrame=cf;p.Size=size;p.Color=color;p.Transparency=transparency or 0;p.Anchored=true;p.CanCollide=not transparency;p.CanQuery=not transparency;p.CanTouch=false;p.Material=Enum.Material.Metal;p.Parent=parent;return p
end
local function clone(name,parent,cf)
 local m=kit[name]:Clone();m:PivotTo(cf);m.Parent=parent;return m
end
local result={}
for _,id in C.Order do
 local sector=root:FindFirstChild(id)or workspace:FindFirstChild(names[id]);if not sector then result[id]={Pending=true};continue end
 if sector:GetAttribute('CuratedRevision')then result[id]={AlreadyPrepared=true};continue end
 sector.Name=id;sector.Parent=root;sector:SetAttribute('ThemeHero',id);sector:SetAttribute('DisplayName',C.Maps[id].Name)
 local details=Instance.new('Folder');details.Name='AuthoredMeshDetail';details.Parent=sector
 local candidates={};local doors={};local panes={}
 for _,p in sector:GetDescendants()do
  if p:IsA('LuaSourceContainer')or p:IsA('PackageLink')then p:Destroy()
  elseif p:IsA('Model')and p.Name=='InteractiveDoor'then doors[#doors+1]=p
  elseif p:IsA('BasePart')then
   p.Anchored=true
   if p.Material==Enum.Material.Glass or p.Name=='BreakableGlass'or p.Parent.Name=='BreakableGlass'then panes[#panes+1]=p;p.CanQuery=true;p.CanCollide=true end
   if p:IsA('Part')and p.Transparency<.05 and p.Size.Y>7 and p.Size.Y<22 and((p.Size.X>=8 and p.Size.Z<2)or(p.Size.Z>=8 and p.Size.X<2))then candidates[#candidates+1]=p end
  end
 end
 -- Tile detail skins only over existing solid wall surfaces, preserving all openings.
 if kit:FindFirstChild('WallPanel')then for _,p in candidates do
  local alongX=p.Size.X>p.Size.Z;local width=alongX and p.Size.X or p.Size.Z;local depth=alongX and p.Size.Z or p.Size.X
  local count=math.ceil(width/12);local tileWidth=width/count
  for side=-1,1,2 do for i=1,count do
   local x=-width/2+tileWidth*(i-.5);local rot=alongX and(side==1 and 0 or math.pi)or(side==1 and math.pi/2 or -math.pi/2)
   local offset=alongX and Vector3.new(x,0,side*(depth/2+.06))or Vector3.new(side*(depth/2+.06),0,x)
   local m=clone('WallPanel',details,p.CFrame*CFrame.new(offset)*CFrame.Angles(0,rot,0));local sx=tileWidth/12;local sy=p.Size.Y/14
   local frame=m:GetPivot();for _,v in m:GetDescendants()do if v:IsA('BasePart')then local rel=frame:ToObjectSpace(v.CFrame);v.Size*=Vector3.new(sx,sy,1);v.CFrame=frame*CFrame.new(rel.Position*Vector3.new(sx,sy,1))*rel.Rotation end end
  end end
 end end
 for _,door in doors do
  local main=door.PrimaryPart or door:FindFirstChildWhichIsA('BasePart',true)
  if main then door.PrimaryPart=main
   local bay=clone('DoorBay',details,main.CFrame*CFrame.new(0,7-main.Size.Y*.5,-.2));bay.Name='ArmoredPortalFrame'
  end
 end
 -- Add mesh cover and thematic machinery in the external circulation pockets.
 local centre=C.Maps[id].Center
 for i,pos in {Vector3.new(-38,2,55),Vector3.new(36,2,-52),Vector3.new(0,2,42),Vector3.new(58,2,35),Vector3.new(-58,2,-38)}do
  local m=clone('CargoCover',details,CFrame.new(centre+pos)*CFrame.Angles(0,i%2*math.pi/2,0))
  local box,size=m:GetBoundingBox();local proxy=part(details,'MeshCoverCollider',box,Vector3.new(size.X*.94,size.Y*.96,size.Z*.94),Color3.new(),1);proxy.CanCollide=true;proxy.CanQuery=true
 end
 for i,pos in {Vector3.new(-40,3.5,-56),Vector3.new(39,3.5,53)}do
  local name=id=='Miasma'and 'FilterSkid'or 'SignalKiosk';local m=clone(name,details,CFrame.new(centre+pos));m.Name=id..'UtilityCluster'
 end
 local spawns=Instance.new('Folder');spawns.Name='Spawns';spawns.Parent=sector
 for i,pos in {Vector3.new(-64,0,-63),Vector3.new(64,0,63),Vector3.new(-64,0,63),Vector3.new(64,0,-63),Vector3.new(-72,0,0),Vector3.new(72,0,0)}do
  if id=='Vanguard'and i==5 then pos=Vector3.new(-36,0,38)end
  local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={sector}
  local hit=workspace:Raycast(centre+pos+Vector3.yAxis*3,-Vector3.yAxis*30,rp)
  local y=hit and hit.Position.Y or centre.Y
  part(spawns,'Spawn'..i,CFrame.lookAt(Vector3.new(centre.X+pos.X,y+5,centre.Z+pos.Z),Vector3.new(centre.X,y+5,centre.Z)),Vector3.one*.1,Color3.new(),1)
 end
 local sockets=Instance.new('Folder');sockets.Name='MapSockets';sockets.Parent=sector
 for _,pair in {{'North',Vector3.new(0,0,-80)},{'South',Vector3.new(0,0,80)},{'West',Vector3.new(-88,0,0)},{'East',Vector3.new(88,0,0)}}do part(sockets,pair[1],CFrame.new(centre+pair[2]),Vector3.one,Color3.new(),1)end
 sector:SetAttribute('CuratedRevision',1);sector:SetAttribute('DoorCount',#doors);sector:SetAttribute('GlassCount',#panes)
 local meshes=0;for _,p in sector:GetDescendants()do if p:IsA('MeshPart')then meshes+=1 end end
 result[id]={Doors=#doors,Glass=#panes,Meshes=meshes,WallSurfaces=#candidates,Spawns=6,Sockets=4}
 task.wait()
end
return result

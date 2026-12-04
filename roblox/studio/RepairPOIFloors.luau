-- Replace layered triangulated roads with a disjoint, merged pavement footprint.
-- Run in Edit. Original geometry stays in ServerStorage for recovery.
local ss=game:GetService('ServerStorage')
local backup=ss:FindFirstChild('BeforeFloorSurfaceRepair') or Instance.new('Folder')
backup.Name='BeforeFloorSurfaceRepair';backup.Parent=ss
local report={}
for _,id in {'Vanguard','Echo','Miasma'} do
 local map=workspace.CombatPOIs[id]
 if map:GetAttribute('FloorSurfaceRevision')==1 then continue end
 local archive=Instance.new('Folder');archive.Name=id;archive.Parent=backup
 local roads={}
 for _,v in map:GetDescendants() do if v:IsA('Model') and v.Name=='Road' then table.insert(roads,v) end end
 assert(#roads>0,'Missing original roads: '..id)
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances=roads
 local parts=0
 for _,road in roads do for _,p in road:GetDescendants() do if p:IsA('BasePart') then p.CanQuery=true;parts+=1 end end end
 local cx=({Vanguard=0,Echo=360,Miasma=720})[id]
 local step=.5;local columns=352;local rows=320;local rectangles={};local active={}
 for z=0,rows-1 do
  local spans={};local start=nil
  for x=0,columns do
   local hit=x<columns and workspace:Raycast(Vector3.new(cx-88+(x+.5)*step,12,620+(z+.5)*step),Vector3.new(0,-24,0),ray)
   if hit and not start then start=x end
   if not hit and start then
    local key=start..':'..x;local previous=active[key]
    if previous and previous.z1==z then previous.z1=z+1;spans[key]=previous
    else local rect={x0=start,x1=x,z0=z,z1=z+1};table.insert(rectangles,rect);spans[key]=rect end
    start=nil
   end
  end
  active=spans
  if z%16==0 then task.wait() end
 end
 for _,road in roads do road.Parent=archive end
 -- Subpixel metallic grid strips caused a second distant shimmer and crossed roads.
 local ground=map:FindFirstChild(id=='Echo' and 'Continuous Sector Foundation' or 'Depot Ground',true)
 local strips=0
 if ground then for _,p in ground:GetChildren() do if p:IsA('BasePart') and p.Name~='Box_001' then p.Parent=archive;strips+=1 end end end
 local folder=Instance.new('Folder');folder.Name='CleanPavement';folder.Parent=map
 local top=({Vanguard=.76,Echo=2.16,Miasma=4.34})[id]
 for i,r in rectangles do
  local p=Instance.new('Part');p.Name='Pavement_'..i;p.Anchored=true
  p.Size=Vector3.new((r.x1-r.x0)*step,.4,(r.z1-r.z0)*step)
  p.CFrame=CFrame.new(cx-88+(r.x0+r.x1)*step/2,top-.2,620+(r.z0+r.z1)*step/2)
  p.Material=Enum.Material.Asphalt;p.Color=Color3.fromRGB(53,59,59);p.Reflectance=0
  p.TopSurface=Enum.SurfaceType.Smooth;p.BottomSurface=Enum.SurfaceType.Smooth;p.Parent=folder
  if i%200==0 then task.wait() end
 end
 map:SetAttribute('FloorSurfaceRevision',1)
 report[id]={ArchivedRoadParts=parts,ArchivedGridStrips=strips,PavementRectangles=#rectangles,Top=top}
end
return report

-- Separate coincident outward-facing vertical surfaces, preserving original frames/sizes.
-- Excludes repaired pavement, terrain, dome/spawn enclosure and horizontal floor faces.
local root=workspace.CombatPOIs
local function axes(p) return {p.CFrame.RightVector,p.CFrame.UpVector,p.CFrame.LookVector},{p.Size.X,p.Size.Y,p.Size.Z} end
local function excluded(p,map)
 return not p:IsA('BasePart') or p.Transparency>.95 or p:IsDescendantOf(map.ArenaEnclosure) or p:IsDescendantOf(map.CleanPavement)
end
local function conflict(p,q)
 local pa,ps=axes(p);local qa,qs=axes(q);local delta=q.Position-p.Position
 for i,a in pa do if math.abs(a.Y)<.01 and ps[i]<4 then
  for j,b in qa do local dot=a:Dot(b)
   if math.abs(dot)>.99999 and qs[j]<4 then
    local d=delta:Dot(a);local aligned=dot>0 and 1 or -1
    for _,s in {-1,1} do
     if math.abs(s*ps[i]/2-d-s*aligned*qs[j]/2)<.04 then
      local area=1;local valid=true
      for k,c in pa do if k~=i then
       local extent=0;for l,e in qa do extent+=math.abs(c:Dot(e))*qs[l]/2 end
       local offset=delta:Dot(c)
       local overlap=math.min(ps[k]/2,offset+extent)-math.max(-ps[k]/2,offset-extent)
       if overlap<.2 then valid=false end;area*=math.max(0,overlap)
      end end
      if valid and area>.3 then return i,j,ps,qs end
     end
    end
   end
  end
 end end
end
local out={}
for _,id in {'Vanguard','Echo','Miasma'} do
 local map=root[id];local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map}
 local changed={};local repairs=0;local remaining=0
 for pass=1,12 do
  local found=0
  for n,p in map:GetDescendants() do
   if excluded(p,map) then continue end
   for _,q in workspace:GetPartBoundsInBox(p.CFrame,p.Size+Vector3.one*.09,params) do
    if q==p or excluded(q,map) then continue end
    local i,j,ps,qs=conflict(p,q)
    if i then
     found+=1
     if pass==12 then continue end
     -- Recess the smaller surface; large structural walls retain their silhouette.
     local pa=p.Size.X*p.Size.Y*p.Size.Z/ps[i];local qa=q.Size.X*q.Size.Y*q.Size.Z/qs[j]
     local target,axis,sizes=p,i,ps;if qa<pa then target,axis,sizes=q,j,qs end
     if sizes[axis]<=.035 then continue end
     if not target:GetAttribute('BeforeBuildingSeparationSize') then target:SetAttribute('BeforeBuildingSeparationSize',target.Size) end
     sizes[axis]=math.max(.025,sizes[axis]-.14)
     target.Size=Vector3.new(sizes[1],sizes[2],sizes[3]);target.Reflectance=0
     changed[target]=true;repairs+=1
    end
   end
   if n%400==0 then task.wait() end
  end
  remaining=found;if found==0 then break end
 end
 local count=0;for _ in changed do count+=1 end
 out[id]={ChangedParts=count,SeparationAdjustments=repairs,RemainingPairs=remaining}
 map:SetAttribute('BuildingSurfaceRevision',1)
end
return out

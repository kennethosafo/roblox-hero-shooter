-- Match generated door leaves to actual collision-wall gaps, not prefab pivots.
local results={}
local function bounds(p)
 local half=p.Size*.5;local a,b=Vector3.one*math.huge,-Vector3.one*math.huge
 for _,x in {-1,1}do for _,y in {-1,1}do for _,z in {-1,1}do local q=p.CFrame*Vector3.new(half.X*x,half.Y*y,half.Z*z);a=a:Min(q);b=b:Max(q)end end end;return a,b
end
for _,sector in workspace.CombatPOIs:GetChildren()do
 for _,m in sector.AuthoredMeshDetail:GetChildren()do if m.Name=='ArmoredPortalFrame'then m:Destroy()end end
 local count=0;local failed={};local used={}
 for _,door in sector:GetDescendants()do if door:IsA('Model')and door.Name=='InteractiveDoor'then
  local room=door.Parent;local groups={};local centre=Vector3.zero;local n=0
  for _,p in room:GetChildren()do if p:IsA('Part')and p.CanCollide and p.Material~=Enum.Material.Glass then
   local a,b=bounds(p);local size=b-a
   if size.Y>=7 and size.Y<=17 then
    local axis,width,plane,lo,hi
    if size.X<1.6 and size.Z>4 then axis='X';width=size.Z;plane=(a.X+b.X)/2;lo=a.Z;hi=b.Z
    elseif size.Z<1.6 and size.X>4 then axis='Z';width=size.X;plane=(a.Z+b.Z)/2;lo=a.X;hi=b.X end
    if axis then local key=axis..':'..math.floor(plane*5+.5)..':'..math.floor(a.Y*2+.5);local g=groups[key]or{Axis=axis,Plane=plane,Bottom=a.Y,Top=b.Y,Spans={}};groups[key]=g;g.Spans[#g.Spans+1]={Lo=lo,Hi=hi};centre+=p.Position;n+=1 end
   end
  end end
  if n>0 then centre/=n end
  local best,score
  for key,g in groups do table.sort(g.Spans,function(a,b)return a.Lo<b.Lo end)
   local finish=g.Spans[1].Hi
   for i=2,#g.Spans do local gap=g.Spans[i].Lo-finish
    if gap>=5 and gap<=12 then
     local mid=(finish+g.Spans[i].Lo)*.5;local y=g.Bottom+math.min(10,g.Top-g.Bottom)*.5
     local pos=g.Axis=='X'and Vector3.new(g.Plane,y,mid)or Vector3.new(mid,y,g.Plane)
     local code=key..':'..math.floor(mid*5+.5)
     local distance=(pos-door:GetPivot().Position).Magnitude
     if not used[code]and(not score or distance<score)then best={Group=g,Position=pos,Gap=gap,Code=code};score=distance end
    end;finish=math.max(finish,g.Spans[i].Hi)
   end
  end
  if best and score<24 then
   used[best.Code]=true;local g=best.Group
   local normal=g.Axis=='X'and Vector3.new(best.Position.X>=centre.X and 1 or -1,0,0)or Vector3.new(0,0,best.Position.Z>=centre.Z and 1 or -1)
   local target=CFrame.lookAt(best.Position,best.Position+normal);local box,size=door:GetBoundingBox();local scale=Vector3.new((best.Gap-.25)/size.X,math.min(10,g.Top-g.Bottom)/size.Y,1)
   local biggest,vol=nil,0
   for _,p in door:GetDescendants()do if p:IsA('BasePart')then local rel=box:ToObjectSpace(p.CFrame);p.CFrame=target*CFrame.new(rel.Position*scale)*rel.Rotation;p.Size*=scale;local v=p.Size.X*p.Size.Y*p.Size.Z;if v>vol then vol=v;biggest=p end end end
   door.PrimaryPart=biggest;door:SetAttribute('OpeningAligned',true)
   local frame=game.ServerStorage.POIEnvironmentKit.DoorBay:Clone();frame.Name='ArmoredPortalFrame';frame:PivotTo(target*CFrame.new(0,7-math.min(10,g.Top-g.Bottom)*.5,-.2));frame.Parent=sector.AuthoredMeshDetail;count+=1
  else failed[#failed+1]={Door=door:GetFullName(),Nearest=score}end
 end end
 results[sector.Name]={Aligned=count,Failed=failed}
end
return results

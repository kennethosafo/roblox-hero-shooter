-- Find standing-height, wall-free spawn courts with a clear initial view.
local function worldSize(p)
 local s=p.Size;local r,u,l=p.CFrame.RightVector,p.CFrame.UpVector,p.CFrame.LookVector
 return Vector3.new(math.abs(r.X)*s.X+math.abs(u.X)*s.Y+math.abs(l.X)*s.Z,math.abs(r.Y)*s.X+math.abs(u.Y)*s.Y+math.abs(l.Y)*s.Z,math.abs(r.Z)*s.X+math.abs(u.Z)*s.Y+math.abs(l.Z)*s.Z)
end
local C=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig);local results={}
for _,id in C.Order do
 local sector=workspace.CombatPOIs[id];local centre=C.Maps[id].Center;local chosen={};local report={}
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Include;ray.FilterDescendantsInstances={sector};ray.RespectCanCollide=true
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={sector};overlap.RespectCanCollide=true
 for _,spawn in sector.Spawns:GetChildren()do
  local original=spawn.Position;local best,bestScore,bestDirection
  for x=-12,12 do for z=-12,12 do
   local p=Vector3.new(original.X+x*4,centre.Y+8,original.Z+z*4)
   if math.abs(p.X-centre.X)>82 or math.abs(p.Z-centre.Z)>74 then continue end
   local floor=workspace:Raycast(p,-Vector3.yAxis*40,ray);if not floor or floor.Normal.Y<.8 then continue end
   local fs=worldSize(floor.Instance);if fs.Y>8 or fs.X*fs.Z<100 or math.min(fs.X,fs.Z)<5 then continue end
   local feet=floor.Position+Vector3.yAxis*.1
   local occupied=workspace:GetPartBoundsInBox(CFrame.new(feet+Vector3.yAxis*3.6),Vector3.new(3.2,6.8,3.2),overlap)
   if #occupied>0 then continue end
   local direction=Vector3.new(centre.X-feet.X,0,centre.Z-feet.Z).Unit
   local facing;for _,d in {direction,Vector3.xAxis,-Vector3.xAxis,Vector3.zAxis,-Vector3.zAxis}do if not workspace:Raycast(feet+Vector3.yAxis*5,d*7,ray)then facing=d;break end end;if not facing then continue end
   local near=false;for _,v in chosen do if(v-feet).Magnitude<20 then near=true end end;if near then continue end
   local score=(Vector3.new(original.X,feet.Y,original.Z)-feet).Magnitude
   if not bestScore or score<bestScore then best=feet;bestScore=score;bestDirection=facing end
  end end
  assert(best,'No clear spawn near '..spawn:GetFullName())
  spawn.CFrame=CFrame.lookAt(best+Vector3.yAxis*5,best+Vector3.yAxis*5+bestDirection);chosen[#chosen+1]=best
  report[#report+1]={Name=spawn.Name,Shift=bestScore,Position=tostring(spawn.Position)};task.wait()
 end
 results[id]=report
end
return results

-- Three non-overlapping, geometry-checked positions within each fixed squad bay.
local count=0
for _,map in workspace.CombatPOIs:GetChildren()do
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={map};overlap.RespectCanCollide=true
 for _,spawn in map.Spawns:GetChildren()do
  local old=spawn:FindFirstChild('SquadSlots');if old then old:Destroy()end
  local folder=Instance.new('Folder');folder.Name='SquadSlots';folder.Parent=spawn;local chosen={}
  for _,xy in {{0,0},{0,3.5},{0,-3.5},{3.5,0},{-3.5,0},{3.5,3.5},{-3.5,3.5},{3.5,-3.5},{-3.5,-3.5},{0,6},{0,-6},{6,0},{-6,0}}do
   local cf=spawn.CFrame*CFrame.new(xy[1],0,xy[2]);local parts=workspace:GetPartBoundsInBox(cf*CFrame.new(0,-1.3,0),Vector3.new(2.7,6.5,2.7),overlap)
   local clear=#parts==0
   for _,p in chosen do if(p-cf.Position).Magnitude<3.1 then clear=false end end
   if clear then
    local marker=Instance.new('Part');marker.Name='Slot'..(#chosen+1);marker.Size=Vector3.one;marker.CFrame=cf;marker.Transparency=1;marker.Anchored=true;marker.CanCollide=false;marker.CanQuery=false;marker.CanTouch=false;marker.Parent=folder
    table.insert(chosen,cf.Position);count+=1;if #chosen==3 then break end
   end
  end
  assert(#chosen==3,'Cannot fit squad in '..spawn:GetFullName())
 end
end
return count..' clear squad positions installed.'

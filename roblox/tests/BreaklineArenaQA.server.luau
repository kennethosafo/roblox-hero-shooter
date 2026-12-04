-- Native geometry / navigation regression. Inject only into a Studio playtest.
local results={Checks=0,Errors={},Paths={}}
local function check(ok,name)results.Checks+=1;if not ok then table.insert(results.Errors,name)end end
for _,map in workspace.CombatPOIs:GetChildren()do
 local spawns=map.Spawns:GetChildren();table.sort(spawns,function(a,b)return a.Name<b.Name end)
 local overlap=OverlapParams.new();overlap.FilterType=Enum.RaycastFilterType.Include;overlap.FilterDescendantsInstances={map};overlap.RespectCanCollide=true
 local rays=RaycastParams.new();rays.FilterType=Enum.RaycastFilterType.Include;rays.FilterDescendantsInstances={map};rays.RespectCanCollide=true
 for _,spawn in spawns do
  check(spawn:FindFirstChild('SquadSlots')and #spawn.SquadSlots:GetChildren()==3,map.Name..spawn.Name..' has three slots')
  for _,slot in spawn.SquadSlots:GetChildren()do
   check(#workspace:GetPartBoundsInBox(slot.CFrame*CFrame.new(0,-1.3,0),Vector3.new(2.7,6.5,2.7),overlap)==0,map.Name..spawn.Name..slot.Name..' clear standing volume')
  end
 end
 for a=1,6 do for b=a+1,6 do for _,left in spawns[a].SquadSlots:GetChildren()do for _,right in spawns[b].SquadSlots:GetChildren()do
  local origin=left.Position+Vector3.yAxis
  check(workspace:Raycast(origin,right.Position+Vector3.yAxis-origin,rays)~=nil,map.Name..' starting sightline '..a..':'..left.Name..' / '..b..':'..right.Name)
 end end end end
 local boundary=RaycastParams.new();boundary.FilterType=Enum.RaycastFilterType.Include;boundary.FilterDescendantsInstances={map.ArenaEnclosure};boundary.RespectCanCollide=true
 local cfg=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig).Maps[map.Name]
 for _,height in {5,25,45}do for angle=0,356,4 do
  local d=Vector3.new(math.cos(math.rad(angle)),0,math.sin(math.rad(angle)))
  check(workspace:Raycast(cfg.Center+Vector3.yAxis*height,d*250,boundary)~=nil,map.Name..' opaque dome '..height..' / '..angle)
 end end
 for index=2,6 do
  local path=game:GetService('PathfindingService'):CreatePath({AgentRadius=1.5,AgentHeight=6,AgentCanJump=true,AgentCanClimb=false})
  local ok,err=pcall(function()path:ComputeAsync(spawns[1].Position,spawns[index].Position)end)
  local status=ok and tostring(path.Status)or tostring(err);table.insert(results.Paths,{Map=map.Name,From=spawns[1].Name,To=spawns[index].Name,Status=status})
  check(ok and path.Status==Enum.PathStatus.Success,map.Name..' navigable bays 1 / '..index)
 end
 task.wait()
end
results.Passed=#results.Errors==0;workspace:SetAttribute('BreaklineArenaQA',game.HttpService:JSONEncode(results))

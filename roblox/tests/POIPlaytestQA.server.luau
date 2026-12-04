-- Native Play integration fixture; not part of the production project mapping.
local results={Checks={},Navigation={}};local function check(n,v)results.Checks[n]=v==true;assert(v,n)end
local function run()
 local root=workspace.CombatPOIs
 for _,id in {'Vanguard','Echo','Miasma'}do
  local map=root[id];check(id..' six spawns',#map.Spawns:GetChildren()==6);check(id..' four connection sockets',#map.MapSockets:GetChildren()==4)
  local doors,glass,meshes=0,0,0
  for _,p in map:GetDescendants()do
   if p.Name:find('InteractiveDoor',1,true)then doors+=1 end
   if p:IsA('BasePart')and p.Material==Enum.Material.Glass then glass+=1 end
   if p:IsA('MeshPart')then meshes+=1 end
  end
  check(id..' no door leaves',doors==0);check(id..' no glass panes',glass==0);check(id..' detailed mesh kit',meshes>100)
  local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={map};params.RespectCanCollide=true
  local spawns=map.Spawns:GetChildren();for _,v in spawns do
   local feet=v.Position-Vector3.yAxis*5
   check(id..' '..v.Name..' standing clearance',#workspace:GetPartBoundsInBox(CFrame.new(feet+Vector3.yAxis*3.6),Vector3.new(3.2,6.8,3.2),params)==0)
  end
  local routes={};for i=1,5,2 do
   local path=game:GetService('PathfindingService'):CreatePath({AgentRadius=1.5,AgentHeight=6,AgentCanJump=true,AgentCanClimb=false})
   path:ComputeAsync(spawns[i].Position,spawns[i+1].Position)
   routes[#routes+1]={Passed=path.Status==Enum.PathStatus.Success,Status=tostring(path.Status),Waypoints=#path:GetWaypoints()}
   check(id..' paired route '..i,path.Status==Enum.PathStatus.Success)
  end;results.Navigation[id]=routes
 end
 check('Vector hidden',require(game.ReplicatedStorage.HeroMovement.HeroRegistry).Heroes.Vector.Hidden==true)
 check('Vector preview hidden',workspace.NewHeroCandidates:FindFirstChild('Vector Candidate')==nil)
 local p=game.Players:GetPlayers()[1];local S=require(game.ServerScriptService.HeroPlaytestService)
 S.handle(p,'EnterLobby');local previous=S.States[p].Hero;S.handle(p,'Hero','Vector')
 check('Hidden hero cannot select',S.States[p].Hero==previous)
 S.handle(p,'Deploy',{POI='invalid',Hero='Miasma'})
 check('Direct sector deployment disabled',p:GetAttribute('ActivePOI')==nil)
end
local ok,err=pcall(run);results.Passed=ok;results.Error=err;workspace:SetAttribute('POIPlaytestQA',game.HttpService:JSONEncode(results));print('[POIPlaytestQA]',ok,err or '')

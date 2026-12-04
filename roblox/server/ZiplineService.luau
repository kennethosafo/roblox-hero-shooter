-- Server-authoritative, authored routes only. No client-supplied destinations.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local movement=game.ReplicatedStorage:WaitForChild("HeroMovement")
local Query=require(movement.MovementQuery)
local defaults=require(movement.MovementConfig)
local settings=movement:WaitForChild("Settings")
local Service={}
local active={}
local lastUse={}
local connections={}
local function value(name,maxValue)
 local n=settings:GetAttribute(name)
 if type(n)~="number" or n~=n or n<=0 then n=defaults[name] end
 return math.clamp(n,.1,maxValue)
end
local function route(model,character)
 if not model or not model:IsA("Model") or model.Parent~=workspace:FindFirstChild("HeroZiplines") then return nil,"unknown route" end
 local points={}
 for _,name in {"Start","End","Exit"} do
  local p=model:FindFirstChild(name)
  if not p or not p:IsA("BasePart") or not p.Anchored then return nil,"invalid "..name end
  points[name]=p
 end
 local r=character:FindFirstChild("HumanoidRootPart");local h=character:FindFirstChildOfClass("Humanoid")
 if not r or not h then return nil,"missing character" end
 local direction=Query.flat(points.Exit.Position-points.End.Position)
 if direction.Magnitude<.1 then direction=Vector3.new(0,0,-1) else direction=direction.Unit end
 local lift=Vector3.new(0,-value("ZiplineRideOffset",4),0)-direction*value("ZiplineStandoff",2)
 local hip=character:GetAttribute("StandingHipHeight") or h.HipHeight
 local exit=points.Exit.Position+Vector3.new(0,Query.standHeight(h,r,hip)+.15,0)
 local ground=workspace:Raycast(exit,Vector3.new(0,-Query.standHeight(h,r,hip)-.65,0),Query.params(character))
 if not ground or ground.Normal.Y<.65 or math.abs(ground.Position.Y-points.Exit.Position.Y)>.5 then return nil,"unsupported exit" end
 if (points.End.Position-points.Start.Position).Magnitude>400 or points.End.Position.Y<=points.Start.Position.Y then return nil,"invalid span" end
 return {points.Start.Position+lift,points.End.Position+lift,exit},points
end
local function blocked(ch,a,b)
 local size=Query.bodySize(ch.HumanoidRootPart)
 if not Query.clear(ch,b+Vector3.new(0,.5,0),size) then return true end
 local delta=b-a
 return delta.Magnitude>.01 and workspace:Blockcast(CFrame.new(a+Vector3.new(0,.5,0)),size,delta,Query.params(ch))~=nil
end
local function finish(player,reason)
 local s=active[player];if not s then return end;active[player]=nil
 if s.connection then s.connection:Disconnect() end
 if s.root.Parent then s.root.Anchored=s.wasAnchored;s.root.AssemblyLinearVelocity=Vector3.zero end
 if s.h.Parent then s.h.AutoRotate=s.autoRotate;s.h.PlatformStand=s.platformStand end
 if s.character.Parent then
  s.character:SetAttribute("ZiplinePhase",nil);s.character:SetAttribute("MovementState","Walk");s.character:SetAttribute("ZiplineResult",reason)
 end
 lastUse[player]=os.clock()
end
function Service.TryRide(player,model)
 local ch=player.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid");local r=ch and ch:FindFirstChild("HumanoidRootPart")
 if not h or not r or h.Health<=0 or r.Anchored or h.SeatPart or active[player] then return false,"unavailable" end
 if os.clock()-(lastUse[player] or -100)<1 then return false,"cooldown" end
 local path,points=route(model,ch);if not path then return false,points end
 local range=value("ZiplineRange",12)
 if (r.Position-points.Start.Position).Magnitude>range+.5 then return false,"too far" end
 local sight=workspace:Raycast(r.Position,points.Start.Position-r.Position,Query.params(ch))
 if sight then return false,"blocked approach" end
 local previous=r.Position
 for _,p in path do if blocked(ch,previous,p) then return false,"blocked route" end;previous=p end
 local s={character=ch,h=h,root=r,wasAnchored=r.Anchored,autoRotate=h.AutoRotate,platformStand=h.PlatformStand,
  index=1,elapsed=0,totalElapsed=0,from=r.Position,path=path,points=points,frames={points.Start.CFrame,points.End.CFrame,points.Exit.CFrame}}
 active[player]=s
 ch:SetAttribute("ZiplinePhase","Attach");ch:SetAttribute("MovementState","Zipline");ch:SetAttribute("ZiplineResult","riding")
 h.HipHeight=ch:GetAttribute("StandingHipHeight") or h.HipHeight;h.AutoRotate=false;h.PlatformStand=true
 r.AssemblyLinearVelocity=Vector3.zero;r.Anchored=true
 s.connection=RunService.Heartbeat:Connect(function(dt)
  s.totalElapsed+=dt
  if s.totalElapsed>20 then finish(player,"timeout");return end
  if player.Character~=ch or not ch.Parent or not r.Parent or h.Health<=0 then finish(player,"cancelled");return end
  if not model.Parent then finish(player,"route removed");return end
  for i,name in {"Start","End","Exit"} do if not points[name].Parent or points[name].CFrame~=s.frames[i] then finish(player,"route changed");return end end
  local destination=path[s.index]
  local duration=s.index==1 and .18 or (s.index==3 and .4 or (destination-s.from).Magnitude/value("ZiplineSpeed",80))
  s.elapsed+=dt;local t=math.clamp(s.elapsed/math.max(duration,.1),0,1)
  local alpha=t*t*(3-2*t)
  local nextPosition=s.from:Lerp(destination,alpha)
  if blocked(ch,r.Position,nextPosition) then finish(player,"route obstructed");return end
  local look=Query.flat(path[3]-path[2]);if look.Magnitude<.1 then look=Vector3.new(0,0,-1) end
  r.CFrame=CFrame.lookAt(nextPosition,nextPosition+look)
  if t>=1 then
   s.index+=1;s.elapsed=0;s.from=destination
   ch:SetAttribute("ZiplinePhase",s.index==2 and "Ascend" or "Exit")
   if s.index>#path then finish(player,"arrived") end
  end
 end)
 return true,"riding"
end
local function bind(model)
 if not model:IsA("Model") then return end
 local start=model:FindFirstChild("Start");if not start or not start:IsA("BasePart") then return end
 local prompt=start:FindFirstChildOfClass("ProximityPrompt") or Instance.new("ProximityPrompt")
 prompt.Name="TakeZipline";prompt.ActionText="Take zipline";prompt.ObjectText="Rooftop zipline"
 prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
 prompt.MaxActivationDistance=value("ZiplineRange",12);prompt.RequiresLineOfSight=false;prompt.HoldDuration=.1;prompt.Parent=start
 connections[model]=prompt.Triggered:Connect(function(player)
  local ok,reason=Service.TryRide(player,model)
  if not ok and player.Character then player.Character:SetAttribute("ZiplineResult",reason) end
 end)
end
function Service.Start()
 if Service.started then return end;Service.started=true
 local folder=workspace:FindFirstChild("HeroZiplines") or Instance.new("Folder",workspace);folder.Name="HeroZiplines"
 for _,m in folder:GetChildren() do bind(m) end
 folder.ChildAdded:Connect(bind)
 folder.ChildRemoved:Connect(function(m)if connections[m] then connections[m]:Disconnect();connections[m]=nil end end)
 Players.PlayerRemoving:Connect(function(p)finish(p,"left");lastUse[p]=nil end)
end
return Service

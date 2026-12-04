local A={States={},Grapples={},Lines={},Rides={}};local started=false
local Players=game:GetService('Players');local Run=game:GetService('RunService');local F=game.ReplicatedStorage:WaitForChild('HeroAbilities')
local Cable=require(F.VectorCable);local V=require(F.VectorVisual);local C=require(F.VectorConfig);local Q=require(F.VectorQuery);local world
local function now()return workspace:GetServerTimeNow()end
local function alive(p)
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
 if h and r and h.Health>0 then return c,h,r end
end
local function valid(p)
 local c,h,r=alive(p);local s=A.States[p];local weapons=require(game.ServerScriptService.HeroWeaponService).States[p]
 if c and s and c:GetAttribute('HeroId')=='Vector'and not c:GetAttribute('UsingSupply')and not c:GetAttribute('FragEquipped')and c:GetAttribute('MovementState')~='Zipline'and not(weapons and weapons.Reloading)then return c,h,r end
end
local function publish(p)
 local c=p.Character;local s=A.States[p];if c and s then c:SetAttribute('GrappleCharges',s.Charges);c:SetAttribute('GrappleRechargeAt',s.RechargeAt or 0);c:SetAttribute('VectorUltimateAt',s.UltimateAt)end
end
local function part(name,pos,size,color,parent)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CanTouch=false;p.Size=size;p.Position=pos;p.Color=color;p.Material=Enum.Material.Metal;p.Parent=parent;return p
end
function A.release(p,reason)
 local d=A.Grapples[p];if not d then return end;A.Grapples[p]=nil
 if d.Model.Parent then d.Model:Destroy()end;if d.Mount.Parent then d.Mount:Destroy()end;if d.Wrist.Parent then d.Wrist:Destroy()end
 local c=d.Character;if c.Parent then c:SetAttribute('GrappleAnchor',nil);c:SetAttribute('GrappleAttachAt',nil);c:SetAttribute('GrappleMomentumUntil',now()+C.Grapple.ReleaseGrace);c:SetAttribute('GrappleResult',reason)end
end
function A.finishRide(p,reason,jump)
 local d=A.Rides[p];if not d then return end;A.Rides[p]=nil
 local c=d.Character;local r=d.Root;local h=d.Humanoid
 if r.Parent then r.Anchored=false;r.AssemblyLinearVelocity=d.Direction*C.Zipline.Speed+(jump and Vector3.new(0,24,0)or Vector3.zero)end
 if h.Parent then h.PlatformStand=false;h.AutoRotate=false end
 if c.Parent then c:SetAttribute('MovementState','Walk');c:SetAttribute('ZiplinePhase',nil);c:SetAttribute('VectorZipline',nil);c:SetAttribute('GrappleMomentumUntil',now()+C.Grapple.ReleaseGrace);c:SetAttribute('ZiplineResult',reason)end
end
function A.ride(p,line)
 local d=A.Lines[line];local c,h,r=alive(p)
 if not d or not c or r.Anchored or A.Rides[p]or c:GetAttribute('UsingSupply')or c:GetAttribute('MovementState')=='Zipline'then return false end
 local s=A.States[p];if s and now()<(s.RideAt or 0)then return false end
 local point,t=Q.closest(d.Start,d.Finish,r.Position+Vector3.new(0,C.Zipline.HangOffset,0))
 if(r.Position-point).Magnitude>C.Zipline.AttachRange then return false end
 local sight=workspace:Raycast(r.Position,point-r.Position,Q.params(c));if sight then return false end
 A.release(p,'zipline');local forward=r.CFrame.LookVector;local span=(d.Finish-d.Start).Unit
 local sign=forward:Dot(span)>=0 and 1 or -1
 if t<.03 then sign=1 elseif t>.97 then sign=-1 end
 local offset=C.Zipline.HangOffset
 local target=point-Vector3.yAxis*offset
 local riderBox,riderSize=Q.riderBox(c,r.Position)
 if workspace:Blockcast(riderBox,riderSize,target-r.Position,Q.params(c))then return false end
 r.AssemblyLinearVelocity=Vector3.zero;r.Anchored=true;h.PlatformStand=true;h.HipHeight=c:GetAttribute('StandingHipHeight')or h.HipHeight
 A.Rides[p]={Character=c,Humanoid=h,Root=r,Line=line,T=t,Sign=sign,Direction=span*sign,Offset=offset,Joined=now()}
 if s then s.RideAt=now()+.6 end
 c:SetAttribute('MovementState','Zipline');c:SetAttribute('ZiplinePhase','Ascend');c:SetAttribute('VectorZipline',true);return true
end
function A.deploy(p,a,b,meta)
 local model=Instance.new('Model');model.Name='VectorZipline';model:SetAttribute('OwnerId',p.UserId)
 local start=part('Start',a,Vector3.new(.35,.35,.35),Color3.fromRGB(255,193,86),model);local finish=part('End',b,Vector3.new(.35,.35,.35),start.Color,model)
 start.Transparency=1;finish.Transparency=1
 V.anchor(model,a,b,C.Zipline.PostHeight)
 if meta and meta.Wall then V.wallAnchor(model,meta.EndSurface,meta.EndNormal)else V.anchor(model,b,a,C.Zipline.PostHeight)end
 model:SetAttribute('WallEnd',meta and meta.Wall or false)
 local at=Instance.new('Attachment');at.Parent=start;local bt=Instance.new('Attachment');bt.Parent=finish;Cable.build(at,bt,start,.17)
 for _,post in {start,finish}do
  local prompt=Instance.new('ProximityPrompt');prompt.Name='RideVectorZipline';prompt.ActionText='Ride zipline';prompt.ObjectText='Vector cable';prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.MaxActivationDistance=C.Zipline.AttachRange;prompt.RequiresLineOfSight=false;prompt.HoldDuration=0;prompt.Parent=post;prompt.Triggered:Connect(function(user)A.ride(user,model)end)
 end
 model.PrimaryPart=start;A.Lines[model]={Owner=p,Start=a,Finish=b,Ends=now()+C.Zipline.Lifetime};model.Parent=world
 local owned={};for m,d in A.Lines do if d.Owner==p then table.insert(owned,{Model=m,Ends=d.Ends})end end
 table.sort(owned,function(x,y)return x.Ends<y.Ends end);if #owned>C.Zipline.MaxPerOwner then local old=owned[1].Model;A.Lines[old]=nil;old:Destroy()end
 return model
end
function A.handle(p,action,data)
 if p:GetAttribute('SessionPhase') and p:GetAttribute('SessionPhase')~='Match'then return false,'Not in a match' end
 if action=='Release'then A.release(p,'released');return true end
 if action=='Dismount'then A.finishRide(p,'jumped',true);return true end
 if action=='Ride'then if typeof(data)=='Instance'then return A.ride(p,data)end;return false end
 local c,h,r=valid(p);if not c then return false end;local s=A.States[p];if now()<(s.NextInput or 0)then return false end;s.NextInput=now()+.15
 local direction=type(data)=='table'and data.Direction or nil
 if action=='Grapple'then
  if A.Grapples[p]then A.release(p,'released');return true end
  if s.Charges<=0 then return false end
  local hit=Q.target(c,direction,C.Grapple.Range);if not hit then return false end
  local direct=workspace:Raycast(r.Position,hit.Position-r.Position,Q.params(c));if direct and(direct.Position-hit.Position).Magnitude>1 then return false end
  local model=Instance.new('Model');model.Name='VectorGrapple';model:SetAttribute('OwnerId',p.UserId)
  local hook=part('Hook',hit.Position,Vector3.new(.28,.28,.50),Color3.fromRGB(107,240,245),model);hook.Transparency=1;hook.CFrame=CFrame.lookAt(hit.Position,hit.Position-hit.Normal)
  V.clone('GrappleHook',model,hook.CFrame*CFrame.new(0,0,.32))
  local target=Instance.new('Attachment');target.Parent=hook
  local mount=Instance.new('Attachment');mount.Name='GrappleRootMount';mount.Parent=r
  local wrist=Instance.new('Attachment');wrist.Name='GrappleWrist';wrist.Parent=c:FindFirstChild('LeftHand')or r;wrist.CFrame=require(game.ReplicatedStorage.HeroWeapons.WeaponHandling).contact(wrist.Parent)
  Cable.build(wrist,target,hook,.12)
  local rope=Instance.new('RopeConstraint');rope.Name='SwingRope';rope.Attachment0=mount;rope.Attachment1=target;rope.Length=(hit.Position-r.Position).Magnitude+.5;rope.Visible=false;rope.Enabled=false;rope.Restitution=0;rope.WinchEnabled=false;rope.WinchTarget=5;rope.WinchSpeed=C.Grapple.ReelSpeed;rope.WinchForce=r.AssemblyMass*C.Grapple.ForcePerMass;rope.WinchResponsiveness=18;rope.Parent=hook
  local launched=now();local arrival=launched+math.clamp(hit.Distance/C.Grapple.HookSpeed,.08,.4);model:SetAttribute('LaunchedAt',launched);model:SetAttribute('AttachAt',arrival);model.Parent=world
  A.Grapples[p]={Character=c,Root=r,Humanoid=h,Model=model,Hook=hook,Rope=rope,Mount=mount,Wrist=wrist,AttachAt=arrival,Ends=arrival+C.Grapple.Duration,Position=hit.Position,Attached=false}
  s.Charges-=1;if not s.RechargeAt then s.RechargeAt=now()+C.Grapple.Recharge end;publish(p)
  c:SetAttribute('GrappleAnchor',hit.Position);c:SetAttribute('GrappleAttachAt',arrival);c:SetAttribute('GrappleMomentumUntil',arrival+C.Grapple.Duration+C.Grapple.ReleaseGrace);return true
 elseif action=='Zipline'then
  if now()<s.UltimateAt or A.Grapples[p]then return false end
  local a,b,meta=Q.zip(c,direction);if not a then return false end
  A.deploy(p,a,b,meta);s.UltimateAt=now()+C.Zipline.Cooldown;publish(p);return true
 end
 return false
end
function A.start()
 if started then return end;started=true;world=workspace:FindFirstChild('VectorAbilities')or Instance.new('Folder');world.Name='VectorAbilities';world.Parent=workspace
 local function bind(p)
  local function spawn(c)A.release(p,'respawn');A.finishRide(p,'respawn');A.States[p]={Charges=C.Grapple.Charges,UltimateAt=0};publish(p);local h=c:WaitForChild('Humanoid',10);if h then h.Died:Once(function()A.release(p,'death');A.finishRide(p,'death')end)end end
  p.CharacterAdded:Connect(spawn);if p.Character then task.spawn(spawn,p.Character)end
 end
 Players.PlayerAdded:Connect(bind);for _,p in Players:GetPlayers()do bind(p)end
 Players.PlayerRemoving:Connect(function(p)A.release(p,'left');A.finishRide(p,'left');A.States[p]=nil;for model,d in A.Lines do if d.Owner==p then model:Destroy();A.Lines[model]=nil end end end)
 F.VectorAction.OnServerEvent:Connect(A.handle)
 Run.Heartbeat:Connect(function(dt)
  local time=now()
  for p,s in A.States do if s.RechargeAt and time>=s.RechargeAt then s.Charges=math.min(C.Grapple.Charges,s.Charges+1);s.RechargeAt=s.Charges<C.Grapple.Charges and time+C.Grapple.Recharge or nil;publish(p)end end
  for p,d in A.Grapples do
   local c,h,r=alive(p)
   if c~=d.Character or not c or c:GetAttribute('HeroId')~='Vector'or time>d.Ends or c:GetAttribute('UsingSupply')or not d.Model.Parent then A.release(p,'ended');continue end
   if time>=d.AttachAt and not d.Attached then d.Attached=true;d.Rope.Enabled=true;d.Rope.WinchEnabled=true;h:ChangeState(Enum.HumanoidStateType.Freefall)end
   local delta=d.Position-r.Position;local hit=workspace:Raycast(r.Position,delta,Q.params(c))
   if(hit and(hit.Position-d.Position).Magnitude>2)or delta.Magnitude<6 or delta.Magnitude>C.Grapple.Range*1.6 then A.release(p,'reached or blocked')end
  end
  for m,d in A.Lines do if not m.Parent or time>d.Ends then m:Destroy();A.Lines[m]=nil end end
  for p,d in A.Rides do
   local line=A.Lines[d.Line];local c,h,r=alive(p)
   if not line or c~=d.Character or not c or time-d.Joined>(line and(line.Finish-line.Start).Magnitude/C.Zipline.Speed+3 or 15) then A.finishRide(p,'ended');continue end
   local length=(line.Finish-line.Start).Magnitude;local t=math.clamp(d.T+d.Sign*C.Zipline.Speed*math.min(dt,.1)/length,0,1)
   local position=line.Start:Lerp(line.Finish,t)-Vector3.yAxis*d.Offset
   local riderBox,riderSize=Q.riderBox(c,r.Position)
   local blocked=workspace:Blockcast(riderBox,riderSize,position-r.Position,Q.params(c))
   if blocked then A.finishRide(p,'obstructed');continue end
   r.CFrame=CFrame.lookAt(position,position+d.Direction);d.T=t
   if t<=0 or t>=1 then A.finishRide(p,'arrived')end
  end
 end)
end
return A

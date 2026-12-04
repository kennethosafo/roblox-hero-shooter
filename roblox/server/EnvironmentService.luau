-- Server-owned reusable doors and breakable glazing, shared by all POIs.
local E={Doors={},Panes={}};local Tween=game:GetService('TweenService');local Debris=game:GetService('Debris')
local function occupied(cf,size)
 local params=OverlapParams.new();params.FilterType=Enum.RaycastFilterType.Include
 local list={};for _,p in game.Players:GetPlayers()do if p.Character then list[#list+1]=p.Character end end;params.FilterDescendantsInstances=list
 for _,p in workspace:GetPartBoundsInBox(cf,size,params)do local c=p:FindFirstAncestorOfClass('Model');local h=c and c:FindFirstChildOfClass('Humanoid');if h and h.Health>0 then return true end end
 return false
end
function E.toggle(player,model)
 local d=E.Doors[model];local c=player and player.Character;local r=c and c:FindFirstChild('HumanoidRootPart');local h=c and c:FindFirstChildOfClass('Humanoid')
 if not d or d.Busy or not r or not h or h.Health<=0 or(r.Position-d.Closed.Position).Magnitude>12 then return false end
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={c}
 local hit=workspace:Raycast(r.Position,d.Closed.Position-r.Position,rp)
 if hit and not hit.Instance:IsDescendantOf(model)then return false end
 if d.Open and occupied(d.Box,d.Size+Vector3.new(.2,0,3))then return false end
 d.Busy=true;local opening=not d.Open;d.Open=opening;model:SetAttribute('Open',opening);d.Prompt.Enabled=false
 for _,p in d.Parts do p.CanCollide=false end
 local sound=Instance.new('Sound');sound.SoundId='rbxassetid://9117889370';sound.Volume=.12;sound.RollOffMaxDistance=45;sound.Parent=model.PrimaryPart;sound:Play();Debris:AddItem(sound,1)
 local from=model:GetPivot();local target=opening and d.OpenFrame or d.Closed
 local n=Instance.new('NumberValue');n.Value=0
 local conn=n.Changed:Connect(function(t)if model.Parent then model:PivotTo(from:Lerp(target,t))end end)
 local tween=Tween:Create(n,TweenInfo.new(.32,Enum.EasingStyle.Quad,Enum.EasingDirection.InOut),{Value=1});tween:Play()
 tween.Completed:Once(function()
  conn:Disconnect();n:Destroy();if not model.Parent then return end
  if not opening and occupied(d.Box,d.Size+Vector3.new(.2,0,2))then d.Open=true;model:SetAttribute('Open',true);model:PivotTo(d.OpenFrame)end
  for _,p in d.Parts do if p.Parent then p.CanCollide=not d.Open end end
  d.Busy=false;d.Prompt.ActionText=d.Open and 'Close door'or 'Open door';d.Prompt.Enabled=true
 end)
 return true
end
function E.registerDoor(model)
 if E.Doors[model]then return end
 local root=model.PrimaryPart or model:FindFirstChildWhichIsA('BasePart',true);if not root then return end;model.PrimaryPart=root
 local cf,size=model:GetBoundingBox();local closed=model:GetPivot();local hinge=closed*CFrame.new(-size.X/2,0,0)
 local parts={};for _,p in model:GetDescendants()do if p:IsA('BasePart')then p.Anchored=true;p.CanCollide=true;p.CanQuery=true;parts[#parts+1]=p end end
 local prompt=Instance.new('ProximityPrompt');prompt.Name='CombatDoor';prompt.ActionText='Open door';prompt.ObjectText='Door';prompt.KeyboardKeyCode=Enum.KeyCode.E;prompt.MaxActivationDistance=10;prompt.RequiresLineOfSight=true;prompt.HoldDuration=.1;prompt.Parent=root
 E.Doors[model]={Parts=parts,Closed=closed,OpenFrame=hinge*CFrame.Angles(0,math.rad(100),0)*CFrame.new(size.X/2,0,0),Box=cf,Size=size,Open=false,Busy=false,Prompt=prompt}
 model:SetAttribute('Open',false);prompt.Triggered:Connect(function(p)E.toggle(p,model)end)
end
function E.registerPane(p)
 if E.Panes[p]then return end
 E.Panes[p]={Transparency=p.Transparency,CanCollide=true,CanQuery=true,Frame=p.CFrame,Size=p.Size};p:SetAttribute('BreakableGlass',true);p:SetAttribute('Broken',false);p.CanCollide=true;p.CanQuery=true
end
function E.hit(part)
 local d=E.Panes[part];if not d or part:GetAttribute('Broken')then return false end
 local sound=Instance.new('Sound');sound.SoundId='rbxassetid://139826391278483';sound.Volume=.25;sound.RollOffMaxDistance=65;sound.Parent=part;sound:Play();Debris:AddItem(sound,3)
 part:SetAttribute('Broken',true);part.Transparency=1;part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
 for i=1,6 do local shard=Instance.new('WedgePart');shard.Name='GlassShard';shard.Size=Vector3.new(.2,.45,.55);shard.Material=Enum.Material.Glass;shard.Color=part.Color;shard.Transparency=.35;shard.CanCollide=false;shard.CanQuery=false;shard.CanTouch=false;shard.CFrame=part.CFrame*CFrame.new(math.random(-20,20)*.1,math.random(-20,20)*.1,0);shard.Parent=workspace;shard.AssemblyLinearVelocity=Vector3.new(math.random(-12,12),math.random(3,12),math.random(-12,12));Debris:AddItem(shard,1.4)end
 local function reset()
  if not part.Parent then E.Panes[part]=nil;return end
  if occupied(d.Frame,d.Size+Vector3.one*3)then task.delay(5,reset);return end
  part.Transparency=d.Transparency;part.CanCollide=true;part.CanQuery=true;part:SetAttribute('Broken',false)
 end
 task.delay(90,reset);return true
end
function E.blast(position,radius)
 for p in E.Panes do if p.Parent and(p.Position-position).Magnitude<radius then
  local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Exclude;rp.FilterDescendantsInstances={p};local hit=workspace:Raycast(position,p.Position-position,rp)
  if not hit then E.hit(p)end
 end end
end
function E.start(root)
 for _,v in root:GetDescendants()do
  if v:IsA('Model')and v.Name=='InteractiveDoor'then E.registerDoor(v)
  elseif v:IsA('BasePart')and(v.Material==Enum.Material.Glass or v.Name=='BreakableGlass'or v.Parent.Name=='BreakableGlass')then E.registerPane(v)end
 end
end
return E

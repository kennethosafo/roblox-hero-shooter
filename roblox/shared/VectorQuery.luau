local Q={};local C=require(script.Parent.VectorConfig)
function Q.params(character)
 local r=RaycastParams.new();r.FilterType=Enum.RaycastFilterType.Exclude;r.RespectCanCollide=true;r.IgnoreWater=true
 local skip={}
 for _,name in {'WeaponLoot','EchoDecoys','VectorAbilities'}do local f=workspace:FindFirstChild(name);if f then table.insert(skip,f)end end
 for _,p in game.Players:GetPlayers()do if p.Character then table.insert(skip,p.Character)end end
 if character then table.insert(skip,character)end;r.FilterDescendantsInstances=skip;return r
end
function Q.direction(d)return typeof(d)=='Vector3'and d.X==d.X and d.Y==d.Y and d.Z==d.Z and math.abs(d.Magnitude-1)<.01 end
function Q.target(c,d,range)
 if not Q.direction(d)then return end
 local h=c:FindFirstChild('Head');if not h then return end
 local hit=workspace:Raycast(h.Position,d*range,Q.params(c))
 if hit and hit.Instance.Anchored and hit.Distance>5 then return hit end
end
function Q.riderBox(c,rootPosition)
 local h=c:FindFirstChildOfClass('Humanoid');local root=c:FindFirstChild('HumanoidRootPart');local head=c:FindFirstChild('Head')
 local bottom=h and((c:GetAttribute('StandingHipHeight')or h.HipHeight)+root.Size.Y*.5)or 3.6
 local top=head and math.max(2,head.Position.Y-root.Position.Y+head.Size.Y*.5)or 2.5
 return CFrame.new(rootPosition+Vector3.yAxis*(top-bottom)*.5),Vector3.new(2,bottom+top+.1,2)
end
function Q.corridor(c,a,b)
 local span=b-a
 if span.Magnitude<C.Zipline.MinLength or span.Magnitude>C.Zipline.Range then return false end
 local box,size=Q.riderBox(c,a-Vector3.yAxis*C.Zipline.HangOffset)
 return workspace:Blockcast(box,size,span,Q.params(c))==nil
end
function Q.zip(c,d)
 local r=c:FindFirstChild('HumanoidRootPart');if not r then return end
 local hit=Q.target(c,d,C.Zipline.Range);if not hit then return end
 local query=Q.params(c)
 local start=workspace:Raycast(r.Position,Vector3.new(0,-16,0),query)
 if not start or start.Normal.Y<.65 then return end
 local a=start.Position+Vector3.yAxis*C.Zipline.PostHeight
 local function floorEnd(position,normal)
  local b=position+Vector3.yAxis*C.Zipline.PostHeight
  if Q.corridor(c,a,b)then return a,b,{StartSurface=start.Position,EndSurface=position,StartNormal=start.Normal,EndNormal=normal,Wall=false}end
 end
 if hit.Normal.Y>=.65 then return floorEnd(hit.Position,hit.Normal)end
 if math.abs(hit.Normal.Y)>.35 then return end
 -- Prefer a nearby ledge when it is actually reachable; tall walls attach directly.
 local top=workspace:Raycast(hit.Position-hit.Normal*2.5+Vector3.yAxis*16,-Vector3.yAxis*17,query)
 if top and top.Normal.Y>=.65 and top.Position.Y>=hit.Position.Y then
  local x,y,meta=floorEnd(top.Position,top.Normal);if x then return x,y,meta end
 end
 local b=hit.Position+hit.Normal*C.Zipline.WallStandoff
 if Q.corridor(c,a,b)then
  return a,b,{StartSurface=start.Position,EndSurface=hit.Position,StartNormal=start.Normal,EndNormal=hit.Normal,Wall=true}
 end
end
function Q.closest(a,b,p)
 local span=b-a;local length=span:Dot(span);if length<.001 then return a,0 end
 local t=math.clamp((p-a):Dot(span)/length,0,1);return a+span*t,t
end
return Q

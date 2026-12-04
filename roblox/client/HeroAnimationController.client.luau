-- Animation tracks belong to the owning client; a server-created Animator
-- replicates them. Movement and procedural poses are shared across hero rigs.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local registry=require(game.ReplicatedStorage:WaitForChild("HeroMovement"):WaitForChild("HeroRegistry"))
local player=Players.LocalPlayer
local activeConnection
local tracks={}
local current
local generation=0
local function cleanup()
 if activeConnection then activeConnection:Disconnect();activeConnection=nil end
 for _,track in tracks do track:Stop(0);track:Destroy() end
 table.clear(tracks);current=nil
end
local function bind(ch)
 generation+=1;local token=generation;cleanup()
 local h=ch:WaitForChild("Humanoid",10)
 local root=ch:WaitForChild("HumanoidRootPart",10)
 if token~=generation or not h or not root then return end
 local def=registry.Heroes[ch:GetAttribute("HeroId")]
 if not def then return end
 local function disableDefault(child)
  if child.Name=="Animate" and child:IsA("LocalScript") then child.Enabled=false end
 end
 for _,d in ch:GetChildren() do disableDefault(d) end
 local added=ch.ChildAdded:Connect(disableDefault)
 h.Died:Once(function() added:Disconnect();if token==generation then cleanup() end end)
 local animator=h:WaitForChild("Animator",10)
 if not animator or token~=generation then return end
 -- Animate may have started before this controller disabled it.
 for _,track in animator:GetPlayingAnimationTracks() do track:Stop(0) end
 for name,id in def.Animations do
  local animation=Instance.new("Animation");animation.AnimationId=id
  local ok,track=pcall(function() return animator:LoadAnimation(animation) end);animation:Destroy()
  if ok then
   track.Priority=name=="Idle" and Enum.AnimationPriority.Idle or Enum.AnimationPriority.Movement
   track.Looped=name~="Jump";tracks[name]=track
  else warn("[HeroAnimation] Cannot load "..name..": "..tostring(track)) end
 end
 if token~=generation then cleanup();return end
 activeConnection=RunService.PreAnimation:Connect(function()
  if not ch.Parent or h.Health<=0 then return end
  local v=root.AssemblyLinearVelocity
  local speed=Vector3.new(v.X,0,v.Z).Magnitude
  local movement=ch:GetAttribute("LocalMovementState") or ch:GetAttribute("MovementState")
  local name
  if movement=="Zipline" or movement=="Crouch" or movement=="Slide" then name="Idle"
  elseif h.FloorMaterial==Enum.Material.Air then name=v.Y>3 and "Jump" or "Fall"
  elseif speed<.5 or movement=="Slide" then name="Idle"
  else name=movement=="Sprint" and "Sprint" or "Walk" end
  if name~=current then
   if current and tracks[current] then tracks[current]:Stop(.15) end
   current=name
   if tracks[name] then tracks[name]:Play(.15) end
  end
  local track=tracks[current]
  if track then
   if name=="Walk" then track:AdjustSpeed(math.clamp(speed/12,.3,2))
   elseif name=="Sprint" then track:AdjustSpeed(math.clamp(speed/20,.5,1.8)) end
  end
  ch:SetAttribute("AnimationState",name)
 end)
end
player.CharacterAdded:Connect(function(ch) task.spawn(bind,ch) end)
if player.Character then task.spawn(bind,player.Character) end

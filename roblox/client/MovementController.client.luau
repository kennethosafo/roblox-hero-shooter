local CharacterHolding=require(game.ReplicatedStorage:WaitForChild('HeroWeapons'):WaitForChild('CharacterHolding'))
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ContextActionService = game:GetService("ContextActionService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local player=Players.LocalPlayer
local folder=ReplicatedStorage:WaitForChild("HeroMovement")
local defaults=require(folder.MovementConfig)
local Query=require(folder.MovementQuery)
local Posture=require(folder.HeroPosture)
local WorldLocomotion=require(folder.WorldLocomotion)
local Dynamics=require(folder.MovementDynamics)
local settings=folder:WaitForChild("Settings")
local remote=folder:WaitForChild("Intent")
local cfg=table.clone(defaults)
local function refresh()
 for key,default in defaults do
  local value=settings:GetAttribute(key)
  cfg[key]=type(value)=="number" and value==value and value>0 and value<500 and value or default
 end
end
refresh();settings.AttributeChanged:Connect(refresh)
player.CameraMode=Enum.CameraMode.LockFirstPerson
local character,humanoid,root
local standingHip=2
local cameraEyeHeight=1.5
local inspectRig=false
local crouchHeld=false
local jumpHeld=false
local state="Walk"
local sentState=""
local slideStarted=-100
local slideDirection=Vector3.zero
local slideSpeed=0
local slideForce,slideAttachment
local function clearSlideForce()
 if slideForce then slideForce:Destroy();slideForce=nil end
 if slideAttachment then slideAttachment:Destroy();slideAttachment=nil end
end
local airForce,airAttachment
local airVelocity=Vector3.zero
local function clearAirMomentum()
 if airForce then airForce:Destroy();airForce=nil end
 if airAttachment then airAttachment:Destroy();airAttachment=nil end
 airVelocity=Vector3.zero
end
local function startAirMomentum(initial)
 if airForce then return end
 airVelocity=Query.flat(initial)
 airAttachment=Instance.new("Attachment");airAttachment.Name="HeroAirAttachment";airAttachment.Parent=root
 airForce=Instance.new("LinearVelocity");airForce.Name="HeroAirMomentum";airForce.Attachment0=airAttachment
 airForce.RelativeTo=Enum.ActuatorRelativeTo.World;airForce.VelocityConstraintMode=Enum.VelocityConstraintMode.Plane
 airForce.PrimaryTangentAxis=Vector3.xAxis;airForce.SecondaryTangentAxis=Vector3.zAxis
 airForce.ForceLimitsEnabled=true;airForce.ForceLimitMode=Enum.ForceLimitMode.Magnitude
 airForce.MaxForce=root.AssemblyMass*2500
 airForce.PlaneVelocity=Vector2.new(airVelocity.X,airVelocity.Z);airForce.Parent=root
end
local lastSlide=-100
local groundedAt=-100
local lastJump=-100
local jumpQueued=-100
local speed=0
local hip=2
local bob=0
local cameraBob=0
local roll=0
local landing=0
local wasGrounded=true
local previousY=0
local alive=false
local hiddenParts={}
local appearanceConnection
local facingConstraint,facingAttachment
local ignoreMouseFrames=0
local moveKeys={}
local desiredMove=Vector3.zero
local yaw,pitch=0,0
local leftStick=Vector2.zero
local rightStick=Vector2.zero
local menuOpen=false
local windowFocused=true
local inputCaptured=false
local captureButton
local eyeY=nil
GuiService.MenuOpened:Connect(function() menuOpen=true;inputCaptured=false;crouchHeld=false;jumpHeld=false;table.clear(moveKeys) end)
GuiService.MenuClosed:Connect(function() menuOpen=false end)
UserInputService.WindowFocused:Connect(function() windowFocused=true end)
UserInputService.InputChanged:Connect(function(input)
 if input.KeyCode==Enum.KeyCode.Thumbstick1 then leftStick=Vector2.new(input.Position.X,input.Position.Y)
 elseif input.KeyCode==Enum.KeyCode.Thumbstick2 then rightStick=Vector2.new(input.Position.X,input.Position.Y) end
end)
local function onMove(action,input)
 if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen or player:GetAttribute("InventoryOpen") or not inputCaptured then return Enum.ContextActionResult.Pass end
 if input==Enum.UserInputState.Begin then moveKeys[action]=true
 elseif input==Enum.UserInputState.End or input==Enum.UserInputState.Cancel then moveKeys[action]=nil end
 return Enum.ContextActionResult.Sink
end
for _,binding in {{"HeroForward",Enum.KeyCode.W,Enum.KeyCode.Up},{"HeroBack",Enum.KeyCode.S,Enum.KeyCode.Down},{"HeroLeft",Enum.KeyCode.A,Enum.KeyCode.Left},{"HeroRight",Enum.KeyCode.D,Enum.KeyCode.Right}} do
 ContextActionService:BindActionAtPriority(binding[1],onMove,false,Enum.ContextActionPriority.High.Value+20,binding[2],binding[3])
end
local function smooth(a,b,k,dt) return a+(b-a)*(1-math.exp(-k*dt)) end
local function send(name)
 if sentState~=name then sentState=name;remote:FireServer(name) end
end
local function poseState(name) state=name;if character then character:SetAttribute("LocalMovementState",name) end end
local function cameraForward()
 local v=CFrame.Angles(0,yaw,0).LookVector
 return v.Magnitude>.1 and v.Unit or Vector3.new(0,0,-1)
end
local function stopSlide()
 lastSlide=os.clock()
 clearSlideForce()
 poseState(crouchHeld and "Crouch" or "Walk")
 send(state)
end
local function tryJump()
 if not alive or humanoid.Health<=0 then return end
 if character:GetAttribute("MovementState")=="Zipline" or character:GetAttribute("GrappleAnchor")then return end
 local now=os.clock()
 if now-lastJump<.2 then return end
 if humanoid.FloorMaterial~=Enum.Material.Air or now-groundedAt<=cfg.CoyoteTime then
  if (state=="Crouch" or state=="Slide") and not Query.canStand(character,standingHip) then return end
  if state=="Slide" then stopSlide() end
  lastJump=now;jumpQueued=-100;groundedAt=now
  local v=root.AssemblyLinearVelocity
  startAirMomentum(v)
  humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
  root.AssemblyLinearVelocity=Vector3.new(v.X,cfg.JumpVelocity,v.Z)
 end
end
local function beginSlide()
 if state=="Slide" or state=="Zipline" or character:GetAttribute("UsingSupply") then return false end
 local now=os.clock()
 local flat=Query.flat(root.AssemblyLinearVelocity)
 local ground=Query.ground(character,Query.standHeight(humanoid,root,humanoid.HipHeight)+.65)
 if not ground or ground.Normal.Y<.65 or root.AssemblyLinearVelocity.Y>4 or now-lastSlide<cfg.SlideCooldown or flat.Magnitude<cfg.SlideMinSpeed then return false end
 slideStarted=now;lastSlide=now
 slideDirection=flat.Magnitude>.1 and flat.Unit or cameraForward()
 slideSpeed=math.clamp(flat.Magnitude+cfg.SlideEntryBoost,0,cfg.SlideMaxSpeed)
 clearAirMomentum();clearSlideForce()
 slideAttachment=Instance.new("Attachment");slideAttachment.Name="HeroSlideAttachment";slideAttachment.Parent=root
 slideForce=Instance.new("LinearVelocity");slideForce.Name="HeroSlideVelocity";slideForce.Attachment0=slideAttachment
 slideForce.RelativeTo=Enum.ActuatorRelativeTo.World;slideForce.VelocityConstraintMode=Enum.VelocityConstraintMode.Plane
 slideForce.PrimaryTangentAxis=Vector3.xAxis;slideForce.SecondaryTangentAxis=Vector3.zAxis
 slideForce.ForceLimitsEnabled=true;slideForce.ForceLimitMode=Enum.ForceLimitMode.Magnitude
 slideForce.MaxForce=root.AssemblyMass*2500
 slideForce.PlaneVelocity=Vector2.new(slideDirection.X*slideSpeed,slideDirection.Z*slideSpeed);slideForce.Parent=root
 poseState("Slide");send("Slide");return true
end
local crouchKeys={}
local function onCrouch(_, input, object)
 if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen or player:GetAttribute("InventoryOpen") or not inputCaptured then return Enum.ContextActionResult.Pass end
 local key=object and object.KeyCode or Enum.KeyCode.C
 if input==Enum.UserInputState.Begin then
  crouchKeys[key]=true;crouchHeld=true
  if alive and state~="Zipline" then beginSlide() end
 elseif input==Enum.UserInputState.End or input==Enum.UserInputState.Cancel then
  crouchKeys[key]=nil;crouchHeld=next(crouchKeys)~=nil
 end
 return Enum.ContextActionResult.Sink
end
local function onJump(_,input)
 if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen or player:GetAttribute("InventoryOpen") or not inputCaptured then return Enum.ContextActionResult.Pass end
 if input==Enum.UserInputState.Begin then jumpHeld=true;jumpQueued=os.clock();tryJump()
 elseif input==Enum.UserInputState.End or input==Enum.UserInputState.Cancel then jumpHeld=false end
 return Enum.ContextActionResult.Sink
end
ContextActionService:BindActionAtPriority("HeroCrouch",onCrouch,true,Enum.ContextActionPriority.High.Value+10,Enum.KeyCode.C,Enum.KeyCode.LeftControl,Enum.KeyCode.ButtonB)
ContextActionService:BindActionAtPriority("HeroJump",onJump,false,Enum.ContextActionPriority.High.Value+10,Enum.KeyCode.Space,Enum.KeyCode.ButtonA)
ContextActionService:SetTitle("HeroCrouch","CROUCH")
ContextActionService:SetPosition("HeroCrouch",UDim2.fromScale(.82,.7))
UserInputService.JumpRequest:Connect(function()
 if not UserInputService.KeyboardEnabled then jumpQueued=os.clock();tryJump() end
end)
UserInputService.WindowFocusReleased:Connect(function()
 crouchHeld=false;jumpHeld=false;table.clear(crouchKeys);table.clear(moveKeys);leftStick=Vector2.zero;rightStick=Vector2.zero;windowFocused=false;inputCaptured=false
end)
local VectorMotion=require(game.ReplicatedStorage.HeroAbilities.VectorMotion)
local bindingVersion=0
local function bind(ch)
 bindingVersion+=1;local version=bindingVersion
 clearSlideForce();clearAirMomentum();alive=false
 if facingConstraint then facingConstraint:Destroy();facingConstraint=nil end
 if facingAttachment then facingAttachment:Destroy();facingAttachment=nil end
 character=ch;inputCaptured=false;windowFocused=true;menuOpen=GuiService.MenuIsOpen;table.clear(moveKeys)
 if appearanceConnection then appearanceConnection:Disconnect() end
 table.clear(hiddenParts)
 local function hide(part)
  if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then hiddenParts[part]=true;part.LocalTransparencyModifier=1 end
 end
 for _,part in ch:GetDescendants() do hide(part) end
 appearanceConnection=ch.DescendantAdded:Connect(hide)
 local nextHumanoid=ch:WaitForChild("Humanoid",10);local nextRoot=ch:WaitForChild("HumanoidRootPart",10)
 if version~=bindingVersion or player.Character~=ch or not nextHumanoid or not nextRoot then return end
 humanoid=nextHumanoid;root=nextRoot
 standingHip=ch:GetAttribute("StandingHipHeight") or humanoid.HipHeight
 cameraEyeHeight=ch:GetAttribute("CameraEyeHeight") or 1.5
 inspectRig=false
 hip=standingHip;speed=cfg.WalkSpeed
 state="Walk";sentState="";crouchHeld=false;jumpHeld=false;table.clear(crouchKeys)
 lastSlide=-100;groundedAt=-100;lastJump=-100;slideStarted=-100;jumpQueued=-100
 humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing,false)
 humanoid.UseJumpPower=true;humanoid.JumpPower=cfg.JumpVelocity
 humanoid.AutoRotate=false
 facingAttachment=Instance.new("Attachment");facingAttachment.Name="HeroFacingAttachment";facingAttachment.Parent=root
 facingConstraint=Instance.new("AlignOrientation");facingConstraint.Name="HeroFacing";facingConstraint.Mode=Enum.OrientationAlignmentMode.OneAttachment
 facingConstraint.Attachment0=facingAttachment;facingConstraint.MaxTorque=1e6;facingConstraint.Responsiveness=cfg.TransitionSharpness*2
 facingConstraint.CFrame=root.CFrame.Rotation;facingConstraint.Parent=root
 local look=root.CFrame.LookVector;yaw=math.atan2(-look.X,-look.Z);pitch=0;eyeY=nil
 local function spawnFacing()
  if character~=ch then return end
  local d=ch:GetAttribute('PlaytestSpawnFacing');if typeof(d)=='Vector3'then yaw=math.atan2(-d.X,-d.Z);pitch=0;ignoreMouseFrames=2 end
 end
 ch:GetAttributeChangedSignal('PlaytestSpawnFacing'):Connect(spawnFacing);spawnFacing()
 ch:GetAttributeChangedSignal('BreaklineSpawnReady'):Connect(function()if ch:GetAttribute('BreaklineSpawnReady')and player:GetAttribute('SessionPhase')=='Match'then inputCaptured=true;ignoreMouseFrames=2 end end)
 workspace.CurrentCamera.CameraType=Enum.CameraType.Scriptable
 -- If a standard PlayerModule is present, turn off its movement to avoid double input.
 local module=player.PlayerScripts:FindFirstChild("PlayerModule")
 if module then task.spawn(function() local ok,m=pcall(require,module);if ok then m:GetControls():Disable() end end) end
 wasGrounded=true;previousY=0;landing=0;alive=true;inputCaptured=player:GetAttribute("SessionPhase")=="Match"
 humanoid.Died:Once(function() if character~=ch then return end;clearSlideForce();clearAirMomentum();alive=false;inputCaptured=false;humanoid.CameraOffset=Vector3.zero;UserInputService.MouseBehavior=Enum.MouseBehavior.Default;UserInputService.MouseIconEnabled=true end)
end
player.CharacterAdded:Connect(bind)
if player.Character then task.spawn(bind,player.Character) end
-- Compact testing HUD; no viewmodel/weapons are assumed.
local gui=Instance.new("ScreenGui")
gui.Name="HeroMovementHUD";gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.Parent=player:WaitForChild("PlayerGui")
local label=Instance.new("TextLabel")
label.Name="Status";label.Position=UDim2.new(0,22,1,-83);label.Size=UDim2.fromOffset(800,52)
label.BackgroundTransparency=1;label.TextXAlignment=Enum.TextXAlignment.Left;label.TextYAlignment=Enum.TextYAlignment.Center
label.TextColor3=Color3.fromRGB(212,244,235);label.TextStrokeTransparency=.65;label.Font=Enum.Font.GothamMedium;label.TextSize=14;label.Parent=gui;label.Visible=false
local cross=Instance.new("Frame");cross.Name="Crosshair";cross.AnchorPoint=Vector2.new(.5,.5);cross.Position=UDim2.fromScale(.5,.5);cross.Size=UDim2.fromOffset(3,3);cross.BorderSizePixel=0;cross.BackgroundColor3=Color3.fromRGB(229,247,240);cross.Parent=gui
local corner=Instance.new("UICorner");corner.CornerRadius=UDim.new(1,0);corner.Parent=cross
captureButton=Instance.new("TextButton")
captureButton.Name="CaptureButton";captureButton.AnchorPoint=Vector2.new(.5,.5);captureButton.Position=UDim2.fromScale(.5,.5)
captureButton.Size=UDim2.fromOffset(430,100);captureButton.BackgroundColor3=Color3.fromRGB(27,39,49)
captureButton.TextColor3=Color3.fromRGB(215,248,233);captureButton.Font=Enum.Font.GothamBold;captureButton.TextSize=18
captureButton.Text="CLICK TO RESUME\nWASD move · C slide · SPACE jump"
captureButton.Modal=true;captureButton.Parent=gui
local buttonCorner=Instance.new("UICorner");buttonCorner.CornerRadius=UDim.new(0,12);buttonCorner.Parent=captureButton
captureButton.Activated:Connect(function()
 if GuiService.MenuIsOpen or player:GetAttribute("SessionPhase")~="Match" then return end
 windowFocused=true;menuOpen=false;inputCaptured=true;ignoreMouseFrames=2;captureButton.Visible=false
 UserInputService.MouseBehavior=Enum.MouseBehavior.LockCenter;UserInputService.MouseIconEnabled=false
end)
player:GetAttributeChangedSignal('SessionPhase'):Connect(function()
 if player:GetAttribute('SessionPhase')=='Match'then inputCaptured=true;ignoreMouseFrames=2
 else inputCaptured=false;clearAirMomentum();clearSlideForce()end
end)
local function readMoveInput()
 local function key(code) return UserInputService:IsKeyDown(code) end
 local x=((moveKeys.HeroRight or key(Enum.KeyCode.D) or key(Enum.KeyCode.Right)) and 1 or 0)-((moveKeys.HeroLeft or key(Enum.KeyCode.A) or key(Enum.KeyCode.Left)) and 1 or 0)
 local z=((moveKeys.HeroBack or key(Enum.KeyCode.S) or key(Enum.KeyCode.Down)) and 1 or 0)-((moveKeys.HeroForward or key(Enum.KeyCode.W) or key(Enum.KeyCode.Up)) and 1 or 0)
 if leftStick.Magnitude>.15 then x=leftStick.X;z=-leftStick.Y end
 local v=Vector3.new(x,0,z)
 if v.Magnitude>1 then v=v.Unit end
 if GuiService.MenuIsOpen or UserInputService:GetFocusedTextBox() or not inputCaptured or player:GetAttribute("InventoryOpen") or player:GetAttribute("SessionPhase")~="Match" then return Vector3.zero end
 return CFrame.Angles(0,yaw,0):VectorToWorldSpace(v)
end
-- Roblox default controls can overwrite Humanoid:Move after PreSimulation.
-- Drive the final command after default render-step controls, including zero
-- input while the capture UI is visible. This gives movement one final owner.
RunService:BindToRenderStep("HeroMovementDrive",Enum.RenderPriority.Last.Value+1,function()
 if not alive or not humanoid or not humanoid.Parent or not root then return end
 desiredMove=readMoveInput()
 if character:GetAttribute("MovementState")=="Zipline" then desiredMove=Vector3.zero end
 humanoid:Move(desiredMove,false)
end)
if RunService:IsStudio() then
 ContextActionService:BindActionAtPriority("HeroInspectRig",function(_,input)
  if input==Enum.UserInputState.Begin and inputCaptured and not UserInputService:GetFocusedTextBox() then inspectRig=not inspectRig end
  return Enum.ContextActionResult.Sink
 end,false,Enum.ContextActionPriority.High.Value+10,Enum.KeyCode.V)
end
RunService.PreSimulation:Connect(function(dt)
 if not alive or not root or not root.Parent or not humanoid or humanoid.Health<=0 then return end
 dt=math.min(dt,.1)
 local now=os.clock()
 menuOpen=GuiService.MenuIsOpen
 if menuOpen or player:GetAttribute("SessionPhase")~="Match" then inputCaptured=false end
 desiredMove=readMoveInput()
 character:SetAttribute("InputCaptured",inputCaptured and not player:GetAttribute("InventoryOpen") and player:GetAttribute("SessionPhase")=="Match" and character:GetAttribute('BreaklineSpawnReady')==true)
 if player:GetAttribute("InventoryOpen") then crouchHeld=false;jumpHeld=false;jumpQueued=0;table.clear(moveKeys) end
 humanoid:Move(desiredMove,false)
 local serverState=character:GetAttribute("MovementState")
 local probeHip=(state=="Slide" and now-slideStarted<.35) and standingHip or humanoid.HipHeight
 local floorProbe=Query.ground(character,Query.standHeight(humanoid,root,probeHip)+.65)
 local grounded=floorProbe~=nil and floorProbe.Normal.Y>.65 and root.AssemblyLinearVelocity.Y<4 and now-lastJump>.12
 if grounded then
  if not wasGrounded and previousY < -12 then landing=math.clamp(-previousY/110,0,.4) end
  if now-lastJump>.15 then
   local floor=Query.ground(character,Query.standHeight(humanoid,root,humanoid.HipHeight)+.4)
   if floor and floor.Normal.Y>.65 then groundedAt=now end
  end
 end
 wasGrounded=grounded;previousY=root.AssemblyLinearVelocity.Y
 if serverState=="Zipline" then
  clearSlideForce();clearAirMomentum();poseState(serverState);humanoid.WalkSpeed=0;sentState=""
 elseif state=="Zipline" then poseState("Walk");speed=cfg.WalkSpeed end
 if state=="Zipline" then VectorMotion.clear();return end
 if VectorMotion.step(character,desiredMove,dt)then clearSlideForce();clearAirMomentum();poseState("Grapple");humanoid.HipHeight=standingHip;return end
 if state=="Grapple"then poseState("Walk");sentState=""end
 humanoid.AutoRotate=false
 if facingConstraint then facingConstraint.CFrame=state=="Slide" and CFrame.lookAt(Vector3.zero,slideDirection) or CFrame.Angles(0,yaw,0);facingConstraint.Enabled=not root.Anchored end
 if now-jumpQueued<=cfg.JumpBuffer then tryJump() end
 if state=="Slide" then
  if now-slideStarted>.3 and serverState~="Slide" then stopSlide()
  elseif now-slideStarted>=cfg.SlideDuration or slideSpeed<cfg.CrouchSpeed+2 or not grounded then stopSlide()
  else
   humanoid.WalkSpeed=0
   local desired=desiredMove
   if desired.Magnitude>.1 then
    local steered=slideDirection:Lerp(desired,math.min(cfg.SlideSteering*dt,.15))
    if steered.Magnitude>.1 then slideDirection=steered.Unit end
   end
   local slope=Query.ground(character,Query.standHeight(humanoid,root,humanoid.HipHeight)+1)
   local acceleration=-cfg.SlideFriction
   if slope then
    local gravity=Vector3.new(0,-workspace.Gravity,0)
    local parallel=gravity-slope.Normal*gravity:Dot(slope.Normal)
    acceleration+=Query.flat(parallel):Dot(slideDirection)*cfg.SlopeGravityScale
   end
   slideSpeed=math.clamp(slideSpeed+acceleration*dt,0,cfg.SlideMaxSpeed)
   local obstacle=workspace:Blockcast(root.CFrame,Vector3.new(1.6,1.3,1.4),slideDirection*1.2,Query.params(character))
   if obstacle and math.abs(obstacle.Normal.Y)<.4 then stopSlide()
   elseif slideForce then slideForce.PlaneVelocity=Vector2.new(slideDirection.X*slideSpeed,slideDirection.Z*slideSpeed) end
  end
 end
 if state~="Slide" then
  local wantsCrouch=crouchHeld
  if not wantsCrouch and humanoid.HipHeight<standingHip-.1 and not Query.canStand(character,standingHip) then wantsCrouch=true end
  local healing=character:GetAttribute("UsingSupply")~=nil
  local sprintBlocked=healing or (character:GetAttribute("WeaponEquippedLocal") and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)) or type(character:GetAttribute("WeaponAimFOV"))=="number" or os.clock()<(character:GetAttribute("WeaponSprintBlockUntilLocal") or 0) or workspace:GetServerTimeNow()<(character:GetAttribute("WeaponFiringUntil") or 0)
  if healing or (sprintBlocked and state=="Sprint" and grounded) then
   speed=math.min(speed,cfg.WalkSpeed)
   if healing and airVelocity.Magnitude>cfg.WalkSpeed then airVelocity=airVelocity.Unit*cfg.WalkSpeed end
   local velocity=root.AssemblyLinearVelocity;local flat=Query.flat(velocity)
   if flat.Magnitude>cfg.WalkSpeed then flat=flat.Unit*cfg.WalkSpeed;root.AssemblyLinearVelocity=Vector3.new(flat.X,velocity.Y,flat.Z) end
  end
  local desiredState=wantsCrouch and "Crouch" or (not sprintBlocked and desiredMove.Magnitude>.1 and "Sprint" or "Walk")
  poseState(desiredState);send(desiredState)
  local target=state=="Sprint" and cfg.SprintSpeed or (state=="Crouch" and cfg.CrouchSpeed or cfg.WalkSpeed)
  if state=="Walk" and type(character:GetAttribute("WeaponAimFOV"))=="number" then target*=cfg.ADSMoveScale end
  if workspace:GetServerTimeNow()<(character:GetAttribute('ArtillerySlowUntil')or 0)then target*=character:GetAttribute('ArtillerySlowScale')or .55 end
  local rate=target>speed and cfg.GroundAcceleration or cfg.GroundDeceleration
  speed+=math.clamp(target-speed,-rate*dt,rate*dt)
  humanoid.WalkSpeed=grounded and speed or 0
  if not grounded then
   -- Preserve takeoff velocity independently of Humanoid air braking.
   -- The plane constraint never controls Y: jump/gravity remain physical.
   startAirMomentum(root.AssemblyLinearVelocity)
   local desired=desiredMove
   if desired.Magnitude>.1 then
    local add=math.max(0,target-airVelocity:Dot(desired))
    airVelocity+=desired*math.min(add,cfg.AirAcceleration*dt)
   end
   local airCap=VectorMotion.cap(character,cfg.SlideMaxSpeed)
   if airVelocity.Magnitude>airCap then airVelocity=airVelocity.Unit*airCap end
   if airVelocity.Magnitude>.1 then
    local direction=airVelocity.Unit
    local contacts={}
    local hit=workspace:Blockcast(root.CFrame,root.Size+Vector3.new(.08,0,.08),direction*(airVelocity.Magnitude*dt+.35),Query.params(character))
    if hit then table.insert(contacts,hit)end
    -- Ray probes still find a wall if a box starts already touching it.
    for _,height in {-.55,0,.55}do
     local contact=workspace:Raycast(root.Position+Vector3.new(0,height,0),direction*(math.max(root.Size.X,root.Size.Z)*.5+.45),Query.params(character))
     if contact then table.insert(contacts,contact)end
    end
    for _,contact in contacts do
     if math.abs(contact.Normal.Y)<.4 then
      local normal=Query.flat(contact.Normal).Unit
      local into=airVelocity:Dot(normal)
      if into<0 then airVelocity-=normal*into end
      local actual=root.AssemblyLinearVelocity;local push=Query.flat(actual):Dot(normal)
      if push<0 then root.AssemblyLinearVelocity=actual-normal*push end
     end
    end
   end
   airForce.PlaneVelocity=Vector2.new(airVelocity.X,airVelocity.Z)
  else
   clearAirMomentum()
   if not root.Anchored then
    local current=Query.flat(root.AssemblyLinearVelocity);local wanted=desiredMove*speed
    local flat=Dynamics.approach(current,wanted,Dynamics.rate(current,desiredMove,cfg),dt)
    root.AssemblyLinearVelocity=Vector3.new(flat.X,root.AssemblyLinearVelocity.Y,flat.Z)
   end
  end
 end
 local low=state=="Slide" or state=="Crouch"
 hip=smooth(hip,low and math.max(0,standingHip-Posture.hipDrop(character,state)) or standingHip,cfg.TransitionSharpness,dt)
 humanoid.HipHeight=hip
 humanoid:SetAttribute("MovementState",state)
 character:SetAttribute("MovementSpeed",Query.flat(root.AssemblyLinearVelocity).Magnitude)
end)
-- Absolute joint-space poses: Animator idle/run must not dilute the legs.
local EchoPresentation=require(game.ReplicatedStorage.HeroAbilities.EchoPresentation)
local poseCache={}
RunService.PreAnimation:Connect(function()
 CharacterHolding.restore()
 for joint,original in poseCache do if joint.Parent then joint.Transform=original end end
 table.clear(poseCache)
end)
local posture={}
local gaitPhase={}
local gaitMotion={}
RunService.PreSimulation:Connect(function(dt)
 for _,p in Players:GetPlayers() do
  local ch=p.Character;local h=ch and ch:FindFirstChildOfClass("Humanoid")
  local body=ch and ch:FindFirstChild("HumanoidRootPart")
  if not h or not body or h.Health<=0 then continue end
  local name=ch==character and state or ch:GetAttribute("MovementState")
  local low=name=="Crouch" or name=="Slide" or name=="Zipline"
  local worldTargets
  if (ch:GetAttribute("BodyVersion")or 0)>=3 then worldTargets=WorldLocomotion.step(ch,body.CFrame:VectorToObjectSpace(body.AssemblyLinearVelocity),name,h.FloorMaterial~=Enum.Material.Air,dt,h.HipHeight)end
  local amount=smooth(posture[ch] or 0,low and 1 or 0,14,math.min(dt,.05));posture[ch]=amount
  if amount<.001 then
   local localVelocity=body.CFrame:VectorToObjectSpace(body.AssemblyLinearVelocity)
   local speed=Vector3.new(localVelocity.X,0,localVelocity.Z).Magnitude
   local g=gaitMotion[ch]or{Velocity=Vector3.zero,Weight=0,Run=0};gaitMotion[ch]=g
   local step=math.min(dt,.05)
   g.Velocity=g.Velocity:Lerp(localVelocity,1-math.exp(-step*12))
   g.Weight=smooth(g.Weight,h.FloorMaterial~=Enum.Material.Air and math.clamp(speed/10,0,1)or 0,12,step)
   g.Run=smooth(g.Run,name=='Sprint'and 1 or 0,8,step)
   -- About 1.45 walk and 1.85 run cycles/s at normal speeds, distance-aware.
   local cadence=math.clamp(speed/math.max(cfg.WalkSpeed,1),.45,1.3)*(9.1+g.Run*1.2)
   gaitPhase[ch]=(gaitPhase[ch]or 0)+step*cadence*math.min(g.Weight*3,1)
   ch:SetAttribute('LocalGaitPhase',gaitPhase[ch]);ch:SetAttribute('LocalGaitWeight',g.Weight);ch:SetAttribute('LocalGaitRun',g.Run)
   local joints=Posture.joints(ch)
   if worldTargets then
    for n,target in worldTargets do local j=joints[n];if j then poseCache[j]=j.Transform;j.Transform=target end end
   else
    for n,delta in Posture.strafeTargets(localVelocity,gaitPhase[ch],cfg.WalkSpeed) do local j=joints[n];if j then poseCache[j]=j.Transform;j.Transform=j.Transform*delta end end
   end
   continue
  end
  local joints=Posture.joints(ch)
  local velocity=ch.HumanoidRootPart.AssemblyLinearVelocity
  local planar=Query.flat(velocity).Magnitude
  gaitPhase[ch]=(gaitPhase[ch] or 0)+math.min(dt,.05)*planar*1.5
  if worldTargets then
   for n,target in worldTargets do local j=joints[n];if j then poseCache[j]=j.Transform;j.Transform=target end end
   continue
  end
  local targets=Posture.targets(name,gaitPhase[ch],planar,ch:GetAttribute("ZiplinePhase"))
  local blended={}
  for n,target in targets do blended[n]=CFrame.identity:Lerp(target,amount) end
  if name~="Zipline" then
   local actualDrop=(ch:GetAttribute("StandingHipHeight") or h.HipHeight)-h.HipHeight
   local lift=actualDrop-Posture.drop(joints,blended)+.04*amount
   blended.Root=CFrame.new(0,lift,0)*(blended.Root or CFrame.identity)
  end
  for n,target in blended do
   local j=joints[n]
   if j then poseCache[j]=j.Transform;j.Transform=j.Transform:Lerp(target,amount) end
  end
 end
 for ch in posture do if not ch.Parent then posture[ch]=nil;gaitPhase[ch]=nil;gaitMotion[ch]=nil end end
 for _,observerPlayer in Players:GetPlayers() do local c=observerPlayer.Character;if c then CharacterHolding.apply(c) end end
 EchoPresentation.step(dt)
end)
RunService:BindToRenderStep("HeroMovementCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
 if not alive or not root or not root.Parent or not humanoid or humanoid.Health<=0 or not workspace.CurrentCamera then return end
 for part in hiddenParts do if part.Parent then part.LocalTransparencyModifier=inspectRig and 0 or 1 else hiddenParts[part]=nil end end
 local camera=workspace.CurrentCamera
 camera.CameraType=Enum.CameraType.Scriptable
 menuOpen=GuiService.MenuIsOpen
 if menuOpen or player:GetAttribute("SessionPhase")~="Match" then inputCaptured=false end
 captureButton.Visible=player:GetAttribute("SessionPhase")=="Match" and not inputCaptured and not player:GetAttribute("InventoryOpen")
 cross.Visible=inputCaptured and not character:GetAttribute("WeaponEquippedLocal")
 if inputCaptured and not menuOpen and not player:GetAttribute("InventoryOpen") then
  UserInputService.MouseBehavior=Enum.MouseBehavior.LockCenter;UserInputService.MouseIconEnabled=false
  local delta=UserInputService:GetMouseDelta()
  if ignoreMouseFrames>0 then delta=Vector2.zero;ignoreMouseFrames-=1 end
  local aimSensitivity=camera.FieldOfView/cfg.WalkFOV
  yaw-=math.rad(delta.X*cfg.MouseSensitivity*aimSensitivity)
  pitch=math.clamp(pitch-math.rad(delta.Y*cfg.MouseSensitivity*aimSensitivity),math.rad(-82),math.rad(82))
 else UserInputService.MouseBehavior=Enum.MouseBehavior.Default;UserInputService.MouseIconEnabled=true end
 if rightStick.Magnitude>.15 and not menuOpen and inputCaptured and not player:GetAttribute("InventoryOpen") then
  yaw-=rightStick.X*math.rad(140)*dt
  pitch=math.clamp(pitch+rightStick.Y*math.rad(110)*dt,math.rad(-82),math.rad(82))
 end
 local flatSpeed=Query.flat(root.AssemblyLinearVelocity).Magnitude
 local low=state=="Crouch" or state=="Slide"
 local targetFOV=state=="Slide" and cfg.SlideFOV or (state=="Sprint" and cfg.SprintFOV or cfg.WalkFOV)
 local weaponFOV=character:GetAttribute("WeaponAimFOV")
 if type(weaponFOV)=="number" and state~="Sprint" and state~="Zipline" then targetFOV=weaponFOV end
 camera.FieldOfView=smooth(camera.FieldOfView,targetFOV,9,dt)
 bob+=dt*math.clamp(flatSpeed,0,30)*.7
 local active=humanoid.FloorMaterial~=Enum.Material.Air and flatSpeed>1 and state~="Slide" and state~="Zipline"
 cameraBob=smooth(cameraBob,active and math.sin(bob)*cfg.CameraBob or 0,10,dt)
 local strafe=math.clamp(Query.flat(root.AssemblyLinearVelocity):Dot(CFrame.Angles(0,yaw,0).RightVector)/cfg.WalkSpeed,-1,1)
 roll=smooth(roll,math.rad(-strafe*cfg.CameraRoll)*(state=="Slide" and 1.5 or 1),9,dt)
 landing=smooth(landing,0,10,dt)
 humanoid.CameraOffset=humanoid.CameraOffset:Lerp(Vector3.new(0,(low and -.35 or 0)-landing+cameraBob,0),1-math.exp(-cfg.TransitionSharpness*dt))
 local postureDrop=state=="Slide" and .65 or (state=="Crouch" and .3 or 0)
 local desiredY=root.Position.Y+cameraEyeHeight+humanoid.CameraOffset.Y-postureDrop
 eyeY=eyeY and smooth(eyeY,desiredY,22,dt) or desiredY
 camera.CFrame=CFrame.new(root.Position.X,eyeY,root.Position.Z)*CFrame.Angles(0,yaw,0)*CFrame.Angles(pitch+math.rad(character:GetAttribute("WeaponRecoilPitch") or 0),math.rad(character:GetAttribute("WeaponRecoilYaw") or 0),roll)
 if inspectRig then
  local target=root.Position+Vector3.new(0,.8,0)
  local backward=-(CFrame.Angles(0,yaw,0)*CFrame.Angles(pitch,0,0)).LookVector*9
  local hit=workspace:Raycast(target,backward,Query.params(character))
  local position=hit and hit.Position-backward.Unit*.35 or target+backward
  if (position-target).Magnitude>.1 then camera.CFrame=CFrame.lookAt(position,target) end
 end
 character:SetAttribute("InspectRig",inspectRig)
 camera.Focus=CFrame.new(root.Position+cameraForward()*8)
 captureButton.Text="CLICK TO RESUME\n"..string.upper(character:GetAttribute("HeroDisplayName") or "BREAKLINE").."\nWASD move · C slide · SPACE jump"
 label.Visible=false
 label.Text=string.format("%s   /   %02d studs/s\nWASD auto-run   C / CTRL crouch + slide   SPACE jump   E take zipline",string.upper(state),math.floor(flatSpeed+.5))
end)

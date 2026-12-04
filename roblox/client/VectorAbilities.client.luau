local Players=game:GetService('Players');local UIS=game:GetService('UserInputService');local Run=game:GetService('RunService');local Gui=game:GetService('GuiService')
local p=Players.LocalPlayer;local F=game.ReplicatedStorage:WaitForChild('HeroAbilities');local V=require(F.VectorVisual);local C=require(F.VectorConfig);local Q=require(F.VectorQuery);local Cable=require(F.VectorCable)
local world=workspace:WaitForChild('VectorAbilities');local aiming=false;local aimedLine;local reloading=false
local gui=Instance.new('ScreenGui');gui.Name='VectorAimHUD';gui.ResetOnSpawn=false;gui.Parent=p:WaitForChild('PlayerGui')
local ring=Instance.new('Frame');ring.AnchorPoint=Vector2.new(.5,.5);ring.Position=UDim2.fromScale(.5,.5);ring.Size=UDim2.fromOffset(20,20);ring.BackgroundTransparency=1;ring.Visible=false;ring.Parent=gui
local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(1,0);corner.Parent=ring;local stroke=Instance.new('UIStroke');stroke.Thickness=1.5;stroke.Color=Color3.fromRGB(238,183,96);stroke.Parent=ring
local note=Instance.new('TextLabel');note.AnchorPoint=Vector2.new(.5,.5);note.Position=UDim2.fromScale(.5,.57);note.Size=UDim2.fromOffset(420,25);note.BackgroundTransparency=1;note.Font=Enum.Font.GothamMedium;note.TextSize=13;note.TextColor3=stroke.Color;note.TextStrokeTransparency=.6;note.Visible=false;note.Parent=gui
local previewStart,previewEnd,previewWall
local function clearPreview()
 if previewStart then previewStart:Destroy();previewStart=nil end
 if previewEnd then previewEnd:Destroy();previewEnd=nil end
end
local function allowed(vectorOnly)
 local c=p.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 return c and(not vectorOnly or c:GetAttribute('HeroId')=='Vector')and h and h.Health>0 and c:GetAttribute('InputCaptured')and not p:GetAttribute('InventoryOpen')and not c:GetAttribute('UsingSupply')and not c:GetAttribute('FragEquipped')and not Gui.MenuIsOpen and not UIS:GetFocusedTextBox()
end
local function send(name,data)F.VectorAction:FireServer(name,data)end
local function cancel()aiming=false;clearPreview();if p.Character then p.Character:SetAttribute('VectorLeftGrip',nil);if p.Character:GetAttribute('GrappleAnchor')then send('Release')end end end
p.CharacterAdded:Connect(cancel);Gui.MenuOpened:Connect(cancel);UIS.WindowFocusReleased:Connect(cancel)
game.ReplicatedStorage.HeroWeapons.State.OnClientEvent:Connect(function(s)reloading=s.Reloading==true end)
UIS.InputBegan:Connect(function(input,processed)
 if processed or not allowed(false)then return end
 local c=p.Character
 if input.KeyCode==Enum.KeyCode.Space then if c:GetAttribute('GrappleAnchor')then send('Release')elseif c:GetAttribute('VectorZipline')then send('Dismount')end
 elseif input.KeyCode==Enum.KeyCode.E and aimedLine then send('Ride',aimedLine)
 elseif c:GetAttribute('HeroId')=='Vector'and not reloading then
  if input.KeyCode==Enum.KeyCode.Q then
   if c:GetAttribute('GrappleAnchor')then send('Release')else send('Grapple',{Direction=workspace.CurrentCamera.CFrame.LookVector})end
  elseif input.KeyCode==Enum.KeyCode.Z and not c:GetAttribute('GrappleAnchor')then aiming=true end
 end
end)
UIS.InputEnded:Connect(function(input)
 if input.KeyCode==Enum.KeyCode.Z and aiming then aiming=false;if allowed(true)then send('Zipline',{Direction=workspace.CurrentCamera.CFrame.LookVector})end end
end)
-- Set contact before the shared first-person arm pass. Cable follows its final tip.
Run:BindToRenderStep('VectorHandContact',Enum.RenderPriority.Camera.Value+2,function()
 local c=p.Character;local cam=workspace.CurrentCamera;if not c or not cam then return end
 if c:GetAttribute('HeroId')=='Vector'and c:GetAttribute('GrappleAnchor')and allowed(true)and not c:GetAttribute('InspectRig')then
  local age=workspace:GetServerTimeNow()-(c:GetAttribute('GrappleAttachAt')or 0)
  local recoil=math.exp(-math.max(0,age)*15)*.06
  c:SetAttribute('VectorLeftGrip',cam.CFrame*CFrame.new(-.46,-.28,-1.4+recoil))
 else c:SetAttribute('VectorLeftGrip',nil)end
end)
Run:BindToRenderStep('VectorCablePresentation',Enum.RenderPriority.Last.Value+2,function()
 local cam=workspace.CurrentCamera;if not cam then return end
 ring.Visible=false;note.Visible=false;aimedLine=nil
 local c=p.Character;local r=c and c:FindFirstChild('HumanoidRootPart')
 if not aiming then clearPreview()end
 for _,m in world:GetChildren()do
  local hook=m:FindFirstChild('Hook');local cable=hook and hook:FindFirstChild('Cable')
  if cable and cable.From.Value and cable.To.Value then
   local from=cable.From.Value.WorldPosition;local to=cable.To.Value.WorldPosition
   local own=m:GetAttribute('OwnerId')==p.UserId
   if own and c and c:GetAttribute('VectorLeftGrip')and not c:GetAttribute('InspectRig')then
    local arms=cam:FindFirstChild('HeroFirstPersonArms');local arm=arms and arms:FindFirstChild('LeftArm')
    from=arm and arm.CFrame:PointToWorldSpace(Vector3.new(0,0,-arm.Size.Z/2))or c:GetAttribute('VectorLeftGrip').Position
   end
   local time=workspace:GetServerTimeNow();local launch=m:GetAttribute('LaunchedAt')or time;local attach=m:GetAttribute('AttachAt')or time
   local progress=math.clamp((time-launch)/math.max(.01,attach-launch),0,1)
   local tip=from:Lerp(to,progress);Cable.update(cable,from,tip,.06)
   local mesh=m:FindFirstChild('GrappleHook');if mesh and(tip-from).Magnitude>.01 then mesh:PivotTo(CFrame.lookAt(tip,tip+(to-from).Unit)*CFrame.new(0,0,.32))end
  end
  if r and m.Name=='VectorZipline'and m:FindFirstChild('Start')and m:FindFirstChild('End')then
   local point=Q.closest(m.Start.Position,m.End.Position,r.Position+Vector3.yAxis*C.Zipline.HangOffset);local delta=point-r.Position
   if delta.Magnitude<C.Zipline.AttachRange and not workspace:Raycast(r.Position,delta,Q.params(c))then aimedLine=m end
  end
 end
 if not allowed(false)then aiming=false;clearPreview();return end
 if c:GetAttribute('VectorZipline')then note.Text='Space  ·  Jump off';note.Visible=true;return end
 if aimedLine then note.Text='E  ·  Ride zipline';note.Visible=true end
 if c:GetAttribute('HeroId')~='Vector'then return end
 local grapple=c:GetAttribute('GrappleAnchor')
 if grapple then ring.Visible=true;stroke.Color=Color3.fromRGB(238,183,96);note.Text='A / D to swing  ·  Q or Space to release';note.Visible=true;return end
 local hit=Q.target(c,cam.CFrame.LookVector,C.Grapple.Range)
 ring.Visible=hit~=nil;stroke.Color=(c:GetAttribute('GrappleCharges')or 0)>0 and Color3.fromRGB(238,183,96)or Color3.fromRGB(147,157,168)
 if aiming then
  local start,finish,meta=Q.zip(c,cam.CFrame.LookVector);note.Visible=true
  if start then
   if previewEnd and previewWall~=meta.Wall then clearPreview()end
   if not previewStart then
    previewStart=V.anchor(cam,start,finish,C.Zipline.PostHeight)
    previewEnd=meta.Wall and V.wallAnchor(cam,meta.EndSurface,meta.EndNormal)or V.anchor(cam,finish,start,C.Zipline.PostHeight)
    previewWall=meta.Wall
    for _,m in {previewStart,previewEnd}do for _,part in m:GetDescendants()do if part:IsA('BasePart')then part.Transparency=math.max(part.Transparency,.45)end end end
   end
   previewStart:PivotTo(V.anchorFrame(start,finish,C.Zipline.PostHeight))
   previewEnd:PivotTo(meta.Wall and V.wallFrame(meta.EndSurface,meta.EndNormal)or V.anchorFrame(finish,start,C.Zipline.PostHeight))
   note.Text=string.format('Release Z  ·  %s  ·  %d studs',meta.Wall and 'Wall anchor'or 'Platform anchor',(finish-start).Magnitude);note.TextColor3=Color3.fromRGB(238,183,96)
  else clearPreview();note.Text='Aim at a clear wall or platform · 600 stud range';note.TextColor3=Color3.fromRGB(255,164,132)end
 end
end)

-- Original BREAKLINE front end. The server owns membership, selections and clocks.
local P=game.Players.LocalPlayer;local Players=game:GetService('Players');local Run=game:GetService('RunService')
local Tween=game:GetService('TweenService');local Content=game:GetService('ContentProvider')
local UIS=game:GetService('UserInputService');local GS=game:GetService('GuiService');local Social=game:GetService('SocialService')
local F=game.ReplicatedStorage:WaitForChild('HeroPlaytest');local C=require(F.PlaytestConfig);local WC=require(game.ReplicatedStorage.HeroWeapons.WeaponConfig)
local previews=F:WaitForChild('HeroPreviews');local weaponModels=game.ReplicatedStorage.HeroWeapons:WaitForChild('Models')
local Holding=require(game.ReplicatedStorage.HeroWeapons.CharacterHolding);local Handling=require(game.ReplicatedStorage.HeroWeapons.WeaponHandling)
local WeaponVisual=require(game.ReplicatedStorage.HeroWeapons.WeaponVisual)
local Locomotion=require(game.ReplicatedStorage.HeroMovement.WorldLocomotion)
local lime=Color3.fromRGB(210,246,72);local ink=Color3.fromRGB(13,18,29);local panel=Color3.fromRGB(30,40,57);local pale=Color3.fromRGB(239,239,226);local muted=Color3.fromRGB(145,166,177);local orange=Color3.fromRGB(238,113,59);local cyan=Color3.fromRGB(66,188,199)
local gui=Instance.new('ScreenGui');gui.Name='Breakline';gui.ResetOnSpawn=false;gui.IgnoreGuiInset=true;gui.DisplayOrder=200;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=P:WaitForChild('PlayerGui')
local back=Instance.new('Frame');back.Name='Backdrop';back.Size=UDim2.fromScale(1,1);back.BackgroundColor3=ink;back.BorderSizePixel=0;back.Parent=gui
local canvas=Instance.new('Frame');canvas.Name='Canvas';canvas.AnchorPoint=Vector2.new(.5,.5);canvas.Position=UDim2.fromScale(.5,.5);canvas.Size=UDim2.fromOffset(1600,900);canvas.BackgroundTransparency=1;canvas.Parent=gui
local scale=Instance.new('UIScale');scale.Parent=canvas
local page=Instance.new('CanvasGroup');page.Name='Page';page.Size=UDim2.fromScale(1,1);page.BackgroundTransparency=1;page.Parent=canvas
local overlay=Instance.new('Frame');overlay.Name='Overlay';overlay.Size=UDim2.fromScale(1,1);overlay.BackgroundTransparency=1;overlay.ZIndex=20;overlay.Parent=canvas
local state={Phase='Start',Hero='Miasma',Loadout=3,Squad={},Leader=P.UserId};local subpage='Play';local key='';local activeViewports={};local timerLabels={};local pendingInvite;local noticeUntil=0;local lastPhase;local spotlight=1;local customSlot=1;local customWeapons={'AR_O','SMG_H'}
local function frame(parent,name,x,y,w,h,color,transparency)
 local v=Instance.new('Frame');v.Name=name;v.Position=UDim2.fromOffset(x,y);v.Size=UDim2.fromOffset(w,h);v.BackgroundColor3=color or panel;v.BackgroundTransparency=transparency or 0;v.BorderSizePixel=0;v.Parent=parent;if h>12 and w>12 and not name:find('Vignette')then local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,12);c.Parent=v end;return v
end
local function text(parent,name,value,x,y,w,h,size,color,font)
 local t=Instance.new('TextLabel');t.Name=name;t.Text=value;t.Position=UDim2.fromOffset(x,y);t.Size=UDim2.fromOffset(w,h);t.BackgroundTransparency=1;t.TextColor3=color or pale;t.Font=font or Enum.Font.GothamMedium;t.TextSize=size or 22;t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Center;t.TextWrapped=true;t.Parent=parent;return t
end
local function stroke(parent,color,thickness)local s=Instance.new('UIStroke');s.Color=color or muted;s.Transparency=.20;s.Thickness=thickness or 1;s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border;s.Parent=parent;return s end
local function gradient(parent,c1,c2,rot)local g=Instance.new('UIGradient');g.Color=ColorSequence.new(c1,c2);g.Rotation=rot or 90;g.Parent=parent end
local click=Instance.new('Sound');click.Name='BreaklineUIClick';click.SoundId='rbxasset://sounds/volume_slider.ogg';click.Volume=.09;click.PlaybackSpeed=1.3;click.Parent=game.SoundService
local function button(parent,name,label,x,y,w,h,fn,accent)
 local b=Instance.new('TextButton');b.Name=name;b.Text=label;b.Position=UDim2.fromOffset(x,y);b.Size=UDim2.fromOffset(w,h);b.BackgroundColor3=accent or panel;b.BorderSizePixel=0;b.TextColor3=pale;b.Font=Enum.Font.GothamBold;b.TextSize=22;b.AutoButtonColor=false;b.Selectable=true;b.Parent=parent
 local round=Instance.new('UICorner');round.CornerRadius=UDim.new(0,h<40 and 8 or 12);round.Parent=b
 local outline=stroke(b,accent or Color3.fromRGB(103,128,150),2)
 local shade=Instance.new('UIGradient');shade.Rotation=90;shade.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(194,205,215));shade.Parent=b
 local interaction=Instance.new('UIScale');interaction.Name='Interaction';interaction.Parent=b
 local function hover(value)
  Tween:Create(interaction,TweenInfo.new(.16,Enum.EasingStyle.Quad),{Scale=value and 1.025 or 1}):Play()
  Tween:Create(outline,TweenInfo.new(.15),{Transparency=value and 0 or .35,Color=value and lime or(accent or Color3.fromRGB(103,128,150))}):Play()
 end
 b.MouseEnter:Connect(function()hover(true)end);b.MouseLeave:Connect(function()hover(false)end)
 b.SelectionGained:Connect(function()hover(true)end);b.SelectionLost:Connect(function()hover(false)end)
 b.MouseButton1Down:Connect(function()Tween:Create(interaction,TweenInfo.new(.07),{Scale=.97}):Play()end)
 b.MouseButton1Up:Connect(function()hover(true)end)
 if fn then b.Activated:Connect(function()click.TimePosition=0;click:Play();fn()end)end;return b
end
local function command(a,d)F.Action:FireServer(a,d)end
local toast=text(overlay,'Notice','',400,112,800,52,19,pale,Enum.Font.GothamBold);toast.BackgroundColor3=Color3.fromRGB(55,37,29);toast.BackgroundTransparency=.05;toast.Visible=false;toast.ZIndex=30
local function notify(msg)toast.Text=msg;toast.Visible=true;noticeUntil=os.clock()+5 end
local function change(value)subpage=value;key=''end
local function viewport(parent,name,source,x,y,w,h,portrait,weapon)
 if not source then return end
 local vp=Instance.new('ViewportFrame');vp.Name=name;vp.Position=UDim2.fromOffset(x,y);vp.Size=UDim2.fromOffset(w,h);vp.BackgroundTransparency=1;vp.Ambient=Color3.fromRGB(188,202,216);vp.LightColor=Color3.fromRGB(255,231,198);vp.LightDirection=Vector3.new(-.4,-.7,-1);vp.Parent=parent
 local world=Instance.new('WorldModel');world.Parent=vp;local clone=source:Clone()
 for _,d in clone:GetDescendants()do if d:IsA('LuaSourceContainer')or d:IsA('BillboardGui')or d:IsA('SurfaceGui')then d:Destroy()elseif d:IsA('BasePart')then d.Anchored=true;d.CanCollide=false;d.LocalTransparencyModifier=0;if d:IsA('MeshPart')and weapon then d.DoubleSided=true end end end
 clone.Parent=world
 local pivot=clone:GetPivot();local body=clone:FindFirstChild('HumanoidRootPart')
 if body and not weapon then
  clone:PivotTo(body.CFrame:Inverse()*pivot)
  -- The lobby uses the same gun contacts and arm solver as world gameplay.
  if not portrait then
   local weapon=WeaponVisual.build('AR_O',{Optic='Scope2x',Muzzle='Brake',Grip='Grip'})
   if weapon then
    weapon.Name='EquippedWeapon';weapon:ScaleTo(weapon:GetScale()*.85)
    local root=weapon.PrimaryPart;weapon:PivotTo(Handling.bodyGrip(clone,-Handling.Blade)*root.GripPoint.CFrame:Inverse());WeaponVisual.weld(weapon);weapon.Parent=clone
    for _,part in weapon:GetDescendants()do if part:IsA('BasePart')then part.Anchored=true;if part:IsA('MeshPart')then part.DoubleSided=true end end end
    local weld=Instance.new('Weld');weld.Name='LobbyWeaponHold';weld.Part0=clone.RightHand;weld.Part1=root;weld.C0=Handling.contact(clone.RightHand);weld.C1=root.GripPoint.CFrame;weld.Parent=root
   end
  end
  local links,joints={},{}
  for _,joint in clone:GetDescendants()do
   if joint:IsA('Motor6D')then joints[joint.Name]=joint;table.insert(links,{A=joint.Part0,B=joint.Part1,J=joint})
   elseif joint:IsA('WeldConstraint')and joint.Part0 and joint.Part1 then
    local offset=joint.Part0.CFrame:ToObjectSpace(joint.Part1.CFrame)
    table.insert(links,{A=joint.Part0,B=joint.Part1,Offset=offset});table.insert(links,{A=joint.Part1,B=joint.Part0,Offset=offset:Inverse()})
   elseif joint:IsA('Weld')and joint.Part0 and joint.Part1 then table.insert(links,{A=joint.Part0,B=joint.Part1,Offset=joint.C0*joint.C1:Inverse()})end
  end
  local h=clone:FindFirstChildOfClass('Humanoid');Locomotion.step(clone,Vector3.zero,'Walk',true,.016,h and h.HipHeight or 2)
  for _,side in {'Left','Right'}do Locomotion.freeArm(clone,joints,side)end
  if not portrait then Holding.apply(clone)end
  local resolved={[body]=true}
  for _=1,12 do local changed=false
   for _,link in links do if link.A and link.B and resolved[link.A]and not resolved[link.B]then
    local j=link.J;link.B.CFrame=link.A.CFrame*(j and j.C0*j.Transform*j.C1:Inverse()or link.Offset);resolved[link.B]=true;changed=true
   end end
   if not changed then break end
  end
 else clone:PivotTo(CFrame.new()*pivot.Rotation)end
 local cf,size=clone:GetBoundingBox();clone:PivotTo(CFrame.new(-cf.Position)*clone:GetPivot());cf,size=clone:GetBoundingBox()
 local cam=Instance.new('Camera');cam.FieldOfView=portrait and 28 or 35;cam.Parent=vp;vp.CurrentCamera=cam
 if weapon then
  local direction=Vector3.new(1,.06,.15).Unit
  local rotation=CFrame.lookAt(direction,Vector3.zero).Rotation;local ex,ey,ez=0,0,0
  for _,a in {-1,1}do for _,b in {-1,1}do for _,c in {-1,1}do local q=rotation:VectorToObjectSpace(Vector3.new(size.X*a,size.Y*b,size.Z*c)*.5);ex=math.max(ex,math.abs(q.X));ey=math.max(ey,math.abs(q.Y));ez=math.max(ez,math.abs(q.Z))end end end
  local distance=(math.max(ey/math.tan(math.rad(17.5)),ex/(math.tan(math.rad(17.5))*w/h))+ez)*1.05
  cam.CFrame=CFrame.lookAt(direction*distance,Vector3.zero)
 else
  local target=portrait and Vector3.new(0,size.Y*.30,0)or Vector3.new(0,size.Y*.03,0)
  local distance=portrait and size.Y*.72 or math.max(size.Y/(2*math.tan(math.rad(17.5))),size.X*h/w)*1.1
  cam.CFrame=CFrame.lookAt(target+Vector3.new(distance*.53,0,-distance),target)
 end
 table.insert(activeViewports,{Viewport=vp,Model=clone,Base=clone:GetPivot(),Animate=not portrait and not weapon})
 return vp
end
local function heroPortrait(parent,id,x,y,w,h)
 return viewport(parent,'Portrait'..id,previews:FindFirstChild(id),x,y,w,h,true,false)
end
local miniatureCache={}
local function mapPreview(parent,id,x,y,w,h)
 local source=miniatureCache[id]
 if not source then
  source=Instance.new('Model');source.Name=id..'Miniature';local map=workspace.CombatPOIs:FindFirstChild(id);local candidates={}
  if map then for _,part in map:GetDescendants()do
   if part:IsA('BasePart')and part.Transparency<.9 and not(map:FindFirstChild('ArenaEnclosure')and part:IsDescendantOf(map.ArenaEnclosure))then
    local volume=part.Size.X*part.Size.Y*part.Size.Z
    if volume>2 then table.insert(candidates,{Part=part,Score=math.min(volume,1500)+(part:IsA('MeshPart')and 200 or 0)})end
   end
  end end
  table.sort(candidates,function(a,b)return a.Score>b.Score end)
  for index=1,math.min(180,#candidates)do local part=candidates[index].Part:Clone()
   for _,child in part:GetChildren()do if not child:IsA('SurfaceAppearance')and not child:IsA('DataModelMesh')and not child:IsA('Decal')then child:Destroy()end end
   part.Anchored=true;part.CanCollide=false;part.CanQuery=false;part.CFrame=CFrame.new(-C.Maps[id].Center)*part.CFrame
   if candidates[index].Part:IsDescendantOf(map:FindFirstChild('LandscapeDetails')or script)then
    local f=part.CFrame;local v=part.Size;local vertical=math.abs(f.RightVector.Y)*v.X+math.abs(f.UpVector.Y)*v.Y+math.abs(f.LookVector.Y)*v.Z
    local floor=map:GetAttribute('LandscapeFloor')or 0;part.Position+=Vector3.new(0,floor-1-(part.Position.Y-vertical*.4),0)
   end
   part.Parent=source
  end
  if map and map:GetAttribute('LandscapeRevision')then
   local ground=Instance.new('Part');ground.Name='MiniatureLandscape';ground.Shape=Enum.PartType.Cylinder;ground.Size=Vector3.new(1.5,340,340);ground.CFrame=CFrame.new(0,(map:GetAttribute('LandscapeFloor')or 0)-2,0)*CFrame.Angles(0,0,math.pi/2);ground.Material=Enum.Material.Grass;ground.Color=id=='Miasma'and Color3.fromRGB(80,105,74)or id=='Echo'and Color3.fromRGB(109,143,80)or Color3.fromRGB(102,130,76);ground.Anchored=true;ground.CanCollide=false;ground.Parent=source
  end
  miniatureCache[id]=source
 end
 local vp=Instance.new('ViewportFrame');vp.Name='ArenaPreview'..id;vp.Position=UDim2.fromOffset(x,y);vp.Size=UDim2.fromOffset(w,h);vp.BackgroundColor3=Color3.fromRGB(45,65,83);vp.BorderSizePixel=0;vp.Ambient=Color3.fromRGB(180,190,210);vp.LightColor=Color3.fromRGB(255,241,214);vp.LightDirection=Vector3.new(-.5,-1,-.4);vp.Parent=parent
 local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,12);corner.Parent=vp
 local world=Instance.new('WorldModel');world.Parent=vp;local clone=source:Clone();clone.Parent=world
 local camera=Instance.new('Camera');camera.FieldOfView=42;camera.CFrame=CFrame.lookAt(Vector3.new(110,91,126),Vector3.new(0,8,0));camera.Parent=vp;vp.CurrentCamera=camera
 return vp
end
local function backdrop(accent)
 -- Menus live over the actual arena, framed by readable edge vignettes.
 local shade=frame(page,'LeftVignette',0,0,1600,900,ink,.18)
 local g=Instance.new('UIGradient');g.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.02),NumberSequenceKeypoint.new(.24,.20),NumberSequenceKeypoint.new(.55,.88),NumberSequenceKeypoint.new(.77,.42),NumberSequenceKeypoint.new(1,.1)});g.Parent=shade
 local floor=frame(page,'BottomVignette',0,620,1600,280,ink,.05);local fade=Instance.new('UIGradient');fade.Rotation=90;fade.Transparency=NumberSequence.new(1,0);fade.Parent=floor
 text(page,'Build',C.Version,1215,865,340,23,12,muted)
 text(page,'EnvironmentCredit','ROCK ART / REDWOOD ROLEPLAY GROUP',250,868,850,18,10,muted)
end
local function header(selected)
 local bar=frame(page,'Header',24,24,1552,74,ink,.12);stroke(bar,Color3.fromRGB(100,126,143))
 local mark=frame(bar,'BreaklineMark',18,20,12,32,lime);mark.Rotation=18
 text(bar,'Brand','BREAKLINE',43,8,238,55,30,pale,Enum.Font.GothamBlack)
 local tabs={{'Play','PLAY',145},{'Locker','CHARACTERS',230},{'Event','EVENT',155},{'Challenges','CHALLENGES',195},{'Passes','PASSES',155},{'Store','STORE',135}}
 local x=320
 for _,tab in tabs do local enabled=tab[1]=='Play'or tab[1]=='Locker';local active=selected==tab[1]
  local b=button(page,'Nav'..tab[1],tab[2],x,35,tab[3]-10,52,function()if enabled then change(tab[1])else notify('COMING SOON')end end,active and lime or ink)
  b.TextSize=19;b.TextColor3=active and ink or enabled and pale or muted
  if not enabled then b.Text=tab[2]..'  ·';b.BackgroundTransparency=.4 end
  x+=tab[3]
 end
end
local function countdown(parent,x,y,w,label)
 local t=text(parent,'PhaseClock',label or '',x,y,w,38,25,orange,Enum.Font.GothamBold);table.insert(timerLabels,{Text=t,Kind='Phase',Prefix=label or ''});return t
end
local function lockIcon(parent,x,y)
 local shackle=frame(parent,'Shackle',x+9,y,16,16,pale,1);stroke(shackle,muted,2);local c=Instance.new('UICorner');c.CornerRadius=UDim.new(1,0);c.Parent=shackle
 frame(parent,'LockBody',x+4,y+11,26,21,muted,.12);frame(parent,'Keyhole',x+15,y+16,4,8,ink)
end
local function heroRoster(selecting)
 local entries={};for row=1,2 do local n=row==1 and 12 or 16;local start=row==1 and 330 or 166;local y=row==1 and 652 or 758
  for i=1,n do local global=row==1 and i or 12+i;local id=global==1 and 'Vanguard'or global==6 and 'Echo'or global==25 and 'Miasma'or nil
   local b=button(page,id and 'Hero'..id or 'LockedHero'..global,'',start+(i-1)*80,y,74,82,function()
    if id then command('Hero',id)else notify('CHARACTER COMING SOON')end
   end,id==state.Hero and Color3.fromRGB(99,65,39)or panel)
   if id then heroPortrait(b,id,0,-4,74,71);text(b,'Name',id:upper(),2,63,70,16,10,pale,Enum.Font.GothamBold).TextXAlignment=Enum.TextXAlignment.Center
   else
    local head=frame(b,'SilhouetteHead',25,6,19,20,Color3.fromRGB(52,66,76));local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(1,0);corner.Parent=head
    frame(b,'SilhouetteBody',12,26,44,35,Color3.fromRGB(43,55,65));lockIcon(b,18,29)
   end
   table.insert(entries,b)
  end
 end
 -- Role groupings match the 12 / 16 portrait arrangement in the references.
 local groups={{'ASSAULT',330,737,5*80-6},{'SKIRMISHER',730,737,7*80-6},{'RECON',166,843,6*80-6},{'SUPPORT',646,843,6*80-6},{'CONTROLLER',1126,843,4*80-6}}
 for _,g in groups do local b=frame(page,g[1],g[2],g[3],g[4],19,panel);text(b,'Role',g[1],0,0,g[4],19,11,muted,Enum.Font.GothamBold).TextXAlignment=Enum.TextXAlignment.Center end
 if selecting then
  local b=button(page,'LockHero','CONFIRM CHARACTER',1200,580,340,55,function()command('LockHero')end,orange)
  for _,v in state.Squad do if v.UserId==P.UserId and v.Locked then b.Text='CHARACTER LOCKED';b.BackgroundColor3=panel end end
 else button(page,'BackPlay','< BACK',40,845,110,36,function()change('Play')end)end
end
local function squadPanel(selecting)
 local y=selecting and 280 or 180
 text(page,'SquadTitle',selecting and 'YOUR SQUAD / LIVE PICKS'or 'YOUR SQUAD',45,y-44,300,30,17,muted,Enum.Font.GothamBold)
 for index=1,(selecting and math.max(1,#state.Squad)or 3)do local member=state.Squad[index];local card=frame(page,'SquadSlot'..index,45,y+(index-1)*100,275,87,panel,.15);stroke(card,muted)
  if member then heroPortrait(card,member.Hero,0,0,74,85);text(card,'Player',member.Name,85,8,183,30,21,pale,Enum.Font.GothamBold);text(card,'Hero',member.Hero..(member.Locked and ' / LOCKED'or ''),85,38,180,20,16,cyan)
   text(card,'Leader',member.UserId==state.Leader and 'SQUAD LEADER'or 'SQUAD MEMBER',85,61,180,14,9,muted)
   if not selecting and member.UserId~=P.UserId and state.Leader==P.UserId then button(card,'Kick'..member.UserId,'×',247,6,22,22,function()command('Kick',member.UserId)end).TextSize=14 end
  else button(card,'InviteSlot'..index,'+  INVITE PLAYER',0,0,275,87,function()if state.Phase=='Lobby'then change('Invite')else notify('Squad invitations are available in the lobby.')end end).TextColor3=muted end
 end
 if not selecting and #state.Squad>1 then button(page,'LeaveSquad','LEAVE SQUAD',45,y+306,275,32,function()command('LeaveSquad')end).TextSize=12 end
end
local function startScreen()
 backdrop(lime)
 local chip=frame(page,'WelcomeChip',80,278,245,37,ink,.1);text(chip,'Welcome','PUBLIC PLAYTEST',18,0,220,37,17,lime,Enum.Font.GothamBold)
 text(page,'StartTitle','BREAKLINE',72,335,1200,150,122,pale,Enum.Font.GothamBlack)
 text(page,'StartTag','BREAK THROUGH.\nHOLD YOUR GROUND.',82,490,800,92,32,pale,Enum.Font.GothamBold)
 local start=button(page,'Start','LET’S PLAY    >',82,642,385,88,function()command('EnterLobby')end,lime);start.TextColor3=ink;start.TextSize=30
 text(page,'StartFooter','FAST FIGHTS. THREE DISTINCT ARENAS.',85,753,880,35,17,pale)
end
local function lobby()
 local info=C.HeroInfo[state.Hero];backdrop(info.Color);header(subpage=='Locker'and 'Locker'or 'Play')
 viewport(page,'HeroStage',previews[state.Hero],380,125,810,620,false,false)
 if subpage=='Locker'then
  text(page,'HeroTitle',state.Hero:upper(),50,151,510,70,59,pale,Enum.Font.GothamBlack);text(page,'HeroSubtitle',info.Title,54,229,360,45,20,info.Color,Enum.Font.GothamBold)
  for index,item in {{'PASSIVE',info.Passive},{'TACTICAL',info.Tactical},{'ULTIMATE',info.Ultimate}}do
   local card=frame(page,'Skill'..index,48,302+(index-1)*99,315,88,ink,.18);frame(card,'SkillAccent',0,16,4,56,info.Color)
   text(card,'Type',item[1],19,8,280,23,13,muted);text(card,'Name',item[2],19,32,280,47,24,pale,Enum.Font.GothamBold)
  end
  heroRoster(false);return
 end
 squadPanel(false)
 local arena=C.Order[spotlight];local spotlightCard=frame(page,'Spotlight',1170,168,370,342,ink,.12);stroke(spotlightCard,Color3.fromRGB(99,126,145))
 mapPreview(spotlightCard,arena,8,8,354,200)
 text(spotlightCard,'Eyebrow','ARENA SPOTLIGHT / 0'..spotlight,18,220,334,23,13,lime,Enum.Font.GothamBold)
 text(spotlightCard,'Name',C.Maps[arena].Name,18,252,330,60,27,pale,Enum.Font.GothamBlack)
 button(page,'PreviousArena','<',1170,526,64,46,function()spotlight=(spotlight-2)%3+1;key=''end)
 button(page,'NextArena','>',1246,526,64,46,function()spotlight=spotlight%3+1;key=''end)
 text(page,'ArenaCount','03 ARENAS / ONE PLAYLIST',1170,591,370,50,17,pale,Enum.Font.GothamBold)
 text(page,'HeroName',state.Hero:upper(),470,660,640,60,42,pale,Enum.Font.GothamBlack).TextXAlignment=Enum.TextXAlignment.Center
 text(page,'HeroRole',info.Title,470,714,640,29,16,info.Color,Enum.Font.GothamBold).TextXAlignment=Enum.TextXAlignment.Center
 local mode=button(page,'ModeSelect','',45,658,340,178,function()if state.Phase=='Lobby'then change('Modes')else notify('Cancel matchmaking to change mode.')end end,ink)
 text(mode,'ModeType','SELECTED MODE',18,13,300,23,13,lime,Enum.Font.GothamBold)
 text(mode,'ModeTitle','TEAM\nDEATHMATCH',18,43,300,82,32,pale,Enum.Font.GothamBlack)
 text(mode,'ModeAction','2 MIN / RESPAWNS    CHANGE >',18,139,305,24,14,muted)
 local queued=state.Phase=='Queued'or state.Phase=='Connecting'
 local ready=button(page,'Ready',state.Phase=='Connecting'and 'CONNECTING...'or queued and 'CANCEL SEARCH'or 'PLAY    >',590,772,440,82,function()command(queued and 'Cancel'or 'Ready')end,queued and panel or lime)
 ready.TextSize=31;ready.TextColor3=queued and pale or ink
 local label=text(page,'QueueStatus',queued and 'FINDING YOUR MATCH' or 'SQUAD READY / '..math.max(1,#state.Squad)..' OF 3',590,739,440,27,16,pale,Enum.Font.GothamBold);label.TextXAlignment=Enum.TextXAlignment.Center
 if state.Phase=='Queued'then table.insert(timerLabels,{Text=label,Kind='Queue'})end
end
local function modes()
 backdrop(cyan);header('Play');text(page,'ModeHeading','PICK YOUR FIGHT',55,132,1400,65,48,pale,Enum.Font.GothamBlack)
 local main=button(page,'ModeTDM','',55,225,900,555,function()change('Play')end,ink);mapPreview(main,'Vanguard',8,8,884,360);stroke(main,lime,3)
 local tag=frame(main,'LiveTag',22,24,198,36,lime);text(tag,'Live','AVAILABLE NOW',13,0,176,36,16,ink,Enum.Font.GothamBold)
 text(main,'ModeTitle','TEAM DEATHMATCH',25,379,845,62,44,pale,Enum.Font.GothamBlack)
 text(main,'ModeSub','2 MINUTES   /   SOLO, DUO OR TRIO   /   RESPAWNS',27,451,840,32,17,muted)
 local play=button(main,'ChooseTDM','PLAY THIS MODE    >',25,495,385,45,function()change('Play')end,lime);play.TextColor3=ink;play.TextSize=20
 local locked={{'Ranked','RANKED','COMPETITIVE PLAY','Miasma'},{'Unranked','UNRANKED','BATTLE ROYALE','Echo'},{'Range','FIRING RANGE','PRACTICE & EXPERIMENT','Vanguard'}}
 for i,r in locked do local card=button(page,'Mode'..r[1],'',990,225+(i-1)*190,555,174,function()notify('COMING SOON')end,ink)
  mapPreview(card,r[4],8,8,215,158);local tint=frame(card,'LockedShade',8,8,215,158,ink,.46)
  text(card,'Title',r[2],242,22,292,45,29,pale,Enum.Font.GothamBlack);text(card,'Description',r[3],244,72,290,30,14,muted)
  lockIcon(card,243,117);text(card,'Soon','COMING SOON',289,119,240,31,14,muted,Enum.Font.GothamBold)
 end
 button(page,'BackModes','<  BACK',55,805,200,48,function()change('Play')end)
end
local function invitePage()
 backdrop(cyan);header('Play');text(page,'InviteHeading','BUILD YOUR SQUAD',65,135,1200,60,43,pale,Enum.Font.GothamBlack)
 text(page,'InviteSub','Invite players in this server, or invite Roblox friends to join the experience.',65,205,1250,35,18,muted)
 local list=Instance.new('ScrollingFrame');list.Name='AvailablePlayers';list.Position=UDim2.fromOffset(65,280);list.Size=UDim2.fromOffset(960,470);list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ScrollBarThickness=4;list.Parent=page
 local index=0
 for _,p in Players:GetPlayers()do if p~=P then local uid=p.UserId;local member=false;for _,v in state.Squad do if v.UserId==uid then member=true end end
  if not member then local row=frame(list,'Player'..uid,0,index*82,930,70,panel);text(row,'Name',p.DisplayName..'  @'..p.Name,22,12,610,45,20,pale,Enum.Font.GothamBold);button(row,'Invite'..uid,'INVITE',735,12,175,45,function()command('Invite',uid)end,Color3.fromRGB(34,92,98));index+=1 end
 end end
 list.CanvasSize=UDim2.fromOffset(0,index*82)
 if index==0 then text(list,'Empty','No other players in this server yet. Invite a friend to join.',10,15,900,80,23,muted)end
 button(page,'InviteFriends','INVITE ROBLOX FRIENDS',1070,300,460,80,function()
  task.spawn(function()local ok,can=pcall(function()return Social:CanSendGameInviteAsync(P)end)
   if ok and can then Social:PromptGameInvite(P)else notify('Roblox invites are unavailable here. Join the published experience with your friends.')end
  end)
 end,Color3.fromRGB(35,88,94))
 button(page,'BackInvites','BACK',65,790,220,55,function()change('Play')end)
end
local function matchLoading()
 local map=C.Maps[state.Map or 'Vanguard'];backdrop(map.Color)
 text(page,'MatchBrand','BREAKLINE',65,65,800,75,56,pale,Enum.Font.GothamBlack)
 text(page,'MatchMode','TEAM DEATHMATCH',65,165,1300,80,57,pale,Enum.Font.GothamBlack);frame(page,'LoadingRule',65,260,1470,3,map.Color)
 text(page,'MapName',map.Name:upper(),65,290,1400,65,38,map.Color,Enum.Font.GothamBlack)
 viewport(page,'LoadingHero',previews[state.Hero],800,330,650,500,false,false)
 text(page,'Briefing','BREAK THE LINE',65,450,800,60,36,pale,Enum.Font.GothamBlack)
 text(page,'BriefingDetails','Most individual kills after two minutes wins.\nYour squad shares a protected starting area.\nRespawn with your selected loadout after every death.',65,525,740,145,24,muted)
 countdown(page,65,735,850,state.Phase=='Connecting'and 'WAITING FOR PLAYERS' or state.Phase=='Countdown'and 'DEPLOYING IN 'or 'LOADING SECTOR ')
end
local function characterSelect()
 local info=C.HeroInfo[state.Hero];backdrop(info.Color)
 text(page,'SelectTitle','SELECT CHARACTER',45,35,900,65,43,pale,Enum.Font.GothamBlack);countdown(page,1265,45,300,'SELECT / ')
 viewport(page,'SelectedHero',previews[state.Hero],360,110,840,530,false,false)
 text(page,'SelectName',state.Hero:upper(),1150,175,400,70,46,pale,Enum.Font.GothamBlack);text(page,'SelectRole',info.Title,1155,255,380,50,17,info.Color)
 text(page,'SelectAbilities','TACTICAL\n'..info.Tactical..'\n\nULTIMATE\n'..info.Ultimate,1155,335,380,170,21,pale)
 squadPanel(true);heroRoster(true)
end
local function gun(parent,id,x,y,w,h)
 local kit={};for _,aid in {'RedDot','Scope2x','Scope6x','Suppressor','Brake','Grip'}do if WC.canAttach(id,aid)then kit[WC.Attachments[aid].Slot]=aid end end
 local model=WeaponVisual.build(id,kit);if model then viewport(parent,'Weapon'..id,model,x,y,w,h,false,true);model:Destroy()end
end
local function loadouts()
 backdrop(cyan);text(page,'LoadoutTitle','CHOOSE YOUR LOADOUT',55,40,1200,65,46,pale,Enum.Font.GothamBlack);countdown(page,1265,48,290,'EQUIP / ')
 text(page,'LoadoutSub','TWO WEAPONS / FULL COMPATIBLE ATTACHMENTS / 100 SHIELD',58,112,1350,35,17,muted)
 for index,loadout in C.Loadouts do
  local x=55+(index-1)*300;local selected=index==state.Loadout and not state.CustomWeapons
  local card=button(page,'Loadout'..index,'',x,200,282,475,function()command('Loadout',index)end,selected and Color3.fromRGB(48,75,85)or panel)
  if selected then stroke(card,lime,3)end
  text(card,'Category',loadout.Name,16,12,250,50,25,pale,Enum.Font.GothamBlack)
  for slot,id in loadout.Weapons do local y=80+(slot-1)*155;local b=frame(card,'GunCard'..slot,12,y,258,143,Color3.fromRGB(26,50,67));gun(b,id,8,0,240,95)
   text(b,'WeaponName',id:gsub('_','-'),15,91,228,26,21,pale,Enum.Font.GothamBold);text(b,'Kit','FULL KIT  /  '..(WC.Weapons[id].Class=='Sniper'and '6x'or WC.Weapons[id].Class=='Rifle'and '2x'or '1x / IRON'),15,118,238,17,10,cyan)
  end
  text(card,'Description',loadout.Description,16,410,250,52,14,muted)
 end
 button(page,'CustomLoadout','CHOOSE ANY TWO WEAPONS',55,714,475,55,function()change('CustomLoadout')end)
 local confirm=button(page,'LockLoadout',state.LoadoutLocked and 'LOCKED / WAITING' or 'LET’S GO    >',1070,744,475,75,function()command('LockLoadout')end,lime);confirm.TextColor3=ink;confirm.TextSize=30
 text(page,'LoadoutHelp',state.CustomWeapons and ('CUSTOM: '..state.CustomWeapons[1]..' + '..state.CustomWeapons[2])or 'Your loadout is restored after every respawn.',55,796,930,45,18,muted)
end
local function customLoadout()
 backdrop(cyan);text(page,'CustomTitle','BUILD YOUR LOADOUT',55,45,1150,65,43,pale,Enum.Font.GothamBlack);countdown(page,1265,50,285,'EQUIP / ')
 for slot=1,2 do button(page,'Slot'..slot,'SLOT '..slot..'  /  '..customWeapons[slot]:gsub('_','-'),55+(slot-1)*750,145,715,65,function()customSlot=slot;key=''end,customSlot==slot and Color3.fromRGB(37,87,95)or panel)end
 for index,id in WC.Order do local x=55+((index-1)%5)*300;local y=245+math.floor((index-1)/5)*155
  local b=button(page,'Pick'..id,'',x,y,280,137,function()local other=customSlot==1 and 2 or 1;if customWeapons[other]==id then notify('Choose two different weapons.');return end;customWeapons[customSlot]=id;key=''end)
  gun(b,id,10,0,260,95);text(b,'GunLabel',id:gsub('_','-')..'  /  '..WC.Weapons[id].Class,15,99,252,26,15,pale)
 end
 button(page,'SaveCustom','USE THESE TWO WEAPONS',1010,767,535,65,function()command('Loadout',customWeapons);change('Loadout')end,Color3.fromRGB(174,75,38))
 button(page,'BackLoadouts','BACK',55,767,230,65,function()change('Loadout')end)
end
local function results()
 local result=state.Result;if not result then return end;local winner=result.Winners[1];local id=winner and winner.Hero or state.Hero;backdrop(C.HeroInfo[id].Color)
 text(page,'ResultsBrand','BREAKLINE / MATCH COMPLETE',55,40,1450,45,24,muted,Enum.Font.GothamBold)
 text(page,'WinnerTitle',result.Draw and 'DRAW'or 'VICTORY',55,118,1450,90,65,pale,Enum.Font.GothamBlack)
 viewport(page,'WinnerHero',previews[id],40,240,650,540,false,false)
 local names={};for _,row in result.Winners do table.insert(names,row.Name)end
 local name=result.Draw and ((winner and winner.Kills==0)and 'NO ELIMINATIONS' or table.concat(names,' / '))or winner and winner.Name or 'NO WINNER'
 text(page,'WinnerName',name,750,225,790,80,result.Draw and 28 or 46,pale,Enum.Font.GothamBlack)
 if winner then text(page,'WinnerKills',tostring(winner.Kills)..' KILLS',755,310,730,50,30,orange,Enum.Font.GothamBold)end
 local list=Instance.new('ScrollingFrame');list.Name='ResultsScoreboard';list.Position=UDim2.fromOffset(750,392);list.Size=UDim2.fromOffset(785,300);list.BackgroundTransparency=1;list.BorderSizePixel=0;list.ScrollBarThickness=4;list.CanvasSize=UDim2.fromOffset(0,#result.Scoreboard*40);list.Parent=page
 for i,row in result.Scoreboard do text(list,'Result'..i,string.format('%02d   %s   /   %d K   %d D',i,row.Name..' [SQUAD '..row.Team..']',row.Kills,row.Deaths),0,(i-1)*40,760,36,19,row.UserId==P.UserId and cyan or pale)end
 text(page,'ResultReason',result.Reason..' / '..C.Maps[result.Map].Name,750,710,785,35,16,muted)
 button(page,'BackLobby','BACK TO LOBBY',750,789,360,65,function()command('Lobby');change('Play')end)
 button(page,'Requeue','PLAY AGAIN    >',1140,789,395,65,function()command('Requeue');change('Play')end,lime)
end
local hud=frame(canvas,'MatchHUD',540,15,520,117,ink,.15);hud.Visible=false;stroke(hud,muted)
local teamScore=text(hud,'TeamScore','',10,86,500,24,12,cyan);teamScore.TextXAlignment=Enum.TextXAlignment.Center
local clock=text(hud,'MatchClock','02:00',180,5,160,45,32,pale,Enum.Font.GothamBlack);clock.TextXAlignment=Enum.TextXAlignment.Center
local score=text(hud,'Score','',10,51,500,33,15,muted);score.TextXAlignment=Enum.TextXAlignment.Center
local feed=text(canvas,'KillFeed','',1130,138,430,100,16,pale);feed.TextXAlignment=Enum.TextXAlignment.Right;feed.Visible=false;local feedUntil=0
local function inviteOverlay()
 local old=overlay:FindFirstChild('Invitation');if old then old:Destroy()end
 if not pendingInvite then return end
 local invite=pendingInvite;local card=frame(overlay,'Invitation',1040,140,500,195,ink);card.ZIndex=25;stroke(card,cyan,2)
 text(card,'From',invite.From..' invited you to their squad',20,15,460,65,21,pale,Enum.Font.GothamBold).ZIndex=26
 button(card,'AcceptInvite','ACCEPT',20,110,220,55,function()command('AcceptInvite',invite.Token);pendingInvite=nil;inviteOverlay()end,Color3.fromRGB(30,98,101)).ZIndex=26
 button(card,'DeclineInvite','DECLINE',260,110,220,55,function()command('DeclineInvite',invite.Token);pendingInvite=nil;inviteOverlay()end).ZIndex=26
end
local function render()
 local ph=state.Phase
 local squadKey='';for _,v in state.Squad do squadKey..=tostring(v.UserId)..v.Hero..tostring(v.Locked)end
 local newKey=ph..subpage..state.Hero..state.Loadout..squadKey..customSlot..table.concat(customWeapons,',')..tostring(state.LoadoutLocked)..(state.CustomWeapons and table.concat(state.CustomWeapons,',')or '')..spotlight
 if key==newKey then return end;key=newKey
 table.clear(activeViewports);table.clear(timerLabels);page:ClearAllChildren();page.GroupTransparency=1;page.Position=UDim2.fromOffset(0,12);Tween:Create(page,TweenInfo.new(.24,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{GroupTransparency=0,Position=UDim2.fromOffset(0,0)}):Play()
 local playing=ph=='Match';back.Visible=false;page.Visible=not playing;hud.Visible=playing;feed.Visible=playing and os.clock()<feedUntil
 if ph=='Start'then startScreen()
 elseif ph=='Lobby'or ph=='Queued'then if subpage=='Modes'and ph=='Lobby'then modes()elseif subpage=='Invite'and ph=='Lobby'then invitePage()else lobby()end
 elseif ph=='Connecting'or ph=='Loading'or ph=='Countdown'then matchLoading()
 elseif ph=='CharacterSelect'then characterSelect()
 elseif ph=='Loadout'then if subpage=='CustomLoadout'then customLoadout()else loadouts()end
 elseif ph=='Results'then results()end
 if UIS.GamepadEnabled and not playing then task.defer(function()local b=page:FindFirstChildWhichIsA('TextButton',true);if b then GS.SelectedObject=b end end)end
end
local function update(nextState)
 if type(nextState)~='table'then return end
 state=nextState
 if lastPhase~=state.Phase then
  if state.Phase=='Lobby'or state.Phase=='Queued'then subpage='Play'end
  if state.Phase=='Loadout'then subpage='Loadout'end
  P:SetAttribute('InventoryOpen',state.Phase~='Match');lastPhase=state.Phase;key=''
 end
 -- A local menu flag is complementary; server phase guards cannot be bypassed.
 render()
end
F.Action.OnClientEvent:Connect(function(kind,data)
 if kind=='Session'then update(data)
 elseif kind=='Notice'then notify(data)
 elseif kind=='Invite'then pendingInvite=data;inviteOverlay()
 elseif kind=='Elimination'then feed.Text=data.Killer..'  >  '..data.Victim;feedUntil=os.clock()+5 end
end)
Players.PlayerAdded:Connect(function()if subpage=='Invite'then key=''end end);Players.PlayerRemoving:Connect(function()if subpage=='Invite'then key=''end end)
local curtain=frame(gui,'RespawnCover',0,0,1600,900,ink);curtain.Size=UDim2.fromScale(1,1);curtain.ZIndex=10;curtain.Visible=false
local respawnLabel=text(curtain,'RespawnLabel','RETURNING TO YOUR SPAWN AREA',300,410,1000,80,30,pale,Enum.Font.GothamBold);respawnLabel.TextXAlignment=Enum.TextXAlignment.Center;respawnLabel.ZIndex=11;respawnLabel.AnchorPoint=Vector2.new(.5,.5);respawnLabel.Position=UDim2.fromScale(.5,.5);respawnLabel.Size=UDim2.fromScale(.9,.15)
local hidden={}
Run:BindToRenderStep('BreaklineFrontEnd',Enum.RenderPriority.Last.Value+8,function()
 local camera=workspace.CurrentCamera;if camera then local size=camera.ViewportSize;scale.Scale=math.min(size.X/1600,size.Y/900)end
 local playing=state.Phase=='Match'
 local ch=P.Character;local h=ch and ch:FindFirstChildOfClass('Humanoid')
 local spawnReady=ch and ch:GetAttribute('BreaklineSpawnReady')==true and h and h.Health>0
 curtain.Visible=playing and not spawnReady
 if not playing then
  UIS.MouseBehavior=Enum.MouseBehavior.Default;UIS.MouseIconEnabled=true
  if camera then
   local id=state.Map or C.Order[spotlight];local center=C.Maps[id].Center
   local mouse=UIS:GetMouseLocation();local size=camera.ViewportSize
   local offset=Vector3.new((mouse.X/math.max(size.X,1)-.5)*3,math.sin(os.clock()*.2)*.45,(mouse.Y/math.max(size.Y,1)-.5)*2)
   camera.CameraType=Enum.CameraType.Scriptable;camera.FieldOfView=58
   camera.Focus=CFrame.new(center+Vector3.new(0,10,0));camera.CFrame=CFrame.lookAt(center+Vector3.new(108,19,-92)+offset,center+Vector3.new(-5,8,12))
  end
 end
 for _,other in P.PlayerGui:GetChildren()do
  if other:IsA('ScreenGui')and other~=gui and other.Name~='BreaklineLoading'and other.Name~='TouchGui'then
   if not playing then if hidden[other]==nil then hidden[other]=other.Enabled end;other.Enabled=false
   elseif hidden[other]~=nil then other.Enabled=hidden[other];hidden[other]=nil end
  end
 end
 local now=workspace:GetServerTimeNow()
 for _,entry in timerLabels do if entry.Text.Parent then
  if entry.Kind=='Phase'then entry.Text.Text=entry.Prefix..(state.PhaseEnd and tostring(math.max(0,math.ceil(state.PhaseEnd-now)))or '...')
  elseif entry.Kind=='Queue'then local elapsed=math.max(0,math.floor(now-(state.QueueSince or now)));entry.Text.Text=string.format('SEARCHING %02d:%02d / %s',math.floor(elapsed/60),elapsed%60,state.QueueScope or '')..(state.QueueScope=='THIS SERVER' and ' / NEED 2 SQUADS' or '')end
 end end
 if playing then
  local remaining=math.max(0,math.ceil((state.EndAt or now)-now));clock.Text=string.format('%02d:%02d',math.floor(remaining/60),remaining%60)
  local kills,deaths=0,0;for _,row in state.Scoreboard or {}do if row.UserId==P.UserId then kills=row.Kills;deaths=row.Deaths end end
  local teamLabels={};for _,team in state.Teams or {}do table.insert(teamLabels,'SQUAD '..team.Index..': '..team.Kills)end;teamScore.Text=table.concat(teamLabels,'   |   ')
  local leader=state.Scoreboard and state.Scoreboard[1];score.Text=string.format('K %d / D %d     LEADER: %s / %d',kills,deaths,leader and leader.Name or '—',leader and leader.Kills or 0)
 end
 feed.Visible=playing and os.clock()<feedUntil
 if toast.Visible and os.clock()>noticeUntil then toast.Visible=false end
 if pendingInvite and now>pendingInvite.Expires then pendingInvite=nil;inviteOverlay()end
 for _,v in activeViewports do if v.Animate and v.Model.Parent then v.Model:PivotTo(v.Base*CFrame.Angles(0,math.sin(os.clock()*.4)*.05,0))end end
 render()
end)
render();command('Hello');task.spawn(function()pcall(function()Content:PreloadAsync({previews,weaponModels})end);gui:SetAttribute('Ready',true)end);task.delay(30,function()if gui.Parent then gui:SetAttribute('Ready',true)end end)

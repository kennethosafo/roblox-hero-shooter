-- Solo combat HUD and two-weapon backpack. All mutations are server requests.
local Players=game:GetService('Players');local UIS=game:GetService('UserInputService');local Run=game:GetService('RunService')
local Tween=game:GetService('TweenService')
local StarterGui=game:GetService('StarterGui');local Lighting=game:GetService('Lighting')
local p=Players.LocalPlayer;local F=game.ReplicatedStorage:WaitForChild('HeroWeapons')
local GasConfig=require(game.ReplicatedStorage:WaitForChild('HeroAbilities'):WaitForChild('GasAbilityConfig'))
local W=require(F.WeaponConfig);local C=require(F.SurvivalConfig);local Visual=require(F.WeaponVisual);local Supply=require(F.SupplyVisual)
local state={Slots={false,false},Active=1,Ammo={},Items={},SpareAttachments={}}
local ink=Color3.fromRGB(30,39,58);local panel=Color3.fromRGB(48,61,83);local white=Color3.fromRGB(241,246,255)
local muted=Color3.fromRGB(172,189,213);local mint=Color3.fromRGB(153,235,210);local gold=Color3.fromRGB(255,216,153)
local open=false;local character;local healthConnection;local attributeConnection;local bagCards={};local gunCards={};local chooser
local gui=Instance.new('ScreenGui');gui.Name='HeroCombatHUD';gui.IgnoreGuiInset=true;gui.ResetOnSpawn=false;gui.DisplayOrder=40;gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling;gui.Parent=p:WaitForChild('PlayerGui')
local canvas=Instance.new('Frame');canvas.Name='Canvas';canvas.AnchorPoint=Vector2.new(.5,1);canvas.Position=UDim2.fromScale(.5,1);canvas.Size=UDim2.fromOffset(1440,900);canvas.BackgroundTransparency=1;canvas.Parent=gui
local scale=Instance.new('UIScale');scale.Parent=canvas
local function fit()
 local v=gui.AbsoluteSize;if v.X<=0 or v.Y<=0 then v=workspace.CurrentCamera.ViewportSize end;local ratio=math.min(v.X/1440,v.Y/900);scale.Scale=ratio
 local width,height=v.X/ratio,v.Y/ratio;canvas.Size=UDim2.fromOffset(width,height)
 for _,element in canvas:GetChildren() do
  local dock=element:GetAttribute('HudDock')
  if dock then
   local x=element:GetAttribute('BaseX');local y=element:GetAttribute('BaseY')
   if dock=='Right' then x+=width-1440 elseif dock=='Center' then x+=(width-1440)/2 end
   element.Position=UDim2.fromOffset(x,y+height-900)
  elseif element.Name=='Inventory' then element.Position=UDim2.fromOffset(width/2,height/2) end
 end
end
fit();workspace.CurrentCamera:GetPropertyChangedSignal('ViewportSize'):Connect(fit);gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(fit)
local function round(a,r)local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,r);c.Parent=a;return c end
local function frame(parent,name,pos,size,color)
 local a=Instance.new('Frame');a.Name=name;a.Position=UDim2.fromOffset(pos.X,pos.Y);a.Size=UDim2.fromOffset(size.X,size.Y);a.BackgroundColor3=color or panel;a.BorderSizePixel=0;a.Parent=parent;round(a,size.Y>35 and 20 or math.min(8,size.Y/2));return a
end
local function stroke(a,color,thick)local s=Instance.new('UIStroke');s.Color=color or muted;s.Thickness=1;s.Transparency=.83;s.Parent=a;return s end
local function label(parent,text,pos,size,fontSize,color)
 local t=Instance.new('TextLabel');t.Name='Label';t.BackgroundTransparency=1;t.Position=UDim2.fromOffset(pos.X,pos.Y);t.Size=UDim2.fromOffset(size.X,size.Y);t.Text=text;t.Font=(fontSize or 16)>=22 and Enum.Font.GothamBold or Enum.Font.GothamMedium;t.TextSize=fontSize or 16;t.TextColor3=color or white;t.TextXAlignment=Enum.TextXAlignment.Left;t.TextYAlignment=Enum.TextYAlignment.Center;t.Parent=parent;return t
end
local function button(parent,text,pos,size,fn)
 local b=Instance.new('TextButton');b.Name=text:gsub('%W','');b.Position=UDim2.fromOffset(pos.X,pos.Y);b.Size=UDim2.fromOffset(size.X,size.Y);b.BackgroundColor3=panel;b.BorderSizePixel=0;b.Font=Enum.Font.GothamMedium;b.TextSize=14;b.TextColor3=white;b.Text=text;b.AutoButtonColor=true;b.Parent=parent;round(b,14);stroke(b,muted);local base=panel
 b.MouseEnter:Connect(function()Tween:Create(b,TweenInfo.new(.13),{BackgroundColor3=Color3.fromRGB(67,85,110)}):Play()end)
 b.MouseLeave:Connect(function()Tween:Create(b,TweenInfo.new(.18),{BackgroundColor3=base}):Play()end)
 if fn then b.Activated:Connect(fn) end;return b
end
local function view(parent,model,pos,size)
 local v=Instance.new('ViewportFrame');v.Name='Preview';v.Position=UDim2.fromOffset(pos.X,pos.Y);v.Size=UDim2.fromOffset(size.X,size.Y);v.BackgroundTransparency=1;v.Ambient=Color3.fromRGB(200,211,225);v.LightColor=Color3.new(1,1,1);v.LightDirection=Vector3.new(-1,-1,-1);v.Parent=parent
 if not model then return v end
 for _,d in model:GetDescendants() do if d:IsA('LuaSourceContainer') or d:IsA('ProximityPrompt') or d:IsA('BillboardGui') or d:IsA('SurfaceGui') then d:Destroy() elseif d:IsA('BasePart') then d.Anchored=true;d.CanCollide=false;d.LocalTransparencyModifier=0 end end
 local world=Instance.new('WorldModel');world.Parent=v;model.Parent=world
 model:PivotTo(CFrame.Angles(0,math.rad(model:GetAttribute('BackpackId') and 180 or 90),0));local cf,sz=model:GetBoundingBox()
 local camera=Instance.new('Camera');camera.FieldOfView=32;camera.CFrame=CFrame.lookAt(cf.Position+Vector3.new(0,sz.Y*.3,math.max(sz.X/math.max(1,size.X/size.Y),sz.Y,sz.Z*.55)/(2*math.tan(math.rad(16)))*1.2),cf.Position);camera.Parent=v;v.CurrentCamera=camera
 return v
end
local function action(name,data)F.Action:FireServer(name,data)end
local hud=frame(canvas,'SoloVitals',Vector2.new(30,748),Vector2.new(405,122),ink);stroke(hud,mint,2)
local evoStrip=frame(hud,'Evolution',Vector2.new(0,-25),Vector2.new(405,24),Color3.fromRGB(62,87,124))
local evoLabel=label(evoStrip,'LV 1    NEXT LEVEL: 200 EVO',Vector2.new(12,0),Vector2.new(300,24),13)
local upgrade2=label(evoStrip,'◇',Vector2.new(342,0),Vector2.new(25,24),20,muted);local upgrade3=label(evoStrip,'◇',Vector2.new(372,0),Vector2.new(25,24),20,muted)
local portrait=frame(hud,'Portrait',Vector2.new(5,5),Vector2.new(91,112),panel)
local heroNameLabel=label(portrait,'Miasma',Vector2.new(5,84),Vector2.new(84,25),13,mint)
label(hud,p.DisplayName,Vector2.new(110,9),Vector2.new(275,27),19)
local shieldTrack=frame(hud,'ShieldTrack',Vector2.new(110,43),Vector2.new(273,18),Color3.fromRGB(67,81,104))
local shieldFill=frame(shieldTrack,'Fill',Vector2.zero,Vector2.new(273,18),Color3.fromRGB(73,160,255))
local shieldText=label(hud,'SHIELD 50 / 50',Vector2.new(110,63),Vector2.new(275,17),10,muted)
local healthTrack=frame(hud,'HealthTrack',Vector2.new(110,86),Vector2.new(273,14),Color3.fromRGB(67,81,104))
local healthFill=frame(healthTrack,'Fill',Vector2.zero,Vector2.new(273,14),white)
local healthText=label(hud,'HP 100 / 100',Vector2.new(110,102),Vector2.new(275,15),10,muted)
local selectedSupply='ShieldCell'
local quickSignature
local heal=button(canvas,'',Vector2.new(450,799),Vector2.new(120,84),function()action('UseSupply',selectedSupply)end)
heal.Name='QuickSupply'
local quickName=label(heal,'Shield cell',Vector2.new(7,3),Vector2.new(106,16),10,muted);quickName.TextXAlignment=Enum.TextXAlignment.Center
local quickCount=label(heal,'0',Vector2.new(85,49),Vector2.new(28,23),19);quickCount.TextXAlignment=Enum.TextXAlignment.Right
local quickHint=label(heal,'G swap  ·  H use',Vector2.new(4,69),Vector2.new(112,13),10,muted);quickHint.TextXAlignment=Enum.TextXAlignment.Center
local function refreshQuickSupply()
 local def=C.Items[selectedSupply];local count=state.Items[selectedSupply] or 0
 quickName.Text=def.Name;quickCount.Text=tostring(count);quickCount.TextColor3=count>0 and white or muted
 if quickSignature~=selectedSupply then
  local old=heal:FindFirstChild('Preview');if old then old:Destroy() end
  local preview=view(heal,Supply.build(selectedSupply),Vector2.new(20,18),Vector2.new(71,49))
  preview.ImageTransparency=count>0 and 0 or .45;quickSignature=selectedSupply
 else local preview=heal:FindFirstChild('Preview');if preview then preview.ImageTransparency=count>0 and 0 or .45 end end
end
local function cycleSupply()
 local index=table.find(C.Order,selectedSupply) or 1
 for step=1,#C.Order do
  local nextId=C.Order[(index+step-1)%#C.Order+1]
  if (state.Items[nextId] or 0)>0 then selectedSupply=nextId;refreshQuickSupply();return end
 end
 selectedSupply=C.Order[index%#C.Order+1];refreshQuickSupply()
end
local tactical=button(canvas,'',Vector2.new(596,805),Vector2.new(75,62),nil)
tactical.Name='Tactical';view(tactical,require(game.ReplicatedStorage.HeroAbilities.GasVisual).canister(false),Vector2.new(12,2),Vector2.new(51,45))
local tacticalKey=label(tactical,'Q',Vector2.new(27,45),Vector2.new(24,16),12,mint);tacticalKey.TextXAlignment=Enum.TextXAlignment.Center
local ult=frame(canvas,'Ultimate',Vector2.new(692,790),Vector2.new(70,70),Color3.fromRGB(66,66,89));round(ult,35);stroke(ult,gold,2)
local ultSymbol=label(ult,'☣',Vector2.zero,Vector2.new(70,70),32,gold);ultSymbol.Rotation=0;ultSymbol.TextXAlignment=Enum.TextXAlignment.Center
local ultimateLabel=label(canvas,'Z  Ultimate',Vector2.new(674,866),Vector2.new(112,20),12,gold);ultimateLabel.TextXAlignment=Enum.TextXAlignment.Center
local abilityNote=label(canvas,'Miasma gas kit',Vector2.new(589,888),Vector2.new(240,12),9,muted);abilityNote.TextXAlignment=Enum.TextXAlignment.Center
local weaponDisplay=require(F.WeaponHUD).new(canvas)
local compact=weaponDisplay.Root
local function small(element,x,y,anchorX,anchorY)
 element.AnchorPoint=Vector2.new(anchorX or 0,anchorY or 1);element.Position=UDim2.fromOffset(x,y)
 element:SetAttribute('BaseX',x);element:SetAttribute('BaseY',y);element:SetAttribute('HudDock',anchorX==1 and 'Right' or anchorX==.5 and 'Center' or 'Left')
 local size=Instance.new('UIScale');size.Scale=.78;size.Parent=element
end
small(hud,24,892);small(heal,352,892)
small(tactical,650,880,.5,1);small(ult,720,880,.5,1)
small(ultimateLabel,720,899,.5,1);abilityNote.Visible=false
small(compact,1416,878,1,1)
local frag=button(canvas,'',Vector2.zero,Vector2.new(68,72),function()action('EquipFrag')end);frag.Name='FragGrenade'
view(frag,Supply.build('FragGrenade'),Vector2.new(10,1),Vector2.new(48,47))
local fragKey=label(frag,'3',Vector2.new(9,49),Vector2.new(20,18),12,mint)
local fragCount=label(frag,'0',Vector2.new(40,49),Vector2.new(20,18),12,white)
small(frag,1130,878,1,1)


local inventoryButton=button(canvas,'Tab  ·  Your backpack',Vector2.new(1235,883),Vector2.new(175,17),nil)
inventoryButton:SetAttribute('HudDock','Right');inventoryButton:SetAttribute('BaseX',1235);inventoryButton:SetAttribute('BaseY',883)
local usePanel=frame(canvas,'UsingSupply',Vector2.new(525,628),Vector2.new(390,67),ink);usePanel.Visible=false;stroke(usePanel,mint)
local useText=label(usePanel,'',Vector2.new(15,8),Vector2.new(360,24),16)
local useTrack=frame(usePanel,'Track',Vector2.new(15,39),Vector2.new(360,7),panel);local useFill=frame(useTrack,'Fill',Vector2.zero,Vector2.new(0,7),mint)
label(usePanel,'N  CANCEL',Vector2.new(15,49),Vector2.new(360,15),10,muted)
local inventory=frame(canvas,'Inventory',Vector2.zero,Vector2.new(1440,900),ink);inventory.BackgroundTransparency=.04;round(inventory,30);inventory.Visible=false;inventory.AnchorPoint=Vector2.new(.5,.5);inventory.Position=UDim2.fromOffset(720,450);local menuScale=Instance.new('UIScale');menuScale.Scale=.9;menuScale.Parent=inventory
local tab=frame(inventory,'SelectedTab',Vector2.new(58,36),Vector2.new(268,58),Color3.fromRGB(65,113,114));label(tab,'Your loadout',Vector2.new(21,0),Vector2.new(240,58),25)
local inventoryHeroLabel=label(inventory,'Miasma  /  Ready for the next adventure',Vector2.new(360,43),Vector2.new(650,40),18,muted)
local closeButton=button(inventory,'Done  ·  Tab',Vector2.new(1218,43),Vector2.new(164,40),nil);closeButton.Modal=true
local detail=label(inventory,'Make it yours. Tap an attachment to see what fits.',Vector2.new(58,432),Vector2.new(1324,30),14,muted)
local capacity=label(inventory,'BACKPACK',Vector2.new(210,489),Vector2.new(1000,30),16,mint)
local bag=frame(inventory,'Backpack',Vector2.new(210,533),Vector2.new(1020,224),ink);bag.BackgroundTransparency=1
local equipment=frame(inventory,'Equipment',Vector2.new(210,778),Vector2.new(1020,69),panel);stroke(equipment,muted)
local equipText=label(equipment,'',Vector2.new(112,9),Vector2.new(890,51),14)
label(inventory,'Click to use or equip     ·     Right-click to drop     ·     1 / 2 to select a weapon',Vector2.new(210,858),Vector2.new(1120,20),11,muted)
local blur=Instance.new('BlurEffect');blur.Name='InventoryBlur';blur.Size=0;blur.Parent=Lighting
local function setOpen(value)
 open=value;inventory.Visible=value;hud.Visible=not value;heal.Visible=not value;tactical.Visible=not value;ult.Visible=not value;ultimateLabel.Visible=not value;compact.Visible=not value;inventoryButton.Visible=not value;blur.Size=value and 16 or 0;p:SetAttribute('InventoryOpen',value)
 if not value and chooser then chooser:Destroy();chooser=nil end
end
inventoryButton.Activated:Connect(function()setOpen(not open)end);closeButton.Activated:Connect(function()setOpen(false)end)
local function popup(slot,kind)
 if chooser then chooser:Destroy() end
 local gun=state.Slots[slot];if not gun then return end
 chooser=frame(inventory,'AttachmentPicker',Vector2.new(450,330),Vector2.new(540,286),ink);stroke(chooser,mint,2)
 label(chooser,'WEAPON '..slot..'   /   '..string.upper(kind),Vector2.new(18,12),Vector2.new(420,26),16,mint)
 button(chooser,'X',Vector2.new(486,12),Vector2.new(34,26),function()chooser:Destroy();chooser=nil end)
 local y=52
 for _,id in W.AttachmentOrder do if W.Attachments[id].Slot==kind and W.canAttach(gun.Id,id) then
  local n=state.SpareAttachments[id] or 0;local equipped=gun.Attachments[kind]==id
  local b=button(chooser,W.Attachments[id].Name..(equipped and '   EQUIPPED' or ('   BAG: '..n)),Vector2.new(18,y),Vector2.new(502,33),function()
   if n>0 and not equipped then action('EquipAttachment',{Slot=slot,Id=id});chooser:Destroy();chooser=nil end
  end);b.TextColor3=equipped and mint or n>0 and white or muted;y+=40
 end end
 if gun.Attachments[kind] then button(chooser,'REMOVE TO BACKPACK',Vector2.new(18,244),Vector2.new(502,28),function()action('UnequipAttachment',{Slot=slot,Kind=kind});chooser:Destroy();chooser=nil end) end
end
local gunSignatures={}
local function weaponCard(slot)
 local gun=state.Slots[slot];local sig=gun and gun.Id..':'..(gun.Attachments.Optic or '')..':'..(gun.Attachments.Muzzle or '')..':'..(gun.Attachments.Grip or '') or 'empty'
 local holder=gunCards[slot]
 if not holder or gunSignatures[slot]~=sig then
  if holder then holder:Destroy() end
  holder=frame(inventory,'Weapon'..slot,Vector2.new(slot==1 and 58 or 746,124),Vector2.new(636,300),panel);gunCards[slot]=holder;gunSignatures[slot]=sig;stroke(holder,muted,1)
  frame(holder,'Accent',Vector2.new(22,14),Vector2.new(5,24),mint)
  label(holder,'Weapon '..slot,Vector2.new(38,12),Vector2.new(300,24),14,muted)
  if gun then
   local d=W.Weapons[gun.Id];view(holder,Visual.build(gun.Id,gun.Attachments),Vector2.new(32,42),Vector2.new(565,135))
   label(holder,gun.Id..'   '..d.Class,Vector2.new(18,181),Vector2.new(400,32),24)
   label(holder,d.Ammo..' ammo',Vector2.new(18,212),Vector2.new(350,20),12,W.Ammo[d.Ammo].Color)
   for i,spec in W.attachmentSlots(gun.Id) do
    local kind=spec.Slot;local aid=gun.Attachments[kind];local text=aid and W.Attachments[aid].Name or ('+ '..kind)
    local b=button(holder,text,Vector2.new(18+(i-1)*166,247),Vector2.new(155,36),function()popup(slot,kind)end);b.TextSize=11;b.TextColor3=aid and mint or muted
   end
   if #W.attachmentSlots(gun.Id)==0 then label(holder,'Built to go. No attachments needed.',Vector2.new(18,252),Vector2.new(480,25),12,muted) end
  else
   local t=label(holder,'Room for something good',Vector2.new(18,92),Vector2.new(600,60),25,muted);t.TextXAlignment=Enum.TextXAlignment.Center
   label(holder,'Pick up a weapon to get started',Vector2.new(175,165),Vector2.new(400,25),14,muted)
  end
  button(holder,'Equip  '..slot,Vector2.new(495,14),Vector2.new(121,27),function()action('Switch',slot)end)
  local n=label(holder,'',Vector2.new(500,189),Vector2.new(111,41),29);n.Name='Magazine';n.TextXAlignment=Enum.TextXAlignment.Right
 end
 local n=holder:FindFirstChild('Magazine');if n then n.Text=gun and (W.Weapons[gun.Id].UsesReserve and '∞' or tostring(gun.Magazine)) or '' end
 holder.Accent.BackgroundColor3=state.Active==slot and mint or muted
end
local function updateBag()
 for _,v in bagCards do v:Destroy() end;table.clear(bagCards)
 local entries={}
 for _,id in {'Light','Heavy','Energy','Shells'} do
  local amount=state.Ammo[id] or 0;local unit=W.Ammo[id].Pickup
  while amount>0 do table.insert(entries,{Id=id,Count=math.min(unit,amount),Name=string.upper(id),Kind='Ammo',Color=W.Ammo[id].Color});amount-=unit end
 end
 for _,id in {'ShieldCell','ShieldBattery','HealthPack','MedKit','FragGrenade'} do
  local amount=state.Items[id] or 0;local d=C.Items[id]
  while amount>0 do table.insert(entries,{Id=id,Count=math.min(d.Stack,amount),Name=d.Short,Kind='Supply',Color=d.Color});amount-=d.Stack end
 end
 for _,id in W.AttachmentOrder do for _=1,state.SpareAttachments[id] or 0 do table.insert(entries,{Id=id,Count=1,Name=W.Attachments[id].Name,Kind='Attachment',Color=Color3.fromRGB(169,140,231)}) end end
 for index=1,C.PackSlots do
  local e=entries[index];local x=((index-1)%8)*128;local y=math.floor((index-1)/8)*114
  local b=button(bag,'',Vector2.new(x,y),Vector2.new(119,105),nil);table.insert(bagCards,b);b.Name='PackSlot'..index
  if index>(state.PackSlots or C.Backpacks[1].Slots) then
   b.BackgroundTransparency=.8;b.Active=false
   local lock=frame(b,'Locked',Vector2.new(48,29),Vector2.new(22,18),muted);lock.BackgroundTransparency=.5
   label(b,index<=12 and 'Blue bag' or 'Purple bag',Vector2.new(8,61),Vector2.new(103,20),10,muted).TextXAlignment=Enum.TextXAlignment.Center
  elseif e then
   frame(b,'Rarity',Vector2.new(15,96),Vector2.new(89,3),e.Color)
   local icon=e.Kind=='Ammo' and '▰' or e.Kind=='Attachment' and '◎' or e.Id:find('Shield') and '◈' or '+'
   if e.Kind=='Supply' or e.Kind=='Ammo' then view(b,e.Kind=='Supply' and Supply.build(e.Id) or Supply.ammo(e.Id),Vector2.new(18,2),Vector2.new(82,60))
   elseif e.Kind=='Ammo' then
    for i=1,3 do frame(b,'AmmoRound'..i,Vector2.new(33+(i-1)*18,18),Vector2.new(12,32),e.Color) end
   else label(b,icon,Vector2.new(12,5),Vector2.new(92,57),35,e.Color).TextXAlignment=Enum.TextXAlignment.Center end
   label(b,e.Name,Vector2.new(6,65),Vector2.new(108,18),10).TextXAlignment=Enum.TextXAlignment.Center
   label(b,tostring(e.Count),Vector2.new(80,80),Vector2.new(30,18),14).TextXAlignment=Enum.TextXAlignment.Right
   b.Activated:Connect(function()
    if e.Kind=='Supply' then setOpen(false);action(e.Id=='FragGrenade' and 'EquipFrag' or 'UseSupply',e.Id)
    elseif e.Kind=='Attachment' then
     local a=W.Attachments[e.Id];popup(state.Active,a.Slot)
     detail.Text='Select a compatible weapon above, then choose '..a.Name..'.'
    end
   end)
   b.MouseButton2Click:Connect(function()action('DropPackItem',{Id=e.Id})end)
  else
   b.BackgroundTransparency=.55;label(b,'+',Vector2.new(44,28),Vector2.new(32,32),22,Color3.fromRGB(92,112,141)).TextXAlignment=Enum.TextXAlignment.Center
  end
 end
 local pack=C.Backpacks[state.BackpackTier or 1]
 capacity.Text=pack.Name..'    '..tostring(state.PackUsed or #entries)..' / '..pack.Slots..' spaces';capacity.TextColor3=pack.Color
 if equipment:GetAttribute('BackpackTier')~=(state.BackpackTier or 1) then
  local old=equipment:FindFirstChild('Preview');if old then old:Destroy() end
  view(equipment,Supply.backpack(pack.Id),Vector2.new(10,2),Vector2.new(90,64));equipment:SetAttribute('BackpackTier',state.BackpackTier or 1)
 end
end
local function update()
 weaponCard(1);weaponCard(2);updateBag()
 weaponDisplay:update(state)
 if (state.Items[selectedSupply] or 0)==0 then
  for _,id in C.Order do if (state.Items[id] or 0)>0 then selectedSupply=id;break end end
 end
 refreshQuickSupply()
end
local function vitals()
 local ch=character;local h=ch and ch:FindFirstChildOfClass('Humanoid');if not h then return end
 local max=ch:GetAttribute('MaxShield') or C.MaxShield;local shield=ch:GetAttribute('Shield') or 0;local tier=ch:GetAttribute('EvoLevel') or 1;local td=C.Tiers[tier]
 shieldFill.Size=UDim2.fromOffset(273*math.clamp(shield/max,0,1),18);shieldFill.BackgroundColor3=td.Color
 for _,v in shieldTrack:GetChildren() do if v.Name=='Segment' then v:Destroy() end end
 for i=1,math.ceil(max/25)-1 do local v=frame(shieldTrack,'Segment',Vector2.new(273*i*25/max-1,0),Vector2.new(3,18),ink);v.ZIndex=2 end
 healthFill.Size=UDim2.fromOffset(273*math.clamp(h.Health/h.MaxHealth,0,1),14);healthFill.BackgroundColor3=h.Health<30 and Color3.fromRGB(255,100,104) or white
 shieldText.Text=string.format('Shield  %d / %d',math.ceil(shield),max);healthText.Text=string.format('Health  %d / %d',math.ceil(h.Health),h.MaxHealth)
 evoLabel.Text='Level '..tier..'    '..(td.Goal and ('Next: '..math.max(0,math.ceil(td.Goal-(ch:GetAttribute('EvoDamage') or 0)))..' EVO') or 'Shield fully evolved')
 upgrade2.TextColor3=tier>=2 and mint or muted;upgrade3.TextColor3=tier>=3 and mint or muted
 equipText.Text='◈  Shield level '..tier..'   ·   '..max..' capacity       ◇  Level 2 upgrade: '..(tier>=2 and 'unlocked' or 'locked')..'       ◇  Level 3 upgrade: '..(tier>=3 and 'unlocked' or 'locked')..(character and character:GetAttribute('HeroId')=='Miasma'and '\nHold Q / Z to aim · Release to throw · T recalls your aimed trap'or character and character:GetAttribute('HeroId')=='Echo'and '\nQ sends decoy · Look at it + T to toggle mimic · Z scatters nine decoys'or character and character:GetAttribute('HeroId')=='Vector'and '\nQ grapple · A/D swing · Q/Space release · Hold Z to aim zipline · E ride'or '\nCharacter preview · abilities in development')
end
local function bind(ch)
 character=ch;setOpen(false)
 local hero=ch:GetAttribute('HeroDisplayName')or ch:GetAttribute('HeroId')or 'Hero';heroNameLabel.Text=hero;inventoryHeroLabel.Text=hero..'  /  Ready for the next adventure'
 local vg=ch:GetAttribute('HeroId')=='Vanguard'
 local echo=ch:GetAttribute('HeroId')=='Echo'
 local vector=ch:GetAttribute('HeroId')=='Vector'
 for _,v in tactical:GetChildren()do if v:IsA('ViewportFrame')then v:Destroy()end end
 ch.Archivable=true
 view(tactical,(echo or vector)and ch:Clone()or vg and require(game.ReplicatedStorage.HeroAbilities.VanguardVisual).build('SmokeLauncher')or require(game.ReplicatedStorage.HeroAbilities.GasVisual).canister(false),Vector2.new(12,2),Vector2.new(51,45))
 for _,v in ult:GetChildren()do if v:IsA('ViewportFrame')then v:Destroy()end end
 ultSymbol.Visible=not vg and not echo
 if echo then view(ult,ch:Clone(),Vector2.new(13,7),Vector2.new(44,52))end
 if vg then view(ult,require(game.ReplicatedStorage.HeroAbilities.VanguardVisual).build('ArtilleryMissile'),Vector2.new(13,7),Vector2.new(44,52))end
 if healthConnection then healthConnection:Disconnect() end;if attributeConnection then attributeConnection:Disconnect() end
 local h=ch:WaitForChild('Humanoid');healthConnection=h.HealthChanged:Connect(vitals);attributeConnection=ch.AttributeChanged:Connect(vitals);vitals()
 -- Original character bust; no external portrait art.
 local old=portrait:FindFirstChild('Preview');if old then old:Destroy() end
 ch.Archivable=true;local copy=ch:Clone();local v=view(portrait,copy,Vector2.new(0,0),Vector2.new(91,83))
 local head=copy:FindFirstChild('Head');if head then v.CurrentCamera.FieldOfView=28;v.CurrentCamera.CFrame=CFrame.lookAt(head.Position+head.CFrame.LookVector*4+Vector3.new(0,.05,0),head.Position-Vector3.new(0,.25,0)) end
 action('Sync')
end
F.State.OnClientEvent:Connect(function(d)if not d.Slots then return end;state=d;state.Items=state.Items or {};state.SpareAttachments=state.SpareAttachments or {};update()end)
UIS.InputBegan:Connect(function(input,processed)
 if UIS:GetFocusedTextBox() then return end
 if input.KeyCode==Enum.KeyCode.Tab or input.KeyCode==Enum.KeyCode.B then setOpen(not open);return end
 if open and input.KeyCode==Enum.KeyCode.One then action('Switch',1);return end
 if open and input.KeyCode==Enum.KeyCode.Two then action('Switch',2);return end
 if processed then return end
 if input.KeyCode==Enum.KeyCode.Escape and open then setOpen(false)
 elseif not open and input.KeyCode==Enum.KeyCode.G then cycleSupply()
 elseif not open and input.KeyCode==Enum.KeyCode.H then action('UseSupply',selectedSupply)
 elseif input.KeyCode==Enum.KeyCode.N then action('CancelSupply') end
end)
Run.RenderStepped:Connect(function()
 local time=workspace:GetServerTimeNow()
 fragCount.Text=tostring(state.Items.FragGrenade or 0)
 frag.BackgroundColor3=character and character:GetAttribute('FragEquipped') and Color3.fromRGB(69,102,94) or panel
 fragKey.Text=character and character:GetAttribute('FragEquipped') and 'LMB' or '3';fragKey.TextSize=10
 local miasma=character and character:GetAttribute('HeroId')=='Miasma'
 local vanguard=character and character:GetAttribute('HeroId')=='Vanguard'
 local echo=character and character:GetAttribute('HeroId')=='Echo'
 local vector=character and character:GetAttribute('HeroId')=='Vector'
 tactical.Visible=not open and(miasma or vanguard or echo or vector);ult.Visible=not open and(miasma or vanguard or echo or vector);ultimateLabel.Visible=not open and(miasma or vanguard or echo or vector)
 if vector then
  tacticalKey.Text='Q';tacticalKey.TextColor3=(character:GetAttribute('GrappleCharges')or 0)>0 and mint or muted
  local z=math.max(0,(character:GetAttribute('VectorUltimateAt')or 0)-time);ultimateLabel.Text=z<=0 and 'Z  Zipline'or('Z  '..math.ceil(z)..'s');ultSymbol.Text='↗';ultSymbol.TextSize=32
 end
 if echo then
  local q=math.max(0,(character:GetAttribute('EchoTacticalAt')or 0)-time);tacticalKey.Text=q<=0 and 'Q'or('Q '..math.ceil(q));tacticalKey.TextColor3=q<=0 and mint or muted
  local z=math.max(0,(character:GetAttribute('EchoUltimateAt')or 0)-time);ultimateLabel.Text=z<=0 and 'Z  Holograms'or('Z  '..math.ceil(z)..'s')
 end
 if vanguard then
  local charges=character:GetAttribute('SmokeCharges')or 0;tacticalKey.TextColor3=charges>0 and mint or muted;tactical:SetAttribute('SmokeCharges',charges)
  local left=math.max(0,(character:GetAttribute('VanguardUltimateAt')or time)-time);ultimateLabel.Text=left==0 and 'Z  Barrage'or('Z  '..math.ceil(left)..'s')
 end
 if miasma and character:GetAttribute('GasKitReady') then
  local charges=character:GetAttribute('GasCharges') or 0
  local recharge=math.max(0,(character:GetAttribute('GasRechargeAt') or 0)-time)
  tactical.Text='';tacticalKey.TextColor3=charges>0 and mint or muted
  tactical.TextSize=12;tactical.TextColor3=charges>0 and mint or muted
  tactical:SetAttribute('PlacedTraps',character:GetAttribute('GasTrapsPlaced') or 0)
  local remaining=math.max(0,(character:GetAttribute('GasUltimateReadyAt') or 0)-time)
  ultSymbol.Text=remaining<=0 and '☣' or (tostring(math.floor(math.clamp(1-remaining/GasConfig.Ultimate.Cooldown,0,1)*100))..'%')
  ultSymbol.TextSize=remaining<=0 and 32 or 20
  ultimateLabel.Text=remaining<=0 and 'Z  Gas cloud' or ('Z  '..math.ceil(remaining)..'s')
 end
 local id=character and character:GetAttribute('UsingSupply');local def=id and C.Items[id];usePanel.Visible=def~=nil
 if def then local left=math.max(0,(character:GetAttribute('SupplyEnds') or 0)-workspace:GetServerTimeNow());useText.Text=string.upper(def.Name)..'   '..string.format('%.1fs',left);useFill.Size=UDim2.fromOffset(360*math.clamp(1-left/def.Duration,0,1),7) end
end)
pcall(function()StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false);StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false);StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false)end)
p.CharacterAdded:Connect(function(ch)task.spawn(bind,ch)end);if p.Character then task.spawn(bind,p.Character)end
update();fit()

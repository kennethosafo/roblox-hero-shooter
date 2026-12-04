-- Compact two-weapon presentation. A holstered gun keeps its last active slot.
local W=require(script.Parent.WeaponConfig)
local Visual=require(script.Parent.WeaponVisual)
local H={};H.__index=H
local colors={Ink=Color3.fromRGB(30,39,58),Card=Color3.fromRGB(44,60,77),Text=Color3.fromRGB(240,247,251),Muted=Color3.fromRGB(165,185,201),Mint=Color3.fromRGB(153,235,210)}
local function corner(p,r)local c=Instance.new('UICorner');c.CornerRadius=UDim.new(0,r);c.Parent=p end
local function box(parent,name,x,y,w,h,color,r)
 local p=Instance.new('Frame');p.Name=name;p.Position=UDim2.fromOffset(x,y);p.Size=UDim2.fromOffset(w,h);p.BackgroundColor3=color;p.BorderSizePixel=0;p.Parent=parent;corner(p,r or 14);return p
end
local function text(parent,name,value,x,y,w,h,size,color)
 local p=Instance.new('TextLabel');p.Name=name;p.Text=value;p.Position=UDim2.fromOffset(x,y);p.Size=UDim2.fromOffset(w,h);p.BackgroundTransparency=1;p.TextColor3=color or colors.Text;p.TextSize=size;p.Font=size>=24 and Enum.Font.GothamBold or Enum.Font.GothamMedium;p.TextXAlignment=Enum.TextXAlignment.Left;p.Parent=parent;return p
end
local function stroke(p,color,alpha)local a=Instance.new('UIStroke');a.Color=color;a.Transparency=alpha or .65;a.Thickness=1;a.Parent=p;return a end
local function glyph(parent,kind,color)
 if kind=='Optic' then
  local ring=box(parent,'Lens',10,7,16,16,colors.Ink,8);ring.BackgroundTransparency=1;stroke(ring,color,.1)
  box(parent,'Dot',17,14,3,3,color,2);box(parent,'Mount',13,25,11,3,color,1)
 elseif kind=='Muzzle' then
  box(parent,'Barrel',8,12,22,9,color,3)
  for i=0,2 do box(parent,'Vent',11+i*6,13,2,7,colors.Ink,1) end
 elseif kind=='Grip' then
  local p=box(parent,'Handle',13,7,9,22,color,3);p.Rotation=12;box(parent,'Rail',8,6,23,5,color,2)
 end
end
local function silhouette(parent,gun,x,y,w,h)
 local view=Instance.new('ViewportFrame');view.Name='Silhouette';view.ZIndex=10;view.Position=UDim2.fromOffset(x,y);view.Size=UDim2.fromOffset(w,h);view.BackgroundTransparency=1;view.Ambient=Color3.new(1,1,1);view.LightColor=Color3.new(1,1,1);view.Parent=parent
 local model=Visual.build(gun.Id,gun.Attachments);if not model then return end
 for _,v in model:GetDescendants() do
  if v:IsA('SurfaceAppearance') or v:IsA('Decal') or v:IsA('Texture') then v:Destroy()
  elseif v:IsA('BasePart') then
   v.Anchored=true;v.CanCollide=false;v.LocalTransparencyModifier=0;v.Color=colors.Text;v.Material=Enum.Material.SmoothPlastic
   if v:IsA('MeshPart') then v.TextureID='' end
  end
 end
 local world=Instance.new('WorldModel');world.Parent=view;model.Parent=world
 model:PivotTo(CFrame.Angles(0,math.pi/2,0))
 -- Compute camera-space bounds instead of using an oriented model-box size.
 local lo,hi=Vector3.new(math.huge,math.huge,math.huge),Vector3.new(-math.huge,-math.huge,-math.huge)
 for _,v in model:GetDescendants() do if v:IsA('BasePart') and v.Transparency<.95 then
  for _,a in {-1,1} do for _,b in {-1,1} do for _,c in {-1,1} do
   local q=v.CFrame*Vector3.new(a*v.Size.X/2,b*v.Size.Y/2,c*v.Size.Z/2)
   lo=Vector3.new(math.min(lo.X,q.X),math.min(lo.Y,q.Y),math.min(lo.Z,q.Z));hi=Vector3.new(math.max(hi.X,q.X),math.max(hi.Y,q.Y),math.max(hi.Z,q.Z))
  end end end
 end end
 if lo.X==math.huge then return end
 local size=hi-lo;local centre=(hi+lo)/2;local distance=math.max(size.X/(w/h),size.Y)/(2*math.tan(math.rad(15)))*1.12+size.Z/2
 local camera=Instance.new('Camera');camera.FieldOfView=30;camera.CFrame=CFrame.lookAt(centre+Vector3.new(0,0,distance),centre);camera.Parent=view;view.CurrentCamera=camera
end
local short={RedDot='1x',Scope2x='2x',Scope4x='4x',Scope6x='6x',Suppressor='SUP',Brake='BRK',Grip='GRIP'}
local function attachments(parent,gun,x,y,small)
 if not gun then return end
 for i,spec in W.attachmentSlots(gun.Id) do
  local id=gun.Attachments[spec.Slot];local color=id and (spec.Slot=='Optic' and Color3.fromRGB(189,170,251) or spec.Slot=='Muzzle' and colors.Mint or Color3.fromRGB(249,207,146)) or colors.Muted
  local a=box(parent,'Attachment_'..spec.Slot,x+(i-1)*(small and 40 or 70),y,small and 38 or 62,32,colors.Ink,9);a.BackgroundTransparency=id and .12 or .6;stroke(a,color,id and .35 or .82)
  if small then local t=text(a,'Type',id and short[id] or '+',0,0,38,30,10,color);t.TextXAlignment=Enum.TextXAlignment.Center
  else glyph(a,spec.Slot,color);local t=text(a,'Type',id and short[id] or '—',34,9,26,16,9,color);t.TextXAlignment=Enum.TextXAlignment.Center end
  a:SetAttribute('AttachmentId',id);a:SetAttribute('AttachmentSlot',spec.Slot)
 end
end
function H.new(parent)
 local self=setmetatable({lastSlot=1},H)
 self.Root=box(parent,'Weapons',1000,681,350,142,colors.Ink,20);self.Root.BackgroundTransparency=1
 self.Back=box(self.Root,'SecondaryWeapon',30,0,320,34,Color3.fromRGB(38,48,68),17);stroke(self.Back,colors.Muted,.8)
 self.Front=box(self.Root,'SelectedWeapon',0,28,350,114,colors.Card,20);self.Border=stroke(self.Front,colors.Mint,.4)
 local gradient=Instance.new('UIGradient');gradient.Color=ColorSequence.new(Color3.fromRGB(233,255,250),Color3.fromRGB(183,210,229));gradient.Rotation=20;gradient.Parent=self.Front
 self.RearContent=box(self.Back,'Content',0,0,320,34,colors.Ink);self.RearContent.BackgroundTransparency=1
 self.Content=box(self.Front,'Content',0,0,350,114,colors.Ink);self.Content.BackgroundTransparency=1
 self.Magazine=text(self.Front,'Magazine','—',235,10,69,39,34);self.Magazine.TextXAlignment=Enum.TextXAlignment.Right
 self.Reserve=text(self.Front,'Reserve','',245,53,58,20,15,colors.Mint);self.Reserve.TextXAlignment=Enum.TextXAlignment.Right
 self.AmmoBadge=box(self.Front,'AmmoBadge',316,18,22,42,colors.Mint,11)
 for i=0,2 do box(self.AmmoBadge,'Round',6+i*6,12,3,23,colors.Ink,2) end
 self.Status=text(self.Front,'Status','',16,4,241,18,10,colors.Muted)
 self.Tabs=box(self.Root,'SlotTabs',10,119,330,23,colors.Ink,10)
 self.PrimaryTab=text(self.Tabs,'FrontSlot','',8,0,185,23,11,colors.Mint)
 self.SecondaryTab=text(self.Tabs,'RearSlot','',199,0,124,23,10,colors.Muted)
 return self
end
function H:update(state)
 local index=state.Active
 if index~=1 and index~=2 then index=self.lastSlot end
 if not state.Slots[index] and state.Slots[self.lastSlot] then index=self.lastSlot end
 local gun=state.Slots[index];if gun then self.lastSlot=index end
 local rearIndex=index==1 and 2 or 1;local rear=state.Slots[rearIndex]
 self.Root:SetAttribute('FrontSlot',index);self.Root:SetAttribute('FrontWeapon',gun and gun.Id or nil);self.Root:SetAttribute('Holstered',state.Holstered==true)
 local function signature(g)return g and g.Uid..':'..g.Id..':'..(g.Attachments.Optic or '')..':'..(g.Attachments.Muzzle or '')..':'..(g.Attachments.Grip or '') or 'empty' end
 local key=signature(gun)..'|'..signature(rear)
 if key~=self.Signature then
  self.Signature=key;self.Content:ClearAllChildren();self.RearContent:ClearAllChildren()
  if gun then silhouette(self.Content,gun,9,16,210,42);attachments(self.Content,gun,12,62,true)
  else text(self.Content,'Empty','Pick up your first weapon',15,27,200,28,13,colors.Muted) end
  if rear then silhouette(self.RearContent,rear,9,0,112,29);attachments(self.RearContent,rear,180,1,true)
  else text(self.RearContent,'Empty','Second slot is empty',12,3,285,25,11,colors.Muted) end
 end
 self.PrimaryTab.Text=index..'   '..(gun and gun.Id or 'Empty')
 self.SecondaryTab.Text=rearIndex..'   '..(rear and rear.Id or 'Empty')
 if not gun then self.Magazine.Text='—';self.Reserve.Text='';self.AmmoBadge.Visible=false;self.Status.Text='F  Pick up a weapon';return end
 local def=W.Weapons[gun.Id];local ammo=W.Ammo[def.Ammo];local reserve=state.Ammo[def.Ammo] or 0
 self.Magazine.Text=def.UsesReserve and tostring(reserve) or tostring(gun.Magazine)
 self.Magazine.TextColor3=not def.UsesReserve and gun.Magazine<=math.max(2,def.Magazine*.2) and Color3.fromRGB(255,157,151) or colors.Text
 self.Reserve.Text=def.UsesReserve and string.format('%d%% heat',math.floor((gun.Heat or 0)*100)) or tostring(reserve)
 self.Reserve.TextSize=def.UsesReserve and 11 or 15;self.Reserve.TextColor3=ammo.Color
 self.AmmoBadge.Visible=true;self.AmmoBadge.BackgroundColor3=ammo.Color;self.Border.Color=ammo.Color
 self.Status.Text=state.Holstered and 'Stowed' or state.Using and 'Using supply' or state.Reloading and 'Reloading…' or def.Ammo..' ammo'
end
return H

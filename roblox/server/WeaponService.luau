-- Authoritative inventory, pickup claims, shot validation and damage.
local Players=game:GetService('Players')
local ReplicatedStorage=game:GetService('ReplicatedStorage')
local HttpService=game:GetService('HttpService')
local Debris=game:GetService('Debris')
local folder=ReplicatedStorage:WaitForChild('HeroWeapons')
local Config=require(folder.WeaponConfig)
local Inventory=require(folder.WeaponInventory)
local Visual=require(folder.WeaponVisual)
local Handling=require(folder.WeaponHandling)
local Ballistics=require(folder.WeaponBallistics)
local Firing=require(folder.WeaponFiring)
local Pose=require(folder.WeaponPose)
local Survival=require(script.Parent.HeroSurvivalService)
local Supplies=require(folder.SurvivalConfig)
local SupplyVisual=require(folder.SupplyVisual)
local RunService=game:GetService('RunService')
local Service={States={},Loot={},Definitions={}}
local random=Random.new()
local function finite(n)return type(n)=='number' and n==n and math.abs(n)<1e7 end
local function vector(v)return typeof(v)=='Vector3' and finite(v.X) and finite(v.Y) and finite(v.Z) end
local function alive(player)
 local c=player.Character;local h=c and c:FindFirstChildOfClass('Humanoid');local r=c and c:FindFirstChild('HumanoidRootPart')
 return c and h and h.Health>0 and r and c,r,h
end
local function notify(player,message)folder.State:FireClient(player,{Message=message})end
local function stateFor(player)
 local s=Service.States[player]
 if not s then s={Inventory=Inventory.new(),ReloadToken=0,SwitchUntil=0,Tokens=60,TokenTime=os.clock(),LastPickup=0};Service.States[player]=s end
 return s
end
function Service.Send(player)
 local s=stateFor(player)
 for _,gun in s.Inventory.Slots do if gun then Firing.update(gun,Service.Definitions[gun.Id] or Config.Weapons[gun.Id],os.clock()) end end
 local data=Inventory.snapshot(s.Inventory)
 data.Using=s.Using;data.UseEnds=s.UseEnds;data.Holstered=s.Holstered==true;data.Reloading=s.Reloading~=nil;data.ReloadEnds=s.ReloadEnds or 0;data.ReloadDuration=s.ReloadDuration;data.ReloadRounds=s.ReloadRounds
 folder.State:FireClient(player,data)
end
local function cancelReload(s)
 local gun=Inventory.active(s.Inventory);if gun then Firing.cancel(gun,Service.Definitions[gun.Id] or Config.Weapons[gun.Id],os.clock()) end
 s.ReloadToken+=1;s.Reloading=nil;s.ReloadEnds=nil;s.ReloadDuration=nil;s.ReloadRounds=nil
end
function Service.Held(player)
 local s=stateFor(player);local c=player.Character;if not c then return end
 local old=c:FindFirstChild('EquippedWeapon');if old then old:Destroy() end
 local gun=not s.Holstered and Inventory.active(s.Inventory) or nil;c:SetAttribute('WeaponId',gun and gun.Id or nil)
 c:SetAttribute('WeaponHolstered',s.Holstered==true)
 if not gun then
  for joint,transform in s.SavedArmPose or {} do if joint.Parent then joint.Transform=transform end end
  s.WorldJoints=nil;s.Markers=nil;s.SavedArmPose=nil;s.PosedCharacter=nil;s.Aiming=false;c:SetAttribute('WeaponAiming',false)
  return
 end
 local hand=c:FindFirstChild('RightHand');if not hand then return end
 local model=Visual.build(gun.Id,gun.Attachments);if not model then return end
 model.Name='EquippedWeapon';local root=model.PrimaryPart
 local grip=root:FindFirstChild('GripPoint');local target=hand.CFrame*Handling.contact(hand)
 s.Markers=Handling.markers(root,Handling.Scale)
 -- Body-held scale: ~half the v2 hero's height, like a real rifle (was .95).
 -- The old 0.45-stud support-hand clamp is gone: v2 arms reach the real SupportPoint.
 model:ScaleTo(model:GetScale()*(c:GetAttribute('WorldWeaponScale')or .85))
 model:PivotTo(target*(grip and grip.CFrame:Inverse() or CFrame.identity))
 Visual.weld(model);model.Parent=c
 local weld=Instance.new('WeldConstraint');weld.Name='WeaponHold';weld.Part0=hand;weld.Part1=root;weld.Parent=root
 s.WorldJoints={}
 if s.PosedCharacter~=c then s.SavedArmPose={} end
 s.PosedCharacter=c;s.SavedArmPose=s.SavedArmPose or {}
 for _,j in c:GetDescendants() do if j:IsA('Motor6D') or j:IsA('AnimationConstraint') then
  s.WorldJoints[j.Name]=j
  if j.Name:find('Shoulder') or j.Name:find('Elbow') or j.Name:find('Wrist') then if s.SavedArmPose[j]==nil then s.SavedArmPose[j]=j.Transform end end
 end end
 s.Aiming=false;c:SetAttribute('WeaponAiming',false)
end
local function cleanClone(model)
 local copy=model:Clone()
 for _,n in copy:GetDescendants() do if n:IsA('ProximityPrompt') or n:IsA('PackageLink') or n:IsA('LuaSourceContainer') then n:Destroy() end end
 return copy
end
local function makeAnchor(model)
 local root=model.PrimaryPart
 if not root then
  root=Instance.new('Part');root.Name='LootAnchor';root.Size=Vector3.new(.1,.1,.1);root.Transparency=1;root.CFrame=model:GetPivot();root.Parent=model;model.PrimaryPart=root
 end
 for _,p in model:GetDescendants() do if p:IsA('BasePart') then p.Anchored=true;p.CanCollide=false;p.CanTouch=false;p.CanQuery=false end end
 return root
end
function Service.Drop(position,kind,item)
 local model
 if kind=='Weapon' then model=Visual.build(item.Id,item.Attachments)
 elseif kind=='Supply' then model=SupplyVisual.build(item)
 elseif kind=='Ammo' then
  model=SupplyVisual.ammo(item.Id)
 else
  local suffix='_'..'Rifle';local template=folder.AttachmentModels:FindFirstChild(item..suffix)
  model=template and template:Clone() or Instance.new('Model')
 end
 if not model then return end
 if type(item)=='table'and item.MatchId then model:SetAttribute('BreaklineMatchId',item.MatchId)end
 model.Name='Dropped_'..((kind=='Weapon' or kind=='Ammo') and item.Id or item)
 local root=makeAnchor(model);model:PivotTo(CFrame.new(position)*CFrame.Angles(0,math.pi,0));model.Parent=workspace.WeaponLoot
 require(script.Parent.HeroLootFall).start(model,workspace.WeaponLoot)
 model:SetAttribute('LootKind',kind);model:SetAttribute('LootItem',(kind=='Weapon' or kind=='Ammo') and item.Id or item)
 Service.Register(model,kind=='Weapon' and {Kind=kind,Gun=item} or (kind=='Ammo' and {Kind=kind,Item=item.Id,Amount=item.Amount} or {Kind=kind,Item=item}))
 Debris:AddItem(model,180)
end
function Service.Register(model,record)
 if Service.Loot[model] then return end
 local kind=record and record.Kind or model:GetAttribute('LootKind')
 local item=model:GetAttribute('LootItem')
 record=record or {Kind=kind,Item=item,Amount=model:GetAttribute('Amount')}
 if kind=='Weapon' and not record.Gun then record.Gun=Inventory.weapon(item,HttpService:GenerateGUID(false)) end
 record.Respawn=model:GetAttribute('LabRespawn')==true
 if record.Respawn then record.Template=cleanClone(model);record.Parent=model.Parent;record.Position=model:GetPivot() end
 Service.Loot[model]=record
 local root=makeAnchor(model);local prompt=Instance.new('ProximityPrompt');prompt.Name='LootPrompt';prompt.KeyboardKeyCode=Enum.KeyCode.F;prompt.GamepadKeyCode=Enum.KeyCode.ButtonX
 prompt.ActionText='Pick up'
 prompt.ObjectText=kind=='Weapon' and (record.Gun.Id..' | '..Config.Weapons[record.Gun.Id].Ammo) or (kind=='Ammo' and (tostring(record.Amount)..' '..item..' ammo') or (kind=='Backpack' and (item..' backpack') or kind=='Supply' and Supplies.Items[item].Name or Config.Attachments[item].Name))
 prompt.MaxActivationDistance=Config.PickupRange;prompt.HoldDuration=.15;prompt.RequiresLineOfSight=true;prompt.Parent=root
 prompt.Triggered:Connect(function(player)Service.Collect(player,model)end)
 model.Destroying:Connect(function()Service.Loot[model]=nil end)
end
function Service.Collect(player,model)
 local c,r=alive(player);local s=Service.States[player];local record=Service.Loot[model]
 if not c or not s or not record or record.Taken or not model:IsDescendantOf(workspace.WeaponLoot) then return false,'Unavailable' end
 if c:GetAttribute('MovementState')=='Zipline' then return false,'Cannot loot while riding' end
 local position=model.PrimaryPart.Position
 if (r.Position-position).Magnitude>Config.PickupRange+1 then return false,'Too far' end
 local ray=RaycastParams.new();ray.FilterType=Enum.RaycastFilterType.Exclude;ray.FilterDescendantsInstances={c,model}
 local head=c:FindFirstChild('Head') or r;local obstruction=workspace:Raycast(head.Position,position-head.Position,ray)
 if obstruction then return false,'Blocked' end
 local now=os.clock();if now-s.LastPickup<.12 then return false,'Too fast' end
 local previousGun=Inventory.active(s.Inventory)
 local success,old
 if record.Kind=='Weapon' then
  success,old=Inventory.pickupWeapon(s.Inventory,record.Gun)
 elseif record.Kind=='Ammo' then
  local unit=Config.Ammo[record.Item].Pickup;local count=s.Inventory.Ammo[record.Item] or 0
  local room=math.max(0,Inventory.capacity(s.Inventory)-Inventory.packUsed(s.Inventory))*unit+(math.ceil(count/unit)*unit-count)
  local added=Inventory.ammo(s.Inventory,record.Item,math.min(record.Amount,room))
  success=added>0
  if not success then notify(player,'Ammo reserve or backpack is full');return false,'Reserve full' end
  record.Amount-=added
  if record.Amount>0 then
   model:SetAttribute('Amount',record.Amount);model.PrimaryPart.LootPrompt.ObjectText=tostring(record.Amount)..' '..record.Item..' ammo';s.LastPickup=now;Service.Send(player);return true
  end
 elseif record.Kind=='Backpack' then
  success,old=Inventory.upgradePack(s.Inventory,record.Item)
  if not success then notify(player,old);return false,old end
  old=nil
 elseif record.Kind=='Supply' then
  success=Inventory.addItem(s.Inventory,record.Item)
  if not success then notify(player,'Backpack is full');return false,'Pack full' end
 elseif record.Kind=='Attachment' then
  local gun=Inventory.active(s.Inventory);local a=Config.Attachments[record.Item]
  if gun and Config.canAttach(gun.Id,record.Item) and not gun.Attachments[a.Slot] then success,old=Inventory.attach(s.Inventory,record.Item)
  else success=Inventory.storeAttachment(s.Inventory,record.Item);old=not success and 'Backpack is full' or nil end
  if not success then notify(player,old);return false,old end
 end
 if not success then return false,'Rejected' end
 -- No yields between inventory validation/mutation and consuming the shared loot claim.
 if record.Kind~='Ammo' and previousGun then Firing.cancel(previousGun,Service.Definitions[previousGun.Id],now) end
 record.Taken=true;Service.Loot[model]=nil;s.LastPickup=now
 local replacementPosition=position+Vector3.new(1.7,0,0)
 if old then Service.Drop(replacementPosition,record.Kind,old) end
 if record.Kind=='Weapon' then if player.Character:GetAttribute('FragEquipped') then require(game.ServerScriptService.HeroFragGrenadeService).handle(player,'EquipFrag',nil,s,Service) end;s.Holstered=false end
 if record.Kind~='Ammo' then cancelReload(s);s.SwitchUntil=now+Config.SwitchDelay;Service.Held(player) end
 model:Destroy();Service.Send(player)
 if record.Respawn and record.Template then
  task.delay(Config.LootRespawn,function()
   local clone=record.Template;record.Template=nil
   if not record.Parent or not record.Parent.Parent then clone:Destroy();return end
   clone:PivotTo(record.Position);clone.Parent=record.Parent;Service.Register(clone)
  end)
 end
 return true
end
function Service.Reload(player)
 local c=alive(player);if not c then return false end
 local s=stateFor(player);local gun=Inventory.active(s.Inventory)
 if not gun or s.Holstered or s.Reloading or s.Using or c:GetAttribute('MovementState')=='Zipline' then return false end
 local def=Service.Definitions[gun.Id]
 if def.UsesReserve then notify(player,'Energy feed: release fire to cool');return false end
 if not s.Markers then return false,'Missing weapon markers' end
 if gun.Magazine>=def.Magazine or s.Inventory.Ammo[def.Ammo]<=0 then notify(player,'Find '..def.Ammo..' ammo');return false end
 cancelReload(s);local token=s.ReloadToken
 local rounds=math.min(def.Magazine-gun.Magazine,s.Inventory.Ammo[def.Ammo])
 local duration=def.ReloadKind=='ShellFeed' and (def.ReloadStart+def.ShellInsert*rounds+def.ReloadFinish) or def.Reload
 s.Reloading=gun;s.ReloadDuration=duration;s.ReloadRounds=rounds;s.ReloadEnds=workspace:GetServerTimeNow()+duration;Service.Send(player)
 task.delay(duration,function()
  if Service.States[player]~=s or s.ReloadToken~=token or not alive(player) or Inventory.active(s.Inventory)~=gun then return end
  if player.Character:GetAttribute('MovementState')=='Zipline' then cancelReload(s);Service.Send(player);return end
  Inventory.reload(s.Inventory,def);cancelReload(s);Service.Send(player)
 end)
 return true
end
local function validTarget(shooter,humanoid)
 if humanoid.Health<=0 or humanoid.Parent==shooter.Character then return false end
 local other=Players:GetPlayerFromCharacter(humanoid.Parent)
 if other and not shooter.Neutral and not other.Neutral and other.Team==shooter.Team then return false end
 -- Unrelated preview/generation models are not combat targets.
 return other~=nil or humanoid.Parent:GetAttribute('WeaponTarget')==true
end
function Service.Fire(player,data)
 if player:GetAttribute('SessionPhase') and player:GetAttribute('SessionPhase')~='Match'then return false,'Not in a match' end
 local c,r=alive(player);local s=Service.States[player]
 if not c or not s or type(data)~='table' or not vector(data.Origin) or not vector(data.Direction) then return false,'Malformed' end
 local gun=Inventory.active(s.Inventory);local now=os.clock()
 if not gun or s.Holstered or data.Uid~=gun.Uid or s.Reloading or s.Using or now<s.SwitchUntil then return false,'State' end
 if c:GetAttribute('MovementState')=='Zipline' then return false,'Movement' end
 local head=c:FindFirstChild('Head') or r
 local maxSpeed=game.ReplicatedStorage.HeroMovement.Settings:GetAttribute('SprintSpeed') or require(game.ReplicatedStorage.HeroMovement.MovementConfig).SprintSpeed
 if not Handling.validOrigin(head.Position,data.Origin,r.AssemblyLinearVelocity,maxSpeed,Config.MaxOriginLeadSeconds) or data.Direction.Magnitude<.99 or data.Direction.Magnitude>1.01 then return false,'Aim' end
 local def=Service.Definitions[gun.Id]
 if not s.Markers then return false,'Missing weapon markers' end
 local canFire,reason=Firing.ready(gun,def,now)
 if not canFire then return false,reason end
 if (def.UsesReserve and (s.Inventory.Ammo[def.Ammo] or 0)<=0) or (not def.UsesReserve and gun.Magazine<=0) then return false,'Ammo' end
 local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Exclude;params.FilterDescendantsInstances={c,workspace:FindFirstChild('WeaponImportReview'),workspace:FindFirstChild('WeaponLoot')}
 local decoys=require(game.ServerScriptService.HeroEchoAbilityService)
 local skip=params.FilterDescendantsInstances;decoys.excludeFriendly(player,skip);params.FilterDescendantsInstances=skip
 -- A camera moved across nearby geometry must not let the player shoot through it.
 if workspace:Raycast(head.Position,data.Origin-head.Position,params) then return false,'Origin blocked' end
 if def.UsesReserve then s.Inventory.Ammo[def.Ammo]-=1 else gun.Magazine-=1 end
 local interval,hand=Firing.commit(gun,def,now)
 c:SetAttribute('WeaponFiringUntil',workspace:GetServerTimeNow()+math.max(Config.SprintFireRecovery,interval+.03))
 if c:GetAttribute('MovementState')=='Sprint' then
  c:SetAttribute('MovementState','Walk')
  local walk=game.ReplicatedStorage.HeroMovement.Settings:GetAttribute('WalkSpeed') or require(game.ReplicatedStorage.HeroMovement.MovementConfig).WalkSpeed
  c.Humanoid.WalkSpeed=walk
  local velocity=r.AssemblyLinearVelocity;local flat=Vector3.new(velocity.X,0,velocity.Z)
  if c.Humanoid.FloorMaterial~=Enum.Material.Air and flat.Magnitude>walk then flat=flat.Unit*walk;r.AssemblyLinearVelocity=Vector3.new(flat.X,velocity.Y,flat.Z) end
 end
 local spread=def.Spread;local recoil=def.Recoil;local quiet=false;local range=def.Range
 for _,id in gun.Attachments do local item=Config.Attachments[id];if not Config.canAttach(gun.Id,id) then continue end;spread*=((item.Slot=='Optic' and data.Aiming~=true) and 1 or item.Spread);recoil*=item.Recoil;range*=item.Range or 1;quiet=quiet or item.Quiet==true end
 local speed=Vector3.new(r.AssemblyLinearVelocity.X,0,r.AssemblyLinearVelocity.Z).Magnitude
 spread*=1+math.min(speed/45,1)
 if c.Humanoid.FloorMaterial==Enum.Material.Air then spread*=1.5 end
 if c:GetAttribute('MovementState')=='Crouch' then spread*=.8 end
 local requested=finite(data.AimBlend) and math.clamp(data.AimBlend,0,1) or 0
 local permitted=s.Aiming and math.min(1,1-math.exp(-(now-(s.AimStarted or now))*17)+.08) or 0
 local aimBlend=math.min(requested,permitted)
 -- Shotguns retain a physical pellet cone during ADS; other settled ADS stays deterministic.
 spread*=def.Pellets and (1-.25*aimBlend) or (aimBlend>=.98 and 0 or (1-.9*aimBlend))
 local camera=CFrame.lookAt(data.Origin,data.Origin+data.Direction)
 local markers=s.Markers
 local muzzleMarker=hand=='Left' and markers.LeftMuzzle or markers.Muzzle
 local muzzle=(Handling.frame(camera,markers,aimBlend)*muzzleMarker).Position
 local protection=c:FindFirstChild('PlaytestSpawnProtection');if protection then protection:Destroy()end
 local totalDamage=0;local pellets={};local shot
 for _=1,def.Pellets or 1 do
  local direction=data.Direction.Unit;local look=CFrame.lookAt(Vector3.zero,direction)
  local angle=random:NextNumber(0,2*math.pi);local radius=math.sqrt(random:NextNumber())*math.tan(math.rad(spread))
  direction=(look.LookVector+look.RightVector*math.cos(angle)*radius+look.UpVector*math.sin(angle)*radius).Unit
  local hit,finish,aimPoint,barrelBlocked=Ballistics.resolve(workspace,head.Position,data.Origin,direction,range,muzzle,params)
  local damage=0
  if hit then
   local model=hit.Instance:FindFirstAncestorOfClass('Model');local hum=model and model:FindFirstChildOfClass('Humanoid')
   local trapHit=require(game.ServerScriptService.HeroGasAbilityService).hitTrap(hit.Instance,hit.Position)
   local decoyHit=decoys.hit(hit.Instance,player)
   if not trapHit and not decoyHit and hum and validTarget(player,hum) then
    damage=def.Damage*(hit.Instance.Name=='Head' and def.HeadMultiplier or 1)
    local distance=(hit.Position-data.Origin).Magnitude;damage*=math.clamp(1-(distance/range-.5)*.9,.55,1);damage=Survival.damage(hum,damage,player)
   end
  end
  totalDamage+=damage
  local pellet={To=finish,Damage=damage,Normal=hit and hit.Normal or -direction,Hit=hit~=nil,AimPoint=aimPoint,Blocked=barrelBlocked}
  table.insert(pellets,pellet)
  if not shot then shot=table.clone(pellet) end
 end
 shot.Player=player;shot.Uid=gun.Uid;shot.From=muzzle;shot.Damage=totalDamage;shot.Recoil=recoil;shot.Quiet=quiet
 shot.Ammo=def.Ammo;shot.Class=def.Class;shot.WeaponId=gun.Id;shot.AimBlend=aimBlend;shot.Hand=hand
 -- Keep the top-level hit record separate to avoid a cyclic replication table.
 if def.Pellets then shot.Pellets=pellets end
 folder.Shot:FireAllClients(shot)
 Service.Send(player);return true,totalDamage,shot
end
function Service.Handle(player,action,data)
 local s=stateFor(player);local now=os.clock();s.Tokens=math.min(60,s.Tokens+(now-s.TokenTime)*40);s.TokenTime=now
 if s.Tokens<1 then return end;s.Tokens-=1
 if action=='Sync' then Service.Send(player);return end
 if player:GetAttribute('SessionPhase') and player:GetAttribute('SessionPhase')~='Match'then return end
 if not alive(player) then return end
 if action=='UseSupply' or action=='CancelSupply' or action=='EquipAttachment' or action=='UnequipAttachment' or action=='DropPackItem' then Survival.handle(player,action,data,s,Service);return end
 if action=='EquipFrag' or action=='ThrowFrag' then require(game.ServerScriptService.HeroFragGrenadeService).handle(player,action,data,s,Service);return end
 if (action=='Switch' or action=='Stow') and player.Character:GetAttribute('FragEquipped') then require(game.ServerScriptService.HeroFragGrenadeService).handle(player,'EquipFrag',nil,s,Service) end
 if action=='Fire' then Service.Fire(player,data)
 elseif action=='Aim' then
  local valid=data==true and not s.Holstered and Inventory.active(s.Inventory)~=false and Inventory.active(s.Inventory)~=nil and player.Character:GetAttribute('MovementState')~='Zipline' and not s.Reloading
  if valid and not s.Aiming then s.AimStarted=now end
  s.Aiming=valid;player.Character:SetAttribute('WeaponAiming',valid)
 elseif action=='Reload' then s.Aiming=false;player.Character:SetAttribute('WeaponAiming',false);Service.Reload(player)
 elseif action=='Switch' then
  if type(data)~='number' or not finite(data) or now<s.SwitchUntil then return end
  local previousGun=Inventory.active(s.Inventory)
  local changed=false
  if s.Holstered and (data==1 or data==2) and s.Inventory.Slots[data] then s.Inventory.Active=data;changed=true else changed=Inventory.switch(s.Inventory,data) end
  if changed then Survival.cancel(player,s);if previousGun then Firing.cancel(previousGun,Service.Definitions[previousGun.Id],now) end;s.Holstered=false;cancelReload(s);s.SwitchUntil=now+Config.SwitchDelay;Service.Held(player);Service.Send(player) end
 elseif action=='Stow' then
  if s.Holstered or not Inventory.active(s.Inventory) or now<s.SwitchUntil then return end
  Survival.cancel(player,s);s.Holstered=true;cancelReload(s);s.SwitchUntil=now+Config.SwitchDelay
  player.Character:SetAttribute('WeaponFiringUntil',0);Service.Held(player);Service.Send(player)
 end
end
function Service.Start()
 require(game.ServerScriptService.HeroFragGrenadeService).start()
 RunService.PreAnimation:Connect(function()require(folder.CharacterHolding).restore()end)
 RunService.PreSimulation:Connect(function()
  for player,s in Service.States do
   local c=player.Character;local gun=c and c:FindFirstChild('EquippedWeapon')
   if c then local H=require(folder.CharacterHolding);H.syncItem(c);H.apply(c);if gun then for _,v in gun:GetDescendants() do if v:IsA('BasePart') then if v:GetAttribute('ActionRestTransparency')==nil then v:SetAttribute('ActionRestTransparency',v.Transparency)end;v.Transparency=H.item(c) and 1 or v:GetAttribute('ActionRestTransparency') end end end end
   if not gun or not s.WorldJoints then continue end
   local zip=c:GetAttribute('MovementState')=='Zipline'
   local active=Inventory.active(s.Inventory)
   if zip and not s.WasZipline and active then Firing.cancel(active,Service.Definitions[active.Id],os.clock()) end
   s.WasZipline=zip
   local thermal=false
   for _,w in s.Inventory.Slots do if w then local d=Service.Definitions[w.Id];if d and (d.Heat or d.Charge) then Firing.update(w,d,os.clock());thermal=true end end end
   if thermal and os.clock()-(s.LastThermalSync or 0)>.15 then s.LastThermalSync=os.clock();Service.Send(player) end
   if gun:GetAttribute('ZiplineHidden')~=zip then
    gun:SetAttribute('ZiplineHidden',zip)
    for _,part in gun:GetDescendants() do if part:IsA('BasePart') then
     if part:GetAttribute('WorldRestTransparency')==nil then part:SetAttribute('WorldRestTransparency',part.Transparency) end
     part.Transparency=zip and 1 or part:GetAttribute('WorldRestTransparency')
    end end
   end
   if zip then if s.Using then Survival.cancel(player,s);Service.Send(player) end;continue end
   local grip=Handling.bodyGrip(c)
   local right=Handling.handFrame(c.RightHand,grip)
   local dual=gun.PrimaryPart:FindFirstChild('LeftGripPoint')
   local left=Handling.handFrame(c.LeftHand,dual and dual.WorldCFrame or Handling.supportFrame(gun.PrimaryPart))
   -- Shared holding above owns both arm chains; no second competing solver.
  end
 end)
 for id,def in Config.Weapons do
  local copy=table.clone(def);local tuning=folder.Tuning:FindFirstChild(id)
  for key,bounds in {Damage={1,200},RPM={10,1200},Magazine={1,100},Reload={.3,10},Range={50,1500},Spread={0,10},Recoil={0,5}} do
   local value=tuning and tuning:GetAttribute(key)
   if finite(value) and value>=bounds[1] and value<=bounds[2] then copy[key]=key=='Magazine' and math.floor(value) or value end
  end
  Service.Definitions[id]=copy
 end
 local function bind(player)
  stateFor(player)
  player.CharacterAdded:Connect(function(c)
   local s=stateFor(player);cancelReload(s);s.Inventory=Inventory.new();s.Holstered=false;s.SwitchUntil=0
   c:WaitForChild('Humanoid',10)
   local h=c:FindFirstChildOfClass('Humanoid')
   Survival.bind(player,c,s)
   if h then h.Died:Once(function()
    if player.Character~=c then return end
    local r=c:FindFirstChild('HumanoidRootPart')
    if r then for i=1,2 do local gun=s.Inventory.Slots[i];if gun then Service.Drop(r.Position+Vector3.new(i*1.5,1,0),'Weapon',gun) end end end
    cancelReload(s);s.Inventory=Inventory.new();s.Holstered=false;Service.Held(player);Service.Send(player)
   end) end
   Service.Send(player)
  end)
 end
 Players.PlayerAdded:Connect(bind);for _,p in Players:GetPlayers() do bind(p) end
 Players.PlayerRemoving:Connect(function(p)local s=Service.States[p];if s then Survival.cancel(p,s);cancelReload(s) end;Service.States[p]=nil end)
 folder.Action.OnServerEvent:Connect(Service.Handle)
 for _,m in workspace.WeaponLoot:GetChildren() do if m:IsA('Model') then Service.Register(m) end end
 local lab=workspace:FindFirstChild('SurvivalLab');local test=lab and lab:FindFirstChild('DamageTest');local prompt=test and test:FindFirstChild('DamageTest')
 if prompt then local last={}
  prompt.Triggered:Connect(function(player)
   local c,r,h=alive(player);if not c or (r.Position-test.Position).Magnitude>8 or os.clock()-(last[player] or 0)<1 then return end
   last[player]=os.clock();Survival.damage(h,25);Service.Send(player)
  end)
 end
 print('[Weapons] '..#Config.Order..'-weapon loot prototype ready')
end
return Service

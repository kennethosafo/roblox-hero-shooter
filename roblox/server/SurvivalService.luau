-- Server-owned vitals, timed healing, and backpack actions.
local Players=game:GetService('Players')
local F=game.ReplicatedStorage.HeroWeapons
local C=require(F.SurvivalConfig);local W=require(F.WeaponConfig);local I=require(F.WeaponInventory)
local V={}
function V.cancel(player,s)
 s.UseToken=(s.UseToken or 0)+1;s.Using=nil;s.UseEnds=nil;s.UseHealthAtStart=nil
 if player.Character then player.Character:SetAttribute('UsingSupply',nil);player.Character:SetAttribute('SupplyEnds',nil) end
end
function V.bind(player,c,s)
 V.cancel(player,s);c:SetAttribute('MaxShield',C.MaxShield);c:SetAttribute('Shield',C.MaxShield)
 c:SetAttribute('EvoLevel',1);c:SetAttribute('EvoDamage',0)
 local h=c:FindFirstChildOfClass('Humanoid');if not h then return end
 -- Supplies own health recovery in this prototype; suppress Roblox's default regeneration.
 local function suppress(v)if v.Name=='Health' and v:IsA('Script') then v.Enabled=false end end
 for _,v in c:GetChildren() do suppress(v) end;c.ChildAdded:Connect(suppress)
 h.MaxHealth=C.MaxHealth;h.Health=C.MaxHealth
 local old=h.Health
 h.HealthChanged:Connect(function(health)if health<old and (not s.Using or health<(s.UseHealthAtStart or old)) then V.cancel(player,s) end;old=health end)
 h.Died:Once(function()V.cancel(player,s)end)
end
function V.damage(h,amount,shooter,bypassShield)
 if amount<=0 or h.Health<=0 or h.Parent:FindFirstChildOfClass('ForceField') then return 0 end
 local c=h.Parent;local targetPlayer=Players:GetPlayerFromCharacter(c)
 if targetPlayer and targetPlayer:GetAttribute('SessionPhase') and targetPlayer:GetAttribute('SessionPhase')~='Match'then return 0 end
 if shooter and shooter:GetAttribute('SessionPhase') and shooter:GetAttribute('SessionPhase')~='Match'then return 0 end
 if shooter and targetPlayer then
  if shooter:GetAttribute('MatchId')~=targetPlayer:GetAttribute('MatchId')or shooter:GetAttribute('ActivePOI')~=targetPlayer:GetAttribute('ActivePOI')then return 0 end
  if shooter~=targetPlayer and not shooter.Neutral and not targetPlayer.Neutral and shooter.Team==targetPlayer.Team then return 0 end
 end
 if shooter then c:SetAttribute('LastAttackerUserId',shooter.UserId);c:SetAttribute('LastCombatDamageAt',workspace:GetServerTimeNow())end
 local shield=c:GetAttribute('Shield') or 0
 local absorbed=bypassShield and 0 or math.min(shield,amount);local health=math.min(h.Health,amount-absorbed)
 c:SetAttribute('Shield',shield-absorbed);h:TakeDamage(amount-absorbed)
 local victim=Players:GetPlayerFromCharacter(c)
 if victim then
  local S=require(game.ServerScriptService.HeroWeaponService);local s=S.States[victim]
  if s then V.cancel(victim,s);S.Send(victim) end
 end
 if shooter and shooter.Character then
  local ch=shooter.Character;local evo=(ch:GetAttribute('EvoDamage') or 0)+absorbed+health
  local tier=ch:GetAttribute('EvoLevel') or 1
  ch:SetAttribute('EvoDamage',evo)
  while C.Tiers[tier].Goal and evo>=C.Tiers[tier].Goal do
   local prev=C.Tiers[tier].Shield;tier+=1
   ch:SetAttribute('EvoLevel',tier);ch:SetAttribute('MaxShield',C.Tiers[tier].Shield)
   ch:SetAttribute('Shield',math.min(C.Tiers[tier].Shield,(ch:GetAttribute('Shield') or 0)+C.Tiers[tier].Shield-prev))
  end
 end
 return absorbed+health
end
function V.use(player,s,id,S)
 local def=C.Items[id];local c=player.Character;local h=c and c:FindFirstChildOfClass('Humanoid')
 if not def or def.Kind=='Grenade' or not h or h.Health<=0 or s.Using or s.Reloading or c:GetAttribute('MovementState')=='Zipline' or c:GetAttribute('MovementState')=='Slide' then return false end
 if (s.Inventory.Items[id] or 0)<1 then return false end
 local value=def.Kind=='Health' and h.Health or (c:GetAttribute('Shield') or 0)
 local maximum=def.Kind=='Health' and h.MaxHealth or (c:GetAttribute('MaxShield') or 0)
 if value>=maximum then return false end
 if c:GetAttribute('FragEquipped') then require(game.ServerScriptService.HeroFragGrenadeService).handle(player,'EquipFrag',nil,s,S) end
 V.cancel(player,s);local token=s.UseToken;s.Using=id;s.UseHealthAtStart=h.Health;s.UseEnds=workspace:GetServerTimeNow()+def.Duration
 s.Aiming=false;c:SetAttribute('WeaponAiming',false);c:SetAttribute('UsingSupply',id);c:SetAttribute('SupplyEnds',s.UseEnds);S.Send(player)
 task.delay(def.Duration,function()
  if S.States[player]~=s or s.UseToken~=token or player.Character~=c or h.Health<=0 or c:GetAttribute('MovementState')=='Zipline' then return end
  if (s.Inventory.Items[id] or 0)<1 then V.cancel(player,s);S.Send(player);return end
  local current=def.Kind=='Health' and h.Health or (c:GetAttribute('Shield') or 0)
  if current>=maximum then V.cancel(player,s);S.Send(player);return end
  F.SoundCue:FireClient(player,'SupplyComplete',id)
  s.Inventory.Items[id]-=1
  if def.Kind=='Health' then h.Health=math.min(h.MaxHealth,h.Health+def.Amount) else c:SetAttribute('Shield',math.min(c:GetAttribute('MaxShield'),current+def.Amount)) end
  V.cancel(player,s);S.Send(player)
 end)
 return true
end
function V.handle(player,action,data,s,S)
 if action=='UseSupply' then return V.use(player,s,data,S)
 elseif action=='CancelSupply' then V.cancel(player,s);S.Send(player);return true
 elseif action=='EquipAttachment' then
  if type(data)~='table' or (data.Slot~=1 and data.Slot~=2) then return false end
  local gun=s.Inventory.Slots[data.Slot];local id=data.Id
  if type(id)~='string' or not gun or not W.canAttach(gun.Id,id) or (s.Inventory.SpareAttachments[id] or 0)<1 then return false end
  local slot=W.Attachments[id].Slot;local old=gun.Attachments[slot]
  if old==id then return false end
  s.Inventory.SpareAttachments[id]-=1
  if old then s.Inventory.SpareAttachments[old]=(s.Inventory.SpareAttachments[old] or 0)+1 end
  gun.Attachments[slot]=id;V.cancel(player,s);s.ReloadToken+=1;s.Reloading=nil;s.ReloadEnds=nil
  S.Held(player);S.Send(player);return true
 elseif action=='UnequipAttachment' then
  if type(data)~='table' or (data.Slot~=1 and data.Slot~=2) or type(data.Kind)~='string' then return false end
  local gun=s.Inventory.Slots[data.Slot];local id=gun and gun.Attachments[data.Kind]
  if not id or not I.storeAttachment(s.Inventory,id) then return false end
  gun.Attachments[data.Kind]=nil;V.cancel(player,s);s.ReloadToken+=1;s.Reloading=nil;s.ReloadEnds=nil;S.Held(player);S.Send(player);return true
 elseif action=='DropPackItem' then
  if type(data)~='table' or type(data.Id)~='string' then return false end
  local id=data.Id;local inv=s.Inventory;local kind
  if C.Items[id] and (inv.Items[id] or 0)>0 then inv.Items[id]-=1;kind='Supply'
  elseif W.Attachments[id] and (inv.SpareAttachments[id] or 0)>0 then inv.SpareAttachments[id]-=1;kind='Attachment'
  elseif W.Ammo[id] and (inv.Ammo[id] or 0)>0 then
   local amount=math.min(W.Ammo[id].Pickup,inv.Ammo[id]);inv.Ammo[id]-=amount
   S.Drop(player.Character.HumanoidRootPart.Position+Vector3.new(0,0,-3),'Ammo',{Id=id,Amount=amount});V.cancel(player,s);S.Send(player);return true
  end
  if not kind then return false end
  V.cancel(player,s);S.Drop(player.Character.HumanoidRootPart.Position+Vector3.new(0,0,-3),kind,id);S.Send(player);return true
 end
 return false
end
return V

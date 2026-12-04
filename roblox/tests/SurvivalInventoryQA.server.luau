-- Play-only integration checks using real runtime modules; never installed in Edit.
local S=require(game.ServerScriptService.HeroWeaponService);local V=require(game.ServerScriptService.HeroSurvivalService)
local F=game.ReplicatedStorage.HeroWeapons;local W=require(F.WeaponConfig);local I=require(F.WeaponInventory);local C=require(F.SurvivalConfig)
local p=game.Players:GetPlayers()[1];local s=S.States[p];local c=p.Character;local h=c.Humanoid
local result=Instance.new('StringValue');result.Name='SurvivalQAResult';result.Parent=game.ReplicatedStorage
local command=Instance.new('StringValue');command.Name='SurvivalQACommand';command.Parent=game.ReplicatedStorage
local count=0;local function check(v,msg)assert(v,msg);count+=1 end
local ok,err=xpcall(function()
 for _,id in W.Order do
  check(W.canAttach(id,'Scope6x')==(id=='SR_A'),'Sniper scope exclusive '..id)
  for _,aid in W.AttachmentOrder do
   local temp=I.new();temp.Slots[1]=I.weapon(id,'qa');local accepted=I.attach(temp,aid)
   check(accepted==W.canAttach(id,aid),'Shared attachment enforcement '..id..' '..aid)
  end
 end
 check(not W.canAttach('Pistol_G','Brake') and not W.canAttach('SG_PUMP','Grip'),'Fixed hardware excluded')
 local inv=I.new();check(I.packUsed(inv)==0,'Empty pack')
 for _=1,I.capacity(inv)*4 do check(I.addItem(inv,'ShieldCell'),'Fill supply stacks') end
 check(not I.addItem(inv,'ShieldCell'),'Pack overflow rejected')
 check(not I.storeAttachment(inv,'Scope6x'),'Attachment overflow rejected')
 local ff=c:FindFirstChildOfClass('ForceField');if ff then ff:Destroy() end
 check(c:GetAttribute('Shield')==50 and h.Health==100,'Spawn vitals')
 V.damage(h,65);check(c:GetAttribute('Shield')==0 and h.Health==85,'Shield absorbs first; overflow to health')
 s.Inventory.Items={ShieldCell=3,ShieldBattery=1,HealthPack=2,MedKit=1}
 check(V.use(p,s,'ShieldCell',S),'Start cell');check(not V.use(p,s,'ShieldCell',S),'Duplicate use rejected')
 local gun=I.weapon('AR_M','qa-fire');gun.Magazine=10;s.Inventory.Slots={gun,false};s.Holstered=false;S.Held(p)
 check(not S.Reload(p),'Reload blocked during supply use')
 V.cancel(p,s);task.wait(2.6);check(s.Inventory.Items.ShieldCell==3 and c:GetAttribute('Shield')==0,'Cancelled cell consumes nothing')
 check(V.use(p,s,'ShieldCell',S),'Restart cell');task.wait(2.65)
 check(s.Inventory.Items.ShieldCell==2 and c:GetAttribute('Shield')==25,'Cell restores exactly 25')
 check(V.use(p,s,'HealthPack',S),'Health use begins');V.damage(h,1);task.wait(3.1)
 check(s.Inventory.Items.HealthPack==2 and not s.Using,'Damage cancels health use without consuming')
 check(V.use(p,s,'ShieldBattery',S),'Battery begins');task.wait(4.15)
 check(c:GetAttribute('Shield')==50 and s.Inventory.Items.ShieldBattery==0,'Battery fills to shield cap')
 check(not V.use(p,s,'ShieldCell',S),'Full shield rejects waste')
 h.Health=20;check(V.use(p,s,'HealthPack',S),'Start health pack');task.wait(3.15)
 check(h.Health==45 and s.Inventory.Items.HealthPack==1,'Health pack restores 25 with no passive regeneration')
 check(V.use(p,s,'MedKit',S),'Start med kit');task.wait(5.15)
 check(h.Health==100 and s.Inventory.Items.MedKit==0,'Med kit restores full health')
 s.Inventory.SpareAttachments={Scope6x=1,Brake=1}
 check(not V.handle(p,'EquipAttachment',{Slot=1,Id='Scope6x'},s,S),'Reject sniper scope on rifle')
 check(s.Inventory.SpareAttachments.Scope6x==1,'Rejected equip retains item')
 check(V.handle(p,'EquipAttachment',{Slot=1,Id='Brake'},s,S),'Compatible equip accepted')
 check(gun.Attachments.Muzzle=='Brake' and s.Inventory.SpareAttachments.Brake==0,'Equip conserves count')
 check(V.handle(p,'UnequipAttachment',{Slot=1,Kind='Muzzle'},s,S),'Unequip accepted')
 check(not gun.Attachments.Muzzle and s.Inventory.SpareAttachments.Brake==1,'Unequip returns item')
 check(not V.handle(p,'DropPackItem',{Id='NotAnItem'},s,S),'Unknown drop rejected')
 check(not V.handle(p,'EquipAttachment',{Slot=3,Id='Brake'},s,S),'Invalid slot rejected')
 s.Inventory.Items.HealthPack=2
 local before=s.Inventory.Items.HealthPack;check(V.handle(p,'DropPackItem',{Id='HealthPack'},s,S),'Supply drop accepted')
 check(s.Inventory.Items.HealthPack==before-1,'Drop decrements exactly once')
end,debug.traceback)
result.Value=game.HttpService:JSONEncode({passed=count,ok=ok,error=ok and '' or tostring(err)})
local function seed()
 V.cancel(p,s);s.ReloadToken+=1;s.Reloading=nil;s.Holstered=false;s.SwitchUntil=0
 s.Inventory=I.new();s.Inventory.Slots={I.weapon('AR_M','review-rifle'),I.weapon('SR_A','review-sniper')}
 s.Inventory.Slots[1].Magazine=24;s.Inventory.Slots[1].Attachments={Optic='Scope2x',Muzzle='Brake'}
 s.Inventory.Slots[2].Magazine=5;s.Inventory.Slots[2].Attachments={Optic='Scope6x'}
 s.Inventory.Ammo={Light=60,Heavy=108,Energy=60,Shells=16};s.Inventory.Items={ShieldCell=6,ShieldBattery=1,HealthPack=4,MedKit=1};s.Inventory.SpareAttachments={RedDot=1,Grip=1}
 h.Health=70;c:SetAttribute('Shield',25);c:SetAttribute('MaxShield',75);c:SetAttribute('EvoLevel',2)
 S.Held(p);S.Send(p)
end
command.Changed:Connect(function(value)
 if value=='Seed' then seed()
 elseif value=='Damage' then V.damage(h,25);S.Send(p)
 elseif value=='Empty' then V.cancel(p,s);s.Inventory=I.new();S.Held(p);S.Send(p) end
end)

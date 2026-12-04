local folder=game.ReplicatedStorage.HeroWeapons
local C=require(folder.WeaponConfig);local I=require(folder.WeaponInventory)
local checks=0
local function check(value,label)assert(value,label);checks+=1 end
local count=0;local damages={}
for _,id in C.Order do local def=C.Weapons[id];count+=1;check(C.Ammo[def.Ammo]~=nil,'Unknown ammo');check(def.Damage>0 and def.Damage==def.Damage,'Positive finite per-projectile damage');check(folder.Models:FindFirstChild(id)~=nil,'Missing model '..id) end
check(count==13,'Thirteen active guns; deleted loot stays archived')
local s=I.new();check(not I.active(s),'Start unarmed')
local a=I.weapon('AR_O','a');check(I.pickupWeapon(s,a),'First gun');check(s.Active==1,'First slot')
local b=I.weapon('SMG_F','b');check(I.pickupWeapon(s,b),'Second gun');check(s.Active==2,'Second slot')
check(not I.switch(s,3),'Reject third slot');check(not I.switch(s,0/0),'Reject NaN slot');check(I.switch(s,1),'Select first')
local c=I.weapon('Pistol_F','c');local ok,old=I.pickupWeapon(s,c);check(ok and old==a,'Third gun replaces selected and returns dropped object');check(s.Slots[2]==b and #s.Slots==2,'Two-slot cap')
check(I.ammo(s,'Light',100)==100,'Ammo loot');check(I.reload(s)==16,'Pistol load');check(s.Ammo.Light==84,'Shared reserve charged')
check(I.switch(s,2),'Select SMG');check(I.reload(s)==30,'SMG same ammo');check(s.Ammo.Light==54,'Shared pool across guns');check(s.Ammo.Heavy==0 and s.Ammo.Energy==0,'Ammo types isolated')
check(I.ammo(s,'Light',999)==246 and s.Ammo.Light==300,'Reserve cap');check(I.ammo(s,'Light',1)==0,'Full reserve consumes nothing');check(I.ammo(s,'Bogus',30)==0,'Unknown ammo rejected')
check(I.attach(s,'Grip'),'SMG grip');check(I.attach(s,'Suppressor'),'SMG suppressor');ok,old=I.attach(s,'Brake');check(ok and old=='Suppressor','Replacing attachment returns old item');check(not I.attach(s,'Brake'),'Duplicate not consumed')
I.switch(s,1);check(not I.attach(s,'Grip'),'Pistol grip rejected');check(I.attach(s,'RedDot'),'Pistol optic accepted')
check(not I.attach(s,'Scope2x'),'Pistol cannot equip 2x')
check(not C.canAttach('SMG_F','Scope2x'),'Short SMG is 1x only')
check(C.canAttach('SMG_G','Scope2x'),'SMG_G supports 2x')
check(not C.canAttach('AR_L','Scope4x'),'AR_L mount stops at 2x')
check(C.canAttach('AR_N','Scope4x'),'Precision AR supports 4x')
check(C.canAttach('SR_A','Scope6x'),'Sniper accepts 6x')
check(not C.canAttach('AR_N','Scope6x'),'Sniper scope rejected on AR')
check(not C.canAttach('SR_A','RedDot'),'Sniper mount rejects 1x')
check(not C.Weapons.SR_A.Automatic,'Sniper is not automatic')
local copy=I.snapshot(s);copy.Slots[1].Attachments.Optic='Scope2x';copy.Ammo.Light=0;check(s.Slots[1].Attachments.Optic=='RedDot' and s.Ammo.Light==300,'Snapshot cannot mutate authority')
for id,item in C.Attachments do for _,class in {'Rifle','Pistol'} do if item.Classes[class] then check(folder.AttachmentModels:FindFirstChild(id..'_'..class)~=nil,'Attachment visual '..id..class) end end end
return {passed=checks,weapons=count}

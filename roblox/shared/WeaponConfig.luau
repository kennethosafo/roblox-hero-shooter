-- Prototype balance, not final creative approval. Studio attributes on Tuning/<id>
-- override Damage, RPM, Magazine, Reload, Range, Spread and Recoil at server startup.
local Config = {}
Config.Ammo = {Light={Color=Color3.fromRGB(238,183,85),Pickup=60,Cap=300},Heavy={Color=Color3.fromRGB(83,200,166),Pickup=48,Cap=300},Energy={Color=Color3.fromRGB(179,237,76),Pickup=60,Cap=300},Shells={Color=Color3.fromRGB(226,98,100),Pickup=16,Cap=96}}
Config.Order = {'AR_L','AR_M','AR_N','AR_O','AR_P','SMG_F','SMG_H','Pistol_G','SR_A','SG_PUMP','SG_AUTO','EN_HEAT','EN_BURST'}
local rows = {
 -- id, class, ammo, body damage, rpm, mag, reload seconds, range studs, hip spread degrees, recoil degrees
 {'AR_L','Rifle','Energy',22,600,28,2.2,650,1.1,.65},
 {'AR_M','Rifle','Heavy',25,480,24,2.5,700,1.2,.9},
 {'AR_N','Rifle','Energy',27,420,22,2.4,750,.9,.85},
 {'AR_O','Rifle','Light',20,660,30,2.1,600,1.3,.55},
 {'AR_P','Rifle','Heavy',29,360,20,2.6,800,.85,1.05},
 {'SMG_F','SMG','Light',14,840,30,1.8,350,1.6,.45},
 {'SMG_G','SMG','Energy',16,780,28,1.9,380,1.5,.5},
 {'SMG_H','SMG','Heavy',17,660,26,2.1,420,1.4,.6},
 {'SMG_I','SMG','Light',15,900,32,1.7,330,1.7,.4},
 {'SMG_J','SMG','Energy',19,600,24,2,450,1.2,.7},
 {'Pistol_F','Pistol','Light',24,360,16,1.4,400,1.3,.8},
 {'Pistol_G','Pistol','Light',26,330,15,1.5,420,1.2,.85},
 {'Pistol_H','Pistol','Heavy',28,300,14,1.6,450,1.1,.9},
 {'Pistol_I','Pistol','Energy',30,280,14,1.6,470,1,.95},
 {'Pistol_J','Pistol','Light',32,260,12,1.5,450,1,1},
 {'Pistol_K','Pistol','Heavy',34,240,12,1.7,500,.95,1.05},
 {'Pistol_L','Pistol','Energy',36,220,11,1.7,520,.9,1.1},
 {'Pistol_M','Pistol','Heavy',38,200,10,1.8,550,.85,1.2},
 {'Pistol_N','Pistol','Energy',40,180,10,1.8,570,.8,1.25},
 {'Pistol_O','Pistol','Heavy',42,160,9,1.9,600,.75,1.35},
 {'SG_PUMP','Shotgun','Shells',9,72,6,2.9,160,4.0,1.8},
 {'SG_AUTO','Shotgun','Shells',6,180,8,2.6,135,4.8,1.2},
 {'EN_HEAT','Rifle','Energy',17,600,0,0,600,1.65,.7},
 {'EN_BURST','Rifle','Energy',17,900,28,2.5,750,1.15,.8},
 {'SR_A','Sniper','Heavy',80,50,5,3.0,1400,1.8,2.1},
}
Config.Weapons = {}
for index,r in rows do
 Config.Weapons[r[1]]={Id=r[1],Class=r[2],Ammo=r[3],Damage=r[4],RPM=r[5],Magazine=r[6],Reload=r[7],Range=r[8],Spread=r[9],Recoil=r[10],Automatic=r[2]=='Rifle' or r[2]=='SMG',HeadMultiplier=1.5,SoundPitch=.96+(index%5)*.025}
end
-- All added numbers are provisional tuning. Damage is per pellet/projectile.
Config.Weapons.AR_P.Burst=3;Config.Weapons.AR_P.RPM=840;Config.Weapons.AR_P.BurstPause=.29;Config.Weapons.AR_P.Magazine=24
Config.Weapons.AR_P.Optics={RedDot=true,Scope2x=true}
Config.Weapons.SMG_F.RPM=1080;Config.Weapons.SMG_H.RPM=930
Config.Weapons.AR_N.Automatic=false
Config.Weapons.Pistol_G.Dual=true;Config.Weapons.Pistol_G.Magazine=30;Config.Weapons.Pistol_G.RPM=480;Config.Weapons.Pistol_G.Reload=2.1
Config.Weapons.SG_PUMP.Pellets=8;Config.Weapons.SG_PUMP.Automatic=false;Config.Weapons.SG_PUMP.HeadMultiplier=1.25
Config.Weapons.SG_AUTO.Pellets=8;Config.Weapons.SG_AUTO.Automatic=true;Config.Weapons.SG_AUTO.HeadMultiplier=1.25
Config.Weapons.EN_HEAT.UsesReserve=true
Config.Weapons.EN_HEAT.Heat={PerShot=.105,CoolRate=.38,CoolDelay=.25,Unlock=.35,MinLock=.8}
Config.Weapons.EN_BURST.Burst=4;Config.Weapons.EN_BURST.BurstPause=.25
Config.Weapons.EN_BURST.Charge={PerShot=.055,DecayDelay=3,DecayRate=.18,MaxAcceleration=.40}
-- Reload time is a separate balance lever, not a shared wait for all weapons.
local reloads={AR_L={1.75,'Cell'},AR_M={2.05,'Magazine'},AR_N={1.90,'Cell'},AR_O={1.55,'InternalFeed'},AR_P={1.95,'Magazine'},SMG_F={1.25,'Magazine'},SMG_H={1.45,'InternalFeed'},Pistol_G={1.70,'Dual'},SR_A={2.45,'InternalFeed'},SG_PUMP={2.47,'ShellFeed'},SG_AUTO={2.15,'Magazine'},EN_BURST={2.15,'Cell'}}
for id,r in reloads do Config.Weapons[id].Reload=r[1];Config.Weapons[id].ReloadKind=r[2] end
Config.Weapons.SG_PUMP.ReloadStart=.35;Config.Weapons.SG_PUMP.ShellInsert=.32;Config.Weapons.SG_PUMP.ReloadFinish=.20
Config.Attachments={
 RedDot={Name='1x optic',Slot='Optic',Zoom=1,Spread=.8,Recoil=1,Range=1,Classes={Rifle=true,SMG=true,Pistol=true,Shotgun=true},RifleModel='Optic_A',PistolModel='Optic_Pistol_A'},
 Scope2x={Name='2x optic',Slot='Optic',Zoom=2,Spread=.65,Recoil=1,Range=1.15,Classes={Rifle=true,SMG=true,Pistol=true,Shotgun=true},RifleModel='Optic_C',PistolModel='Optic_Pistol_C'},
 Scope4x={Name='4x scope',Slot='Optic',Tube=true,Zoom=4,Spread=.5,Recoil=1,Range=1.35,Classes={Rifle=true},RifleModel='Optic_G'},
 Scope6x={Name='6x sniper scope',Slot='Optic',Tube=true,Zoom=6,Spread=.4,Recoil=1,Range=1.5,Classes={Sniper=true}},
 Suppressor={Name='Suppressor',Slot='Muzzle',Zoom=1,Spread=.9,Recoil=.9,Range=1,Quiet=true,Classes={Rifle=true,SMG=true,Pistol=true,Sniper=true,Shotgun=true},RifleModel='Muzzle_Suppressor_A',PistolModel='Muzzle_Pistol_Suppressor_A'},
 Brake={Name='Muzzle brake',Slot='Muzzle',Zoom=1,Spread=.95,Recoil=.65,Range=1,Classes={Rifle=true,SMG=true,Pistol=true,Sniper=true,Shotgun=true},RifleModel='Muzzle_Brake_A',PistolModel='Muzzle_Pistol_Brake_A'},
 Grip={Name='Vertical grip',Slot='Grip',Zoom=1,Spread=.7,Recoil=.75,Range=1,Classes={Rifle=true,SMG=true,Shotgun=true},RifleModel='ForwardGrip_A'},
}
local profiles={
 AR_L={RedDot=true,Scope2x=true},AR_M={RedDot=true,Scope2x=true},
 AR_N={RedDot=true,Scope2x=true,Scope4x=true},AR_O={RedDot=true,Scope2x=true},AR_P={RedDot=true,Scope2x=true},
 SMG_F={RedDot=true},SMG_G={RedDot=true,Scope2x=true},SMG_H={RedDot=true},SMG_I={RedDot=true},SMG_J={RedDot=true,Scope2x=true},
 SR_A={Scope6x=true},Pistol_G={},SG_PUMP={RedDot=true},SG_AUTO={RedDot=true},EN_HEAT={RedDot=true,Scope2x=true},EN_BURST={RedDot=true,Scope2x=true,Scope4x=true},
}
for id,def in Config.Weapons do def.Optics=profiles[id] or {RedDot=true} end
-- Explicit per-weapon hardware compatibility; the inventory and server share this table.
local hardware={
 AR_L={Brake=true,Grip=true},AR_M={Suppressor=true,Brake=true,Grip=true},
 AR_N={Brake=true},AR_O={Suppressor=true,Brake=true,Grip=true},AR_P={Brake=true,Grip=true},
 SMG_F={Brake=true},SMG_H={Suppressor=true,Brake=true},Pistol_G={},
 SR_A={Suppressor=true},SG_PUMP={},SG_AUTO={Brake=true},EN_HEAT={Grip=true},EN_BURST={Brake=true,Grip=true},
}
Config.AttachmentOrder={'RedDot','Scope2x','Scope4x','Scope6x','Suppressor','Brake','Grip'}
function Config.canAttach(weaponId,attachmentId)
 local def,item=Config.Weapons[weaponId],Config.Attachments[attachmentId]
 if not def or not item or not item.Classes[def.Class] then return false end
 if item.Slot=='Optic' then
  if attachmentId=='Scope6x' then return def.Class=='Sniper' and def.Optics[attachmentId]==true end
  return def.Optics[attachmentId]==true
 end
 return hardware[weaponId]~=nil and hardware[weaponId][attachmentId]==true
end
function Config.attachmentSlots(id)
 local slots={}
 for _,slot in {'Optic','Muzzle','Grip'} do
  local options={}
  for _,aid in Config.AttachmentOrder do if Config.Attachments[aid].Slot==slot and Config.canAttach(id,aid) then table.insert(options,aid) end end
  if #options>0 then table.insert(slots,{Slot=slot,Options=options}) end
 end
 return slots
end
Config.BaseAimFOV=65
Config.PickupRange=7
Config.SwitchDelay=.3
Config.HolsterHoldDuration=.45
Config.SprintFireRecovery=.22
Config.MaxOriginLeadSeconds=.22
Config.LootRespawn=35 -- Lab fixtures only; dropped items never duplicate/respawn.
return Config

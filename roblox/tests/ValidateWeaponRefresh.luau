local f=game.ReplicatedStorage.HeroWeapons
local C=require(f.WeaponConfig);local I=require(f.WeaponInventory);local F=require(f.WeaponFiring)
local V=require(f.WeaponVisual);local H=require(f.WeaponHandling)
local checks=0
local function check(value,label)assert(value,label);checks+=1 end
local function near(a,b,label)check(math.abs(a-b)<1e-5,label)end
check(#C.Order==13,'Retained nine plus four new guns')
local expected={AR_L=true,AR_M=true,AR_N=true,AR_O=true,AR_P=true,SMG_F=true,SMG_H=true,Pistol_G=true,SR_A=true,SG_PUMP=true,SG_AUTO=true,EN_HEAT=true,EN_BURST=true}
for _,id in C.Order do check(expected[id],'No deleted roster entry '..id) end
for kind,def in C.Ammo do
 local state=I.new();check(state.Ammo[kind]==0,'New reserve '..kind)
 check(I.ammo(state,kind,1000)==def.Cap,'Reserve cap '..kind)
 check(I.ammo(state,kind,1)==0,'Full reserve '..kind)
 check(I.ammo(state,kind,-2)==0,'Negative pickup '..kind)
end
local burst=C.Weapons.AR_P;local gun=I.weapon('AR_P','burst');local t=10
for cycle=1,8 do
 for round=1,3 do
  check(F.ready(gun,burst,t),'Burst shot admitted')
  local interval=F.commit(gun,burst,t)
  near(interval,round==3 and burst.BurstPause or 60/burst.RPM,'Individual round timing')
  check(not F.ready(gun,burst,t+.001),'Spam rejected between rounds')
  t=gun.NextShot
 end
 check(gun.BurstIndex==0,'Three rounds complete one burst')
end
F.commit(gun,burst,t);local before=gun.NextShot;F.cancel(gun,burst,t+.01)
check(gun.BurstIndex==0 and gun.NextShot>=before,'Cancellation never accelerates burst')
check(not C.canAttach('AR_P','Scope4x') and C.canAttach('AR_P','Scope2x'),'AR_P approved optic mounts')
local heat=C.Weapons.EN_HEAT;gun=I.weapon('EN_HEAT','heat');t=20
for n=1,10 do check(F.ready(gun,heat,t),'Heat shot '..n);F.commit(gun,heat,t);t=gun.NextShot end
check(gun.Overheated and gun.Heat==1,'Sustained fire overheats')
check(not F.ready(gun,heat,t),'Overheat blocks fire')
local value=gun.Heat;F.cancel(gun,heat,t)
check(gun.Overheated and gun.Heat<=value and gun.Heat>.9,'Stow preserves heat')
F.update(gun,heat,t+.2);check(gun.Overheated,'Short delay cannot bypass recovery')
F.update(gun,heat,t+4);check(not gun.Overheated and gun.Heat==0,'Passive recovery')
local state=I.new();state.Slots[1]=gun;state.Ammo.Energy=20
check(I.reload(state,heat)==0 and state.Ammo.Energy==20,'Heat feed has no magazine reload')
local charged=C.Weapons.EN_BURST;gun=I.weapon('EN_BURST','charge');t=30;local first=60/charged.RPM
for n=1,40 do
 check(F.ready(gun,charged,t),'Charged shot ready')
 local delay=F.commit(gun,charged,t)
 check(delay>0 and gun.Charge<=1,'Bounded charge and cadence')
 t=gun.NextShot
end
check(gun.Charge==1,'Charge saturates')
check(60/charged.RPM*(1-gun.Charge*charged.Charge.MaxAcceleration)<first,'Charge accelerates rounds')
local old=gun.Charge;F.cancel(gun,charged,t);check(gun.Charge==old,'Switch does not reset charge')
F.update(gun,charged,t+10);check(gun.Charge==0,'Charge decays after idle')
gun=I.weapon('Pistol_G','dual');local hands={}
for n=1,6 do local _,hand=F.commit(gun,C.Weapons.Pistol_G,40+n);hands[n]=hand end
check(table.concat(hands,',')=='Right,Left,Right,Left,Right,Left','Akimbo alternates hands')
check(not C.canAttach('Pistol_G','RedDot'),'Akimbo focuses centrally without single-gun optic')
-- Slow render frames may catch up only against elapsed server-owned cadence.
local rapid=C.Weapons.SMG_F;gun=I.weapon('SMG_F','jitter');local fired=0
for frame=0,15 do
 local now=50+frame/15
 for _=1,3 do if F.ready(gun,rapid,now) then F.commit(gun,rapid,now);fired+=1 end end
end
check(fired>=18 and fired<=20,'Rapid cadence survives 15 FPS without excess rounds')
F.commit(gun,rapid,60);check(gun.NextShot>60,'Idle time cannot bank extra shots')
check(not F.ready(gun,rapid,60),'No immediate post-idle duplicate')
local variants=0
for _,id in C.Order do
 for _,optic in {'Iron','RedDot','Scope2x','Scope4x','Scope6x'} do
  if optic~='Iron' and not C.canAttach(id,optic) then continue end
  local model=assert(V.build(id,optic=='Iron' and {} or {Optic=optic}));variants+=1
  local root=model.PrimaryPart
  for _,name in {'GripPoint','SupportPoint','MuzzleMount','OpticMount','GripMount','AimPoint'} do check(root:FindFirstChild(name)~=nil,id..' '..name) end
  local markers=H.markers(root,H.Scale)
  check(markers.HipLead>=0 and markers.HipLead<3,id..' bounded camera stock clearance')
  for _,angle in {0,30,65} do
   local camera=CFrame.new(0,200,0)*CFrame.Angles(-math.rad(angle),0,0)
   local frame=H.frame(camera,markers,1)
   local sight=camera:PointToObjectSpace((frame*markers.Aim).Position)
   check(Vector2.new(sight.X,sight.Y).Magnitude<1e-4,id..' focus centre '..optic)
  end
  if C.Weapons[id].Dual then
   check(root.LeftGripPoint~=nil and markers.LeftMuzzle~=nil,'Both akimbo contacts/muzzles')
   check(model:FindFirstChild('AkimboLeft')~=nil,'Two visible pistols')
  end
  model:Destroy()
 end
end
check(C.Weapons.SG_PUMP.Pellets*C.Weapons.SG_PUMP.Damage==72,'Pump damage bound')
check(C.Weapons.SG_AUTO.Pellets*C.Weapons.SG_AUTO.Damage==48,'Auto shotgun damage bound')
return {passed=checks,weapons=#C.Order,variants=variants,ammoTypes=4}

-- Play-only: a normal Script shares the running weapon service module cache.
local Players=game:GetService('Players')
local f=game.ReplicatedStorage.HeroWeapons
local C=require(f.WeaponConfig);local I=require(f.WeaponInventory);local S=require(game.ServerScriptService.HeroWeaponService)
local player=Players:GetPlayers()[1];assert(player and player.Character,'Player required')
local c=player.Character;local root=c.HumanoidRootPart;local original=c:GetPivot();local anchored=root.Anchored
local checks=0;local rows={};local created={}
local function check(v,message)assert(v,message);checks+=1 end
local function waitShot(gun)task.wait(math.max(0,(gun.NextShot or 0)-os.clock())+.025)end
local state=S.States[player];assert(state,'Live service must be running')
local savedInventory=state.Inventory
local function equip(id)
 state.ReloadToken+=1;state.Reloading=nil;state.ReloadEnds=nil;state.Holstered=false;state.SwitchUntil=0
 state.Inventory=I.new();local gun=I.weapon(id,'refresh-'..id)
 state.Inventory.Slots[1]=gun;gun.Magazine=S.Definitions[id].Magazine
 for kind in C.Ammo do state.Inventory.Ammo[kind]=80 end
 S.Held(player);state.Aiming=true;state.AimStarted=os.clock()-2
 return gun,S.Definitions[id]
end
local function data(direction)
 return {Uid=I.active(state.Inventory).Uid,Origin=c.Head.Position,Direction=direction or Vector3.new(0,0,-1),Aiming=true,AimBlend=1}
end
local output=Instance.new('StringValue');output.Name='WeaponRefreshServiceResults';output.Parent=game.ServerStorage
local ok,result=xpcall(function()
 root.Anchored=true;c:PivotTo(CFrame.new(0,200,0));task.wait(.2)
 local target=Instance.new('Model');target.Name='RefreshDamageTarget';target:SetAttribute('WeaponTarget',true)
 local body=Instance.new('Part');body.Name='Torso';body.Size=Vector3.new(80,80,1);body.CFrame=CFrame.new(0,200,-35);body.Anchored=true;body.CanCollide=false;body.Parent=target
 local h=Instance.new('Humanoid');h.RequiresNeck=false;h.BreakJointsOnDeath=false;h.MaxHealth=100000;h.Health=100000;h.Parent=target;target.Parent=workspace;table.insert(created,target)
 for _,id in C.Order do
  local gun,def=equip(id);local ammo=def.UsesReserve and state.Inventory.Ammo[def.Ammo] or gun.Magazine
  local before=h.Health;local fired,damage,shot=S.Fire(player,data())
  check(fired,'Live fire '..id)
  check(math.abs(damage-def.Damage*(def.Pellets or 1))<.01,'Per-projectile damage '..id)
  check(math.abs(before-h.Health-damage)<.02,'Actual Humanoid damage '..id)
  check((def.UsesReserve and state.Inventory.Ammo[def.Ammo] or gun.Magazine)==ammo-1,'One ammunition cost '..id)
  check(not S.Fire(player,data()),'Cadence spam rejected '..id)
  if def.Pellets then check(#shot.Pellets==def.Pellets,'Server pellet count '..id) end
  check(not S.Fire(player,{Uid=gun.Uid,Origin=Vector3.new(0/0,0,0),Direction=Vector3.new(0,0,-1)}),'NaN rejected '..id)
  check(not S.Fire(player,{Uid=gun.Uid,Origin=c.Head.Position+Vector3.new(50,0,0),Direction=Vector3.new(0,0,-1)}),'Forged origin rejected '..id)
  table.insert(rows,{id=id,damage=damage,pellets=def.Pellets or 1})
 end
 local gun,def=equip('AR_P');local total=0;local ammo=gun.Magazine
 for n=1,3 do
  if n>1 then waitShot(gun) end
  local fired,damage=S.Fire(player,data(n==2 and Vector3.xAxis or nil));check(fired,'Burst round '..n);total+=damage
 end
 check(total==def.Damage*2,'Missed burst round contributes zero damage')
 check(gun.Magazine==ammo-3,'Burst costs three separate rounds')
 check(gun.BurstIndex==0 and gun.NextShot-os.clock()>.20,'Burst recovery enforced')
 waitShot(gun);S.Fire(player,data());local remaining=gun.Magazine
 state.SwitchUntil=0;S.Handle(player,'Stow');task.wait(.4)
 check(gun.Magazine==remaining and gun.BurstIndex==0,'Stow cancels without delayed burst shots')
 check(not S.Fire(player,data()),'Stowed gun cannot fire')
 gun,def=equip('Pistol_G')
 local fired,_,shot=S.Fire(player,data());check(fired and shot.Hand=='Right','First akimbo hand')
 waitShot(gun)
 local wall=Instance.new('Part');wall.Name='LeftBarrelCover';wall.Size=Vector3.new(.04,8,4);wall.CFrame=CFrame.new(c.Head.Position+Vector3.new(-.15,0,-.75));wall.Anchored=true;wall.Parent=workspace;table.insert(created,wall)
 local before=h.Health;local accepted,damage,left=S.Fire(player,data())
 check(accepted and left.Hand=='Left','Second akimbo hand')
 check(left.Blocked and damage==0 and h.Health==before,'Left barrel independently blocked by cover')
 wall:Destroy()
 gun,def=equip('EN_HEAT');local reserve=state.Inventory.Ammo.Energy
 for n=1,10 do if n>1 then waitShot(gun) end;check(S.Fire(player,data()),'Heat round '..n) end
 check(gun.Overheated and state.Inventory.Ammo.Energy==reserve-10,'Heat feed consumes reserve and locks')
 waitShot(gun);check(not S.Fire(player,data()),'Live overheat rejects fire')
 state.SwitchUntil=0;S.Handle(player,'Stow');check(gun.Overheated and gun.Heat>.9,'Stow preserves overheat')
 task.wait(2.5);S.Handle(player,'Sync');check(not gun.Overheated and gun.Heat<=def.Heat.Unlock,'Stowed gun cools with elapsed time')
 state.SwitchUntil=0;S.Handle(player,'Switch',1);check(not S.Reload(player),'Heat feed rejects magazine reload')
 gun,def=equip('EN_BURST');local first=60/def.RPM
 for n=1,12 do if n>1 then waitShot(gun) end;check(S.Fire(player,data()),'Accelerating burst round '..n) end
 check(gun.Charge>.5 and gun.Charge<=1,'Live burst charge accumulates')
 check(60/def.RPM*(1-gun.Charge*def.Charge.MaxAcceleration)<first,'Live charge speeds cadence')
 local charge=gun.Charge;state.SwitchUntil=0;S.Handle(player,'Stow');check(gun.Charge==charge,'Stow does not reset charge')
 gun,def=equip('SG_AUTO');gun.Magazine=0;local reserveBefore=state.Inventory.Ammo.Shells
 check(S.Reload(player),'Shell reload starts');state.SwitchUntil=0;S.Handle(player,'Stow');task.wait(def.Reload+.1)
 check(gun.Magazine==0 and state.Inventory.Ammo.Shells==reserveBefore,'Cancelled reload cannot mint shells')
 gun,def=equip('SG_PUMP');gun.Magazine=def.Magazine-1
 local shellsBefore=state.Inventory.Ammo.Shells
 check(S.Reload(player),'Partial pump feed starts')
 check(math.abs(state.ReloadDuration-(def.ReloadStart+def.ShellInsert+def.ReloadFinish))<1e-6,'Partial pump reload duration')
 task.wait(state.ReloadDuration+.1)
 check(gun.Magazine==def.Magazine and state.Inventory.Ammo.Shells==shellsBefore-1,'One shell charged for partial pump feed')
 state.Inventory.Ammo.Shells=C.Ammo.Shells.Cap-6
 local pickup=Instance.new('Model');pickup.Name='RefreshShellPickup';local p=Instance.new('Part');p.Size=Vector3.one*.3;p.Anchored=true;p.CanCollide=false;p.CanQuery=false;p.CFrame=CFrame.new(root.Position+Vector3.new(0,-1,-2));p.Parent=pickup;pickup.PrimaryPart=p
 pickup:SetAttribute('LootKind','Ammo');pickup:SetAttribute('LootItem','Shells');pickup:SetAttribute('Amount',16);pickup.Parent=workspace.WeaponLoot;S.Register(pickup);table.insert(created,pickup)
 state.LastPickup=0;check(S.Collect(player,pickup),'Shell loot accepted')
 check(state.Inventory.Ammo.Shells==C.Ammo.Shells.Cap and pickup:GetAttribute('Amount')==10,'Partial shell pickup retains remainder')
 return {passed=checks,weapons=rows}
end,debug.traceback)
for _,v in created do v:Destroy() end
state.ReloadToken+=1;state.Reloading=nil;state.ReloadEnds=nil;state.Inventory=savedInventory;state.Holstered=false;state.SwitchUntil=0
c:PivotTo(original);root.Anchored=anchored;S.Held(player);S.Send(player)
output.Value=game:GetService('HttpService'):JSONEncode({ok=ok,result=result})

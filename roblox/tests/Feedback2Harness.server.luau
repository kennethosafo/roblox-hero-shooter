-- Play-only integration harness. Never installed in the saved place.
local S=require(game.ServerScriptService.HeroWeaponService)
local F=game.ReplicatedStorage.HeroWeapons
local I=require(F.WeaponInventory);local C=require(F.WeaponConfig)
local p=game.Players:GetPlayers()[1]
local fn=Instance.new('BindableFunction');fn.Name='Feedback2Harness';fn.Parent=game.ServerStorage
local original=S.Fire;local lastFire
S.Fire=function(player,data)
 local results=table.pack(original(player,data));local c=player.Character
 lastFire={Success=results[1],Reason=tostring(results[2]),OriginDelta=c and typeof(data.Origin)=='Vector3' and tostring(data.Origin-c.Head.Position) or ''}
 return table.unpack(results,1,results.n)
end
fn.OnInvoke=function(action,data)
 local s=S.States[p];local c=p.Character
 if action=='Equip' then
  s.Holstered=false;s.Inventory.Active=1;s.Reloading=nil;s.ReloadToken+=1
  local gun=I.weapon(data.Id,'Feedback2_'..data.Id);gun.Magazine=data.Magazine or C.Weapons[data.Id].Magazine
  if data.Optic then assert(C.canAttach(data.Id,data.Optic),'incompatible test optic');gun.Attachments.Optic=data.Optic end
  if data.Grip then gun.Attachments.Grip='Grip' end
  s.Inventory.Slots={gun,I.weapon('SMG_G','Feedback2_second')};s.Inventory.Slots[2].Magazine=28
  s.Inventory.Ammo={Light=200,Heavy=200,Energy=200};s.SwitchUntil=0;S.Held(p);S.Send(p)
 elseif action=='Status' then
  local g=I.active(s.Inventory);return {Holstered=s.Holstered==true,Active=s.Inventory.Active,Id=g and g.Id,Magazine=g and g.Magazine,Reloading=s.Reloading~=nil,Held=c:FindFirstChild('EquippedWeapon')~=nil,Speed=c.Humanoid.WalkSpeed,Velocity=Vector3.new(c.HumanoidRootPart.AssemblyLinearVelocity.X,0,c.HumanoidRootPart.AssemblyLinearVelocity.Z).Magnitude,Movement=c:GetAttribute('MovementState'),Ammo=s.Inventory.Ammo,LastFire=lastFire}
 elseif action=='Warp' then
  local r=c.HumanoidRootPart;r.Anchored=true;c:PivotTo(CFrame.new(60,4,60));task.wait(.25);r.Anchored=false;r.AssemblyLinearVelocity=Vector3.zero
 elseif action=='ValidateStowed' then
  local gun=I.active(s.Inventory);local mag=gun.Magazine
  local fired=S.Fire(p,{Uid=gun.Uid,Origin=c.Head.Position,Direction=Vector3.new(0,0,-1)})
  return {FireRejected=not fired,ReloadRejected=not S.Reload(p),MagazineUnchanged=gun.Magazine==mag}
 elseif action=='Reload' then return S.Reload(p)
 elseif action=='SetMagazine' then I.active(s.Inventory).Magazine=data;S.Send(p)
 end
 return true
end

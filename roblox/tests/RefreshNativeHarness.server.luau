-- Play-only native input fixture. Never install in the saved Edit DataModel.
local f=game.ReplicatedStorage
local S=require(game.ServerScriptService.HeroWeaponService)
local C=require(f.HeroWeapons.WeaponConfig);local I=require(f.HeroWeapons.WeaponInventory)
local J=game:GetService('HttpService');local player=game.Players:GetPlayers()[1]
local accepted={};local original=S.Fire
local command=Instance.new('StringValue');command.Name='WeaponRefreshReviewCommand';command.Parent=f
local trace=Instance.new('StringValue');trace.Name='WeaponRefreshNativeTrace';trace.Parent=f
local ack=Instance.new('StringValue');ack.Name='WeaponRefreshReviewAck';ack.Parent=f
S.Fire=function(p,data)
 local ok,damage,shot=original(p,data)
 if p==player then
  local state=S.States[p];local gun=I.active(state.Inventory)
  table.insert(accepted,{time=os.clock(),accepted=ok,damage=type(damage)=='number' and damage or nil,reason=type(damage)=='string' and damage or nil,hand=shot and shot.Hand,id=gun and gun.Id,heat=gun and gun.Heat,charge=gun and gun.Charge,magazine=gun and gun.Magazine})
  trace.Value=J:JSONEncode(accepted)
 end
 return ok,damage,shot
end
command.Changed:Connect(function(value)
 local d=J:JSONDecode(value);local s=S.States[player]
 s.ReloadToken+=1;s.Reloading=nil;s.ReloadEnds=nil;s.Holstered=false;s.SwitchUntil=0;s.Inventory=I.new()
 local gun=I.weapon(d.id,'native-'..d.id..'-'..tostring(d.sequence));gun.Magazine=d.magazine or C.Weapons[d.id].Magazine
 if d.optic then gun.Attachments.Optic=d.optic end
 s.Inventory.Slots[1]=gun;s.Inventory.Slots[2]=I.weapon('AR_O','secondary')
 for kind,def in C.Ammo do s.Inventory.Ammo[kind]=math.min(120,def.Cap) end
 accepted={};S.Held(player);S.Send(player);trace.Value='[]'
 ack.Value=J:JSONEncode({id=d.id,magazine=gun.Magazine,reserve=s.Inventory.Ammo[C.Weapons[d.id].Ammo],sequence=d.sequence})
end)

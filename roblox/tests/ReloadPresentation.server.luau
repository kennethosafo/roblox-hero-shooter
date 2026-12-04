-- Play-only driver: two real, completed reloads per weapon; no transform resetting
-- by the test itself. Tests the live controllers' automatic recovery.
local S=require(game.ServerScriptService.HeroWeaponService);local F=game.ReplicatedStorage.HeroWeapons
local C=require(F.WeaponConfig);local I=require(F.WeaponInventory)
local p=game.Players:GetPlayers()[1];local s=S.States[p];local remote=F:WaitForChild('ReloadPresentationQA')
local ack={};remote.OnServerEvent:Connect(function(player,uid,action,cycle,err)if player==p then ack[uid..action..tostring(cycle)]=err or true end end)
local function waitAck(uid,action,cycle)
 local key=uid..action..tostring(cycle);remote:FireClient(p,action,uid,cycle)
 local start=os.clock();repeat task.wait(.04) until ack[key] or os.clock()-start>12
 assert(ack[key]==true,'Reload observer: '..tostring(ack[key]))
end
local result=Instance.new('StringValue');result.Name='ReloadDriverResults';result.Parent=game.ServerStorage
local completed=0
local ok,err=pcall(function()
 local order=script:GetAttribute('Targeted') and {'AR_M','AR_P','SR_A'} or C.Order
 for _,id in order do
  local gun=I.weapon(id,'ReloadQA_'..id);gun.Magazine=1
  s.Holstered=false;s.Inventory.Slots={gun,false};s.Inventory.Active=1;s.Inventory.Ammo={Light=300,Heavy=300,Energy=300};s.SwitchUntil=0
  S.Held(p);S.Send(p);waitAck(gun.Uid,'Capture',0)
  for cycle=1,2 do
   gun.Magazine=1;S.Send(p);assert(S.Reload(p),'Actual reload start '..id)
   local started=os.clock();repeat task.wait(.04) until not s.Reloading or os.clock()-started>8
   assert(not s.Reloading and gun.Magazine==S.Definitions[id].Magazine,'Actual reload finish '..id)
   waitAck(gun.Uid,'Check',cycle);completed+=1
  end
 end
end)
result.Value=game.HttpService:JSONEncode({success=ok,completed=completed,error=ok and '' or tostring(err)})

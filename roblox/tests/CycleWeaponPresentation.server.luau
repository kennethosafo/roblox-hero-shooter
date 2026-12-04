-- Playtest-only driver. Never runs in saved/live gameplay.
local p=game.Players:GetPlayers()[1]
local F=game.ReplicatedStorage.HeroWeapons
local C=require(F.WeaponConfig);local I=require(F.WeaponInventory);local S=require(game.ServerScriptService.HeroWeaponService)
local state=S.States[p];local n=0
local ack=F:WaitForChild("PresentationAck");local received={}
ack.OnServerEvent:Connect(function(player,uid)if player==p and type(uid)=="string" then received[uid]=true end end)
for _,id in C.Order do
 for _,optic in {'Iron','RedDot','Scope2x','Scope4x','Scope6x'} do
  if optic~='Iron' and not C.canAttach(id,optic) then continue end
  n+=1;local gun=I.weapon(id,'MountCheck_'..n);gun.Magazine=C.Weapons[id].Magazine
  if optic~='Iron' then gun.Attachments.Optic=optic end
  if optic=='RedDot' or optic=='Scope4x' then gun.Attachments.Muzzle='Suppressor' elseif optic=='Scope2x' then gun.Attachments.Muzzle='Brake' end
  if optic~='Iron' and C.canAttach(id,'Grip') then gun.Attachments.Grip='Grip' end
  state.Inventory.Slots={gun,false};state.Inventory.Active=1;state.Inventory.Ammo={Light=200,Heavy=200,Energy=200};state.Reloading=nil;state.SwitchUntil=0
  S.Held(p);S.Send(p)
  local start=os.clock()
  repeat task.wait(.04) until received[gun.Uid] or os.clock()-start>14
  assert(received[gun.Uid],"Presentation observer timed out; refocus Studio and rerun")
 end
end
local done=Instance.new('IntValue');done.Name='WeaponPresentationComplete';done.Value=n;done.Parent=game.ServerStorage

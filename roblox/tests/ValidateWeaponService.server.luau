-- Playtest-only integration harness, inserted as a normal Server Script so it shares
-- the live server's module cache. Never installed in the saved place.
local Players=game:GetService('Players')
local S=require(game.ServerScriptService.HeroWeaponService)
local F=game.ReplicatedStorage.HeroWeapons
local C=require(F.WeaponConfig);local I=require(F.WeaponInventory)
local player=Players:GetPlayers()[1];local c=player.Character;local root=c.HumanoidRootPart
local original=c:GetPivot();local checks=0;local tested={};local created={}
local function check(value,label)assert(value,label);checks+=1 end
local function fixture(kind,item,position)
 local model
 if kind=='Weapon' then model=F.Models[item]:Clone()
 elseif kind=='Attachment' then model=F.AttachmentModels[item..'_Rifle']:Clone()
 else model=Instance.new('Model') end
 model.Name='Test_'..kind..'_'..item
 if not model.PrimaryPart then local p=Instance.new('Part');p.Size=Vector3.one;p.Anchored=true;p.Transparency=1;p.CanQuery=false;p.CanCollide=false;p.Parent=model;model.PrimaryPart=p end
 model:SetAttribute('LootKind',kind);model:SetAttribute('LootItem',item);model:SetAttribute('Amount',60);model:PivotTo(CFrame.new(position));model.Parent=workspace.WeaponLoot;S.Register(model);table.insert(created,model);return model
end
local results=Instance.new('StringValue');results.Name='WeaponIntegrationResults';results.Parent=game.ServerStorage
local ok,err=pcall(function()
 root.Anchored=true;c:PivotTo(CFrame.new(-48,4.5,4));task.wait(.2)
 local state=S.States[player];state.Inventory=I.new();S.Held(player);S.Send(player)
 -- Reject remote/through-wall pickups without consuming shared objects.
 local distant=fixture('Weapon','AR_L',Vector3.new(-48,1.5,-30))
 check(not S.Collect(player,distant),'Distant pickup rejected');check(S.Loot[distant]~=nil,'Rejected pickup persists')
 local blocked=fixture('Weapon','AR_M',Vector3.new(-48,2,0))
 local wall=Instance.new('Part');wall.Size=Vector3.new(12,10,.5);wall.CFrame=CFrame.new(-48,5,2);wall.Anchored=true;wall.Parent=workspace;table.insert(created,wall)
 check(not S.Collect(player,blocked),'Through-wall pickup rejected');wall:Destroy()
 -- Damage target large enough that the server-generated spread always hits its body.
 local target=Instance.new('Model');target.Name='WeaponTestOnlyTarget';target:SetAttribute('WeaponTarget',true)
 local body=Instance.new('Part');body.Name='Torso';body.Size=Vector3.new(10,10,1);body.CFrame=CFrame.new(-48,5,-20);body.Anchored=true;body.CanCollide=false;body.Parent=target
 local h=Instance.new('Humanoid');h.RequiresNeck=false;h.BreakJointsOnDeath=false;h.MaxHealth=100000;h.Health=100000;h.Parent=target;target.Parent=workspace;table.insert(created,target)
 blocked:Destroy();distant:Destroy()
 for _,id in C.Order do
  task.wait(.16)
  local item=fixture('Weapon',id,Vector3.new(-48,1.5,0));local accepted=S.Collect(player,item)
  check(accepted,'Loot '..id);check(not S.Loot[item],'Claim consumed '..id)
  check(not S.Collect(player,item),'Duplicate claim rejected '..id)
  local gun=I.active(state.Inventory);check(gun.Id==id,'Correct selected gun')
  check(#state.Inventory.Slots==2 and state.Inventory.Slots[3]==nil,'At most two slots')
  state.Inventory.Ammo[C.Weapons[id].Ammo]=100;check(I.reload(state.Inventory,S.Definitions[id])>0,'Shared ammo reload '..id)
  state.SwitchUntil=0
  local head=c.Head.Position;local data={Uid=gun.Uid,Origin=head,Direction=(body.Position-head).Unit,Aiming=true}
  local before=h.Health;local ammo=gun.Magazine
  local fired,damage=S.Fire(player,data)
  check(fired and damage==S.Definitions[id].Damage,'Distinct body damage '..id)
  check(math.abs(before-h.Health-damage)<.01,'Server applied damage '..id)
  check(gun.Magazine==ammo-1,'Server spent magazine '..id)
  check(not S.Fire(player,data),'Cadence spam rejected '..id)
  check(not S.Fire(player,{Uid=gun.Uid,Origin=Vector3.new(0/0,0,0),Direction=data.Direction}),'NaN origin rejected')
  check(not S.Fire(player,{Uid=gun.Uid,Origin=head+Vector3.new(50,0,0),Direction=data.Direction}),'Forged origin rejected')
  table.insert(tested,{id=id,damage=damage,ammo=C.Weapons[id].Ammo})
 end
 local close=I.weapon('Pistol_F','CloseOpticTest');state.Inventory.Slots[state.Inventory.Active]=close;S.Held(player)
 task.wait(.16);local wrong=fixture('Attachment','Scope2x',Vector3.new(-48,1.5,0));check(not S.Collect(player,wrong),'Server rejects 2x on 1x-only pistol');check(S.Loot[wrong]~=nil,'Rejected optic remains loot')
 local sniper=I.weapon('SR_A','SniperOpticTest');state.Inventory.Slots[state.Inventory.Active]=sniper;S.Held(player)
 task.wait(.16);local long=fixture('Attachment','Scope6x',Vector3.new(-48,1.5,0));check(S.Collect(player,long),'Server equips sniper scope on sniper');check(sniper.Attachments.Optic=='Scope6x','Sniper scope selected')
 local selected=I.weapon('AR_N','AttachmentTest');selected.Magazine=22;state.Inventory.Slots[state.Inventory.Active]=selected;S.Held(player)
 -- Attachment compatibility, swap/drop and exactly-once consumption.
 task.wait(.16);local optic=fixture('Attachment','RedDot',Vector3.new(-48,1.5,0));check(S.Collect(player,optic),'Pistol optic loot')
 local gun=I.active(state.Inventory);check(gun.Attachments.Optic=='RedDot','Optic equipped')
 task.wait(.16);local grip=fixture('Attachment','Grip',Vector3.new(-48,1.5,0));check(S.Collect(player,grip),'Precision rifle grip compatibility')
 task.wait(.16);local optic2=fixture('Attachment','Scope2x',Vector3.new(-48,1.5,0));check(S.Collect(player,optic2),'Optic replaced');check(gun.Attachments.Optic=='Scope2x','New optic selected')
 local dropped=false;for _,record in S.Loot do if record.Kind=='Attachment' and record.Item=='RedDot' then dropped=true end end;check(dropped,'Previous attachment dropped')
 -- Reload is delayed, cancellable, and cannot mint ammo by switching.
 gun.Magazine=0;state.Inventory.Ammo[C.Weapons[gun.Id].Ammo]=60
 check(S.Reload(player),'Reload starts');check(gun.Magazine==0,'Reload is not immediate')
 local other=state.Inventory.Active==1 and 2 or 1;state.SwitchUntil=0;S.Handle(player,'Switch',other)
 task.wait(C.Weapons[gun.Id].Reload+.2);check(gun.Magazine==0,'Switch cancels reload');check(state.Inventory.Ammo[C.Weapons[gun.Id].Ammo]==60,'Cancelled reload spent no reserve')
 state.SwitchUntil=0;S.Handle(player,'Switch',other==1 and 2 or 1);task.wait(.35)
 check(S.Reload(player),'Reload restarted');task.wait(C.Weapons[gun.Id].Reload+.2)
 check(gun.Magazine==C.Weapons[gun.Id].Magazine,'Reload completes');check(state.Inventory.Ammo[C.Weapons[gun.Id].Ammo]==60-gun.Magazine,'Reload conserves ammo')
 -- Occlusion: a wall stops hit damage even when the client aims at the target.
 local cover=Instance.new('Part');cover.Size=Vector3.new(12,12,.5);cover.CFrame=CFrame.new(-48,5,-10);cover.Anchored=true;cover.Parent=workspace;table.insert(created,cover)
 local before=h.Health;gun.NextShot=0
 check(S.Fire(player,{Uid=gun.Uid,Origin=c.Head.Position,Direction=(body.Position-c.Head.Position).Unit,Aiming=true}),'Shot at cover accepted')
 check(h.Health==before,'No damage through wall');cover:Destroy()
 results.Value=game:GetService('HttpService'):JSONEncode({passed=checks,weapons=tested,success=true})
end)
for _,item in created do if item.Parent then item:Destroy() end end
root.Anchored=false;c:PivotTo(original);root.AssemblyLinearVelocity=Vector3.zero;pcall(function()root:SetNetworkOwner(player)end)
if not ok then results.Value=game:GetService('HttpService'):JSONEncode({success=false,passed=checks,error=tostring(err)}) end
S.Send(player)

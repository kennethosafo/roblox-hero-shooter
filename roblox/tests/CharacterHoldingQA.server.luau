local p=game.Players:GetPlayers()[1];local c=p.Character;local S=require(game.ServerScriptService.HeroWeaponService);local I=require(game.ReplicatedStorage.HeroWeapons.WeaponInventory);local C=require(game.ReplicatedStorage.HeroWeapons.WeaponConfig);local V=require(game.ServerScriptService.HeroSurvivalService);local s=S.States[p]
c.HumanoidRootPart.Anchored=true
for _,id in C.Order do
 V.cancel(p,s);c:SetAttribute('FragEquipped',nil);s.Inventory.Slots[1]=I.weapon(id,'holding_'..id);s.Inventory.Active=1;s.Holstered=false;S.Held(p);S.Send(p)
 task.wait(.25);c:SetAttribute('HoldingQAState',id);task.wait(.45);c:SetAttribute('HoldingQAState',nil)
end
for _,id in {'FragGrenade','ShieldCell','ShieldBattery','HealthPack','MedKit'}do
 V.cancel(p,s);c:SetAttribute('FragEquipped',nil);s.Holstered=true;S.Held(p)
 if id=='FragGrenade' then c:SetAttribute('FragEquipped',true)else c:SetAttribute('UsingSupply',id);c:SetAttribute('SupplyEnds',workspace:GetServerTimeNow()+30)end
 task.wait(.25);c:SetAttribute('HoldingQAState',id);task.wait(.45);c:SetAttribute('HoldingQAState',nil)
end
V.cancel(p,s);c:SetAttribute('FragEquipped',nil);s.Holstered=false;S.Held(p);S.Send(p)

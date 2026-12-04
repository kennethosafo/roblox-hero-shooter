local S=require(game.ServerScriptService.HeroWeaponService);local G=require(game.ServerScriptService.HeroFragGrenadeService);local I=require(game.ReplicatedStorage.HeroWeapons.WeaponInventory)
local p=game.Players:GetPlayers()[1];local s=S.States[p];local c=p.Character;local n=0;local function check(v,msg)assert(v,msg);n+=1 end
local fixtures=Instance.new('Folder');fixtures.Name='FragQAFixtures';fixtures.Parent=workspace
local function target(name,pos)
 local m=Instance.new('Model');m.Name=name;local r=Instance.new('Part');r.Name='HumanoidRootPart';r.Anchored=true;r.Size=Vector3.new(2,2,2);r.Position=pos;r.Parent=m;local h=Instance.new('Humanoid');h.RequiresNeck=false;h.Parent=m;m.Parent=fixtures;return h
end
local ok,err=xpcall(function()
 local inv=I.new();check(I.addItem(inv,'FragGrenade'),'Frag stores');check(I.packUsed(inv)==1,'One slot');check(I.addItem(inv,'FragGrenade') and I.packUsed(inv)==1,'Two stack');check(I.addItem(inv,'FragGrenade') and I.packUsed(inv)==2,'Third stack')
 if c:GetAttribute('FragEquipped') then G.handle(p,'EquipFrag',nil,s,S)end;s.Inventory.Items.FragGrenade=3;S.Send(p)
 local pickup=require(game.ReplicatedStorage.HeroWeapons.SupplyVisual).build('FragGrenade');pickup:SetAttribute('LootItem','FragGrenade');pickup:PivotTo(CFrame.new(c.Head.Position+c.HumanoidRootPart.CFrame.LookVector*2));pickup.Parent=workspace.WeaponLoot;S.Register(pickup,{Kind='Supply',Item='FragGrenade'});check(S.Collect(p,pickup) and s.Inventory.Items.FragGrenade==4,'Frag pickup adds to pack');s.Inventory.Items.FragGrenade=3
 check(not G.handle(p,'ThrowFrag',{Direction=Vector3.new(0,0,-1)},s,S),'Must equip')
 check(G.handle(p,'EquipFrag',nil,s,S) and c:GetAttribute('FragEquipped') and s.Holstered,'Equip stows gun')
 check(not G.handle(p,'ThrowFrag',{Direction=Vector3.zero},s,S),'Zero direction rejected')
 check(not G.handle(p,'ThrowFrag',{Direction=Vector3.new(0/0,0,0)},s,S),'NaN rejected')
 check(G.handle(p,'EquipFrag',nil,s,S) and not c:GetAttribute('FragEquipped'),'Toggle cancels')
 G.handle(p,'EquipFrag',nil,s,S);check(G.handle(p,'ThrowFrag',{Direction=Vector3.new(0,.4,-.916515).Unit},s,S),'Throw valid');check(s.Inventory.Items.FragGrenade==2 and not c:GetAttribute('FragEquipped'),'Consumes exactly one')
 local m=workspace:FindFirstChild('ThrownFrag');check(m~=nil,'Projectile exists');local initial=m:GetPivot().Position;task.wait(.25);check((m:GetPivot().Position-initial).Magnitude>1,'Projectile moves');task.wait(3);check(not m.Parent,'Fuse removes projectile')
 local pos=Vector3.new(-200,5,-200);local near=target('Near',pos+Vector3.new(3,0,0));local far=target('Far',pos+Vector3.new(0,0,-14));local outside=target('Outside',pos+Vector3.new(22,0,0));local cover=target('Cover',pos+Vector3.new(0,0,10))
 local wall=Instance.new('Part');wall.Anchored=true;wall.Size=Vector3.new(8,10,1);wall.Position=pos+Vector3.new(0,0,5);wall.Parent=fixtures
 G.blast(pos,p,workspace:FindFirstChild('ThrownFrag'));check(near.Health<far.Health and far.Health<100,'Blast falloff');check(outside.Health==100,'Outside radius safe');check(cover.Health==100,'Cover blocks damage')
 local shielded=target('Shielded',pos+Vector3.new(-3,0,0));shielded.Parent:SetAttribute('Shield',50);G.blast(pos,p,nil);check(shielded.Parent:GetAttribute('Shield')==0 and math.abs(shielded.Health-62.5)<.1,'Shield absorbs first')
 local full=I.new();full.Items.ShieldCell=28;full.Items.FragGrenade=2;check(not I.addItem(full,'FragGrenade'),'Full bag rejects new stack')
 s.Inventory.Items.FragGrenade=4;s.Inventory.Items.ShieldCell=2;s.Inventory.Items.HealthPack=2;c:SetAttribute('Shield',10);S.Send(p)
end,debug.traceback)
fixtures:Destroy();local out=Instance.new('StringValue');out.Name='FragQAResult';out.Value=game.HttpService:JSONEncode({ok=ok,passed=n,error=ok and '' or tostring(err)});out.Parent=game.ReplicatedStorage

-- BREAKLINE session director: parties -> queue -> selection -> fixed-spawn TDM.
local S={States={},Matches={},Queue={},Arrivals={},CompletedAdmissions={}}
local P=game:GetService('Players');local H=game:GetService('HttpService');local Teams=game:GetService('Teams')
local F=game.ReplicatedStorage:WaitForChild('HeroPlaytest');local C=require(F.PlaytestConfig)
local Party=require(script.Parent.HeroPartyService);local Bridge=require(script.Parent.HeroMatchmakingBridge)
local WC=require(game.ReplicatedStorage.HeroWeapons.WeaponConfig);local I=require(game.ReplicatedStorage.HeroWeapons.WeaponInventory)
local maps=workspace:WaitForChild('CombatPOIs');local tokens={};local started=false;local mapCursor=0
local function time()return workspace:GetServerTimeNow()end
local function send(p,kind,data)if p.Parent==P then F.Action:FireClient(p,kind,data)end end
local function notice(p,message)send(p,'Notice',message)end
local function phase(p,value) local st=S.States[p];if st then st.Phase=value;p:SetAttribute('SessionPhase',value)end end
local function stats(p)
 local f=p:FindFirstChild('leaderstats')or Instance.new('Folder');f.Name='leaderstats';f.Parent=p
 for _,name in {'Kills','Deaths'}do if not f:FindFirstChild(name)then local v=Instance.new('IntValue');v.Name=name;v.Parent=f end end
 return f
end
local function available(p)local st=S.States[p];return st and st.Phase=='Lobby'end
local function squadRows(p)
 local rows={};for _,v in Party.get(p).Members do local st=S.States[v]
  table.insert(rows,{UserId=v.UserId,Name=v.DisplayName,Username=v.Name,Hero=st and st.Hero or 'Miasma',Locked=st and st.HeroLocked or false,Loadout=st and st.Loadout or 3})
 end;return rows
end
function S.snapshot(p)
 local st=S.States[p];if not st then return nil end
 local party=Party.get(p);local match=st.Match and S.Matches[st.Match]
 local out={Phase=st.Phase,Hero=st.Hero,Loadout=st.Loadout,CustomWeapons=st.CustomWeapons,LoadoutLocked=st.LoadoutLocked,Squad=squadRows(p),Leader=party.Leader.UserId,QueueSince=st.QueueSince,QueueScope=Bridge.Enabled and 'GLOBAL' or 'THIS SERVER',ServerNow=time()}
 if match then
  out.MatchId=match.Id;out.Map=match.Map;out.EndAt=match.EndAt;out.PhaseEnd=match.PhaseEnd;out.Result=match.Result
  out.Scoreboard={};out.Teams={}
  for _,group in match.Groups do local score=0
   for _,member in group.Members do local ms=S.States[member]
    if ms and ms.Match==match.Id then score+=ms.Kills;table.insert(out.Scoreboard,{UserId=member.UserId,Name=member.DisplayName,Kills=ms.Kills,Deaths=ms.Deaths,Hero=ms.Hero,Team=group.Index})end
   end
   table.insert(out.Teams,{Index=group.Index,Kills=score})
  end
  table.sort(out.Scoreboard,function(a,b)if a.Kills==b.Kills then if a.Deaths==b.Deaths then return a.UserId<b.UserId end;return a.Deaths<b.Deaths end;return a.Kills>b.Kills end)
 end
 return out
end
function S.broadcast()for _,p in P:GetPlayers()do send(p,'Session',S.snapshot(p))end end
local function reload(p)task.spawn(function()if p.Parent==P then local ok,err=pcall(function()p:LoadCharacterAsync()end);if not ok then warn('[BREAKLINE respawn] '..tostring(err))end end end)end
local function park(p,c,r)
 c:SetAttribute('BreaklineSpawnReady',false)
 r.Anchored=true;r.AssemblyLinearVelocity=Vector3.zero;c:PivotTo(CFrame.new(p.UserId%64*8,-200,0))
 local ff=Instance.new('ForceField');ff.Name='LobbyProtection';ff.Visible=false;ff.Parent=c
end
function S.equip(p)
 local st=S.States[p];local W=require(script.Parent.HeroWeaponService);W.Send(p);local ws=W.States[p];if not ws then return false end
 ws.Inventory=I.new();ws.Inventory.BackpackTier=3;ws.Holstered=false;ws.Reloading=nil;ws.Using=nil;ws.SwitchUntil=os.clock()+.2
 local chosen=st.CustomWeapons or C.Loadouts[st.Loadout].Weapons
 for index,id in chosen do
  local gun=I.weapon(id,'Match_'..H:GenerateGUID(false));gun.MatchId=st.Match;gun.Magazine=WC.Weapons[id].Magazine
  for _,aid in {'RedDot','Scope2x','Scope6x','Suppressor','Brake','Grip'}do if WC.canAttach(id,aid)then gun.Attachments[WC.Attachments[aid].Slot]=aid end end
  ws.Inventory.Slots[index]=gun;ws.Inventory.Ammo[WC.Weapons[id].Ammo]=math.min(WC.Ammo[WC.Weapons[id].Ammo].Cap,WC.Ammo[WC.Weapons[id].Ammo].Pickup*4)
 end
 ws.Inventory.Active=1;ws.Inventory.Items={ShieldCell=4,ShieldBattery=2,HealthPack=4,MedKit=1,FragGrenade=2}
 local c=p.Character;if c then c:SetAttribute('EvoLevel',3);c:SetAttribute('MaxShield',100);c:SetAttribute('Shield',100);c:SetAttribute('EvoDamage',500)end
 W.Held(p);W.Send(p);return true
end
local function spawnPlayer(p,c,r)
 local st=S.States[p];local match=st and st.Match and S.Matches[st.Match];if not match or match.Phase~='Match'then park(p,c,r);return end
 local frame=st.SpawnSlots[st.MemberIndex or 1]
 r.Anchored=false;c:PivotTo(frame);c:SetAttribute('PlaytestSpawnFacing',frame.LookVector);r.AssemblyLinearVelocity=Vector3.zero
 local ff=Instance.new('ForceField');ff.Name='PlaytestSpawnProtection';ff.Visible=true;ff.Parent=c;game.Debris:AddItem(ff,C.SpawnProtection)
 S.equip(p);c:SetAttribute('BreaklineSpawnReady',true)
end
local function character(p,c)
 tokens[p]=(tokens[p]or 0)+1;local token=tokens[p]
 local h=c:WaitForChild('Humanoid',10);local r=c:WaitForChild('HumanoidRootPart',10);if not h or not r then return end
 r.Anchored=true;c:SetAttribute('BreaklineSpawnReady',false)
 local initial=S.States[p]
 if initial and initial.Phase=='Match'and initial.SpawnSlots then c:PivotTo(initial.SpawnSlots[initial.MemberIndex or 1])end
 h.Died:Once(function()
  local st=S.States[p];local m=st and st.Match and S.Matches[st.Match]
  if p.Character~=c or not m or m.Phase~='Match'or time()>=m.EndAt then return end
  st.Deaths+=1;stats(p).Deaths.Value=st.Deaths
  local uid=c:GetAttribute('LastAttackerUserId');local killer=uid and P:GetPlayerByUserId(uid);local ks=killer and S.States[killer]
  if ks and killer~=p and ks.Match==st.Match and ks.Group~=st.Group and time()-(c:GetAttribute('LastCombatDamageAt')or 0)<=12 then
   ks.Kills+=1;ks.LastKillAt=time();stats(killer).Kills.Value=ks.Kills
   for _,v in m.Players do send(v,'Elimination',{Killer=killer.DisplayName,Victim=p.DisplayName})end
  end
  S.broadcast()
 end)
 task.wait(.45)
 if p.Character~=c or tokens[p]~=token or h.Health<=0 then return end
 local st=S.States[p]
 if st and st.Phase=='Match'then spawnPlayer(p,c,r)else park(p,c,r)end
end
local function setMatchPhase(m,value,seconds)
 m.Phase=value;m.PhaseEnd=time()+seconds
 for _,p in m.Players do local st=S.States[p];if st and st.Match==m.Id then phase(p,value)end end
 S.broadcast()
end
local function allLocked(m,key)
 local count=0
 for _,p in m.Players do local st=S.States[p];if st and st.Match==m.Id and p.Parent==P then count+=1;if not st[key]then return false end end end
 return count>=2
end
local function waitPhase(m,seconds,key)
 local ends=time()+seconds
 repeat task.wait(.2)until time()>=ends or (key and allLocked(m,key))or not S.Matches[m.Id]
end
function S.finish(m,reason)
 if m.Phase=='Results'then return end
 local rows={};for _,p in m.Players do local st=S.States[p];if st and st.Match==m.Id then table.insert(rows,{UserId=p.UserId,Name=p.DisplayName,Kills=st.Kills,Deaths=st.Deaths,Hero=st.Hero,Team=st.Group})end end
 table.sort(rows,function(a,b)if a.Kills==b.Kills then if a.Deaths==b.Deaths then return a.UserId<b.UserId end;return a.Deaths<b.Deaths end;return a.Kills>b.Kills end)
 local leaders={};local best=rows[1]and rows[1].Kills or 0
 for _,row in rows do if row.Kills==best then table.insert(leaders,row)end end
 m.Result={Winners=leaders,Scoreboard=rows,Draw=#leaders~=1,Reason=reason or 'Time expired',Map=m.Map}
 setMatchPhase(m,'Results',0)
 for _,p in m.Players do
  require(script.Parent.HeroGasAbilityService).cleanup(p)
  require(script.Parent.HeroEchoAbilityService).clear(p)
  require(script.Parent.HeroVanguardAbilityService).cleanup(p)
  require(script.Parent.HeroFragGrenadeService).cleanup(p)
 end
 local loot=workspace:FindFirstChild('WeaponLoot')
 if loot then for _,model in loot:GetChildren()do if model:GetAttribute('BreaklineMatchId')==m.Id then model:Destroy()end end end
 for _,p in m.Players do local st=S.States[p];if st and st.Match==m.Id then local c=p.Character;local r=c and c:FindFirstChild('HumanoidRootPart');if r then park(p,c,r)end end end
end
function S.createMatch(groups,map,id)
 local m={Id=id or H:GenerateGUID(false),Map=map,Groups={},Players={},Phase='Loading'};S.Matches[m.Id]=m
 local markers=maps[map].Spawns:GetChildren();table.sort(markers,function(a,b)return a.Name<b.Name end)
 -- Opposite corners first, then the remaining six shielded spawn bays.
 local order={1,2,3,4,5,6}
 for index,party in groups do
  local team=Instance.new('Team');team.Name='Squad '..index..' / '..m.Id:sub(1,6);team.AutoAssignable=false;team.TeamColor=BrickColor.palette((index*17)%128);team.Parent=Teams
  local group={Index=index,Members=table.clone(party.Members),Team=team};table.insert(m.Groups,group)
  for memberIndex,p in group.Members do local st=S.States[p];if st then
   st.Match=m.Id;st.Group=index;st.MemberIndex=memberIndex;st.Spawn=markers[order[index]].CFrame;st.SpawnSlots={};for slot=1,3 do st.SpawnSlots[slot]=markers[order[index]].SquadSlots['Slot'..slot].CFrame end;st.Kills=0;st.Deaths=0;st.HeroLocked=false;st.LoadoutLocked=false;st.QueueSince=nil
   p.Team=team;p.Neutral=false;p:SetAttribute('MatchId',m.Id);p:SetAttribute('ActivePOI',map);p:SetAttribute('MatchTeam',index)
   stats(p).Kills.Value=0;stats(p).Deaths.Value=0;table.insert(m.Players,p)
  end end
 end
 task.spawn(function()
  setMatchPhase(m,'Loading',C.LoadingSeconds);waitPhase(m,C.LoadingSeconds)
  setMatchPhase(m,'CharacterSelect',C.CharacterSeconds);waitPhase(m,C.CharacterSeconds,'HeroLocked')
  for _,p in m.Players do local st=S.States[p];if st and st.Match==m.Id then p:SetAttribute('SelectedHero',st.Hero)end end
  setMatchPhase(m,'Loadout',C.LoadoutSeconds);waitPhase(m,C.LoadoutSeconds,'LoadoutLocked')
  setMatchPhase(m,'Countdown',C.CountdownSeconds);waitPhase(m,C.CountdownSeconds)
  m.EndAt=time()+C.MatchSeconds;setMatchPhase(m,'Match',C.MatchSeconds)
  for _,p in m.Players do if S.States[p]and S.States[p].Match==m.Id then reload(p)end end
  while time()<m.EndAt and m.Phase=='Match'do
   local aliveGroups={};for _,p in m.Players do local st=S.States[p];if st and st.Match==m.Id and p.Parent==P then aliveGroups[st.Group]=true end end
   local n=0;for _ in aliveGroups do n+=1 end
   if n<C.MinSquads then S.finish(m,'Opponents left the match');break end
   task.wait(.25)
  end
  if m.Phase~='Results'then S.finish(m)end
 end)
 return m
end
local function freeMap()
 for _=1,#C.Order do mapCursor=mapCursor%#C.Order+1;local id=C.Order[mapCursor];local busy=false
  for _,m in S.Matches do if m.Map==id and m.Phase~='Results'then busy=true;break end end
  if not busy then return id end
 end
end
function S.cancel(p)
 local party=Party.get(p);local ok,message=Bridge.cancel(party);if not ok then notice(p,message);return false end
 S.Queue[party.Id]=nil;party.Ticket=nil
 for _,v in party.Members do local st=S.States[v];if st and(st.Phase=='Queued'or st.Phase=='Connecting')then phase(v,'Lobby');st.QueueSince=nil end end
 return true
end
function S.queue(p)
 local party=Party.get(p);if party.Leader~=p then return false,'Your squad leader starts matchmaking.'end
 local choices={}
 for _,member in party.Members do local st=S.States[member];if not st or(st.Phase~='Lobby'and st.Phase~='Results')then return false,'Every squad member must be in the lobby or results.'end
  choices[tostring(member.UserId)]={Hero=st.Hero,Loadout=st.Loadout,CustomWeapons=st.CustomWeapons}
 end
 -- Yielding global writes happen after reserving local state, preventing double Ready.
 for _,member in party.Members do phase(member,'Queued');S.States[member].QueueSince=time();S.States[member].Match=nil;member:SetAttribute('MatchId',nil);member:SetAttribute('ActivePOI',nil)end
 local ok,message=Bridge.enqueue(party,choices)
 if not ok then for _,member in party.Members do phase(member,'Lobby')end;return false,message end
 S.Queue[party.Id]={Party=party,At=os.clock()};return true
end
local function localMatchmaking()
 if Bridge.Enabled then return end
 local map=freeMap();if not map then return end
 local entries={};for _,entry in S.Queue do table.insert(entries,entry)end;table.sort(entries,function(a,b)return a.At<b.At end)
 local groups={};local count=0
 for _,entry in entries do local party=entry.Party
  if os.clock()-entry.At>=C.QueueBatchSeconds and #party.Members>0 and count+#party.Members<=C.MaxPlayers then table.insert(groups,party);count+=#party.Members end
  if #groups>=C.MaxSquads then break end
 end
 if #groups<C.MinSquads then return end
 for _,party in groups do S.Queue[party.Id]=nil end;S.createMatch(groups,map)
end
local function lobby(p)
 local st=S.States[p];if st.Phase=='Queued'or st.Phase=='Connecting'then if not S.cancel(p)then return end end
 st.Match=nil;st.Group=nil;p:SetAttribute('MatchId',nil);p:SetAttribute('ActivePOI',nil);p:SetAttribute('MatchTeam',nil);p.Neutral=true;p.Team=nil
 phase(p,'Lobby');reload(p)
end
function S.handle(p,action,data)
 local st=S.States[p];if not st or type(action)~='string'then return end
 local now=os.clock();st.Tokens=math.min(20,st.Tokens+(now-st.TokenTime)*8);st.TokenTime=now;if st.Tokens<1 then return end;st.Tokens-=1
 if action=='Hello'then send(p,'Session',S.snapshot(p));return end
 if action=='EnterLobby'and st.Phase=='Start'then phase(p,'Lobby')
 elseif action=='Hero'and(st.Phase=='Lobby'or(st.Phase=='CharacterSelect'and not st.HeroLocked))then
  if type(data)=='string'and table.find(C.Heroes,data)then st.Hero=data end
 elseif action=='LockHero'and st.Phase=='CharacterSelect'then st.HeroLocked=true
 elseif action=='Loadout'and(st.Phase=='Lobby'or(st.Phase=='Loadout'and not st.LoadoutLocked))then
  if type(data)=='number'and data%1==0 and C.Loadouts[data]then st.Loadout=data;st.CustomWeapons=nil
  elseif type(data)=='table'and #data==2 and data[1]~=data[2]and table.find(WC.Order,data[1])and table.find(WC.Order,data[2])then st.CustomWeapons={data[1],data[2]}end
 elseif action=='LockLoadout'and st.Phase=='Loadout'then st.LoadoutLocked=true
 elseif action=='Ready'or(action=='Requeue'and st.Phase=='Results')then local ok,msg=S.queue(p);if not ok then notice(p,msg)end
 elseif action=='Cancel'and(st.Phase=='Queued'or st.Phase=='Connecting')then S.cancel(p)
 elseif action=='Lobby'and st.Phase=='Results'then lobby(p)
 elseif action=='Invite'and available(p)then
  local target=type(data)=='number'and P:GetPlayerByUserId(data);local ok,token=Party.invite(p,target,available)
  if ok then send(target,'Invite',{Token=token,From=p.DisplayName,UserId=p.UserId,Expires=time()+C.InviteSeconds});notice(p,'Squad invitation sent.')else notice(p,token)end
 elseif action=='AcceptInvite'and type(data)=='string'then local ok,msg=Party.accept(p,data,available);if not ok then notice(p,msg)end
 elseif action=='DeclineInvite'and type(data)=='string'then if Party.Invites[p]then Party.Invites[p][data]=nil end
 elseif action=='LeaveSquad'and available(p)then Party.leave(p);Party.get(p)
 elseif action=='Kick'and available(p)then local party=Party.get(p);local target=type(data)=='number'and P:GetPlayerByUserId(data)
  if party.Leader==p and target and target~=p and Party.ByPlayer[target]==party and available(target)then Party.leave(target);Party.get(target)end
 end
 S.broadcast()
end
local function admit(p,record)
 if S.CompletedAdmissions[record.Id]then phase(p,'Lobby');notice(p,'That match has already started. Please queue again.');return end
 local a=S.Arrivals[record.Id]
 if not a then a={Record=record,Players={},At=os.clock()};S.Arrivals[record.Id]=a end
 a.Players[p]=true;phase(p,'Connecting')
 local choices
 for _,group in record.Groups do if table.find(group.Users,p.UserId)then choices=group.Choices[tostring(p.UserId)]end end
 if choices then local st=S.States[p];if table.find(C.Heroes,choices.Hero)then st.Hero=choices.Hero end;if C.Loadouts[choices.Loadout]then st.Loadout=choices.Loadout end
  if type(choices.CustomWeapons)=='table'and #choices.CustomWeapons==2 and table.find(WC.Order,choices.CustomWeapons[1])and table.find(WC.Order,choices.CustomWeapons[2])then st.CustomWeapons=choices.CustomWeapons end
 end
end
function S.start()
 if started then return end;started=true;P.RespawnTime=C.RespawnSeconds
 -- Static preview copies are shared, while each client renders its own WorldModel.
 local previews=F:FindFirstChild('HeroPreviews')or Instance.new('Folder');previews.Name='HeroPreviews';previews.Parent=F
 for _,id in C.Heroes do if not previews:FindFirstChild(id)then local v=game.ServerStorage.HeroCharacters[id]:Clone();v.Name=id
  for _,d in v:GetDescendants()do if d:IsA('LuaSourceContainer')then d:Destroy()elseif d:IsA('BasePart')then d.Anchored=true;d.CanCollide=false end end;v.Parent=previews
 end end
 local function bind(p)
  S.States[p]={Phase='Start',Hero='Miasma',Loadout=3,Kills=0,Deaths=0,Tokens=20,TokenTime=os.clock()};stats(p);Party.get(p);phase(p,'Start')
  p.CharacterAdded:Connect(function(c)task.spawn(character,p,c)end);if p.Character then task.spawn(character,p,p.Character)end
  task.spawn(function()local record=Bridge.admission(p);if p.Parent==P and record then admit(p,record)end end)
 end
 P.PlayerAdded:Connect(bind);for _,p in P:GetPlayers()do bind(p)end
 P.PlayerRemoving:Connect(function(p)
  local party=Party.ByPlayer[p];if party then if party.Ticket or S.Queue[party.Id]then S.cancel(p)end;Party.leave(p)end
  Party.Invites[p]=nil;tokens[p]=nil;S.States[p]=nil
 end)
 Bridge.OnFailure=function(party,message)S.Queue[party.Id]=nil;party.Ticket=nil;for _,p in party.Members do if S.States[p]then phase(p,'Lobby');notice(p,message)end end;S.broadcast()end
 Bridge.OnConnecting=function(party)for _,p in party.Members do if S.States[p]then phase(p,'Connecting')end end;S.broadcast()end
 Bridge.start();F.Action.OnServerEvent:Connect(S.handle)
 task.spawn(function()while true do
  localMatchmaking()
  for id,a in S.Arrivals do
   local n=0;for p in a.Players do if p.Parent==P then n+=1 end end
   if n>=a.Record.Expected or os.clock()-a.At>=C.ArrivalSeconds then
    Party.restore(a.Record.Groups);local groups={}
    for _,g in a.Record.Groups do local first
     for _,uid in g.Users do local member=P:GetPlayerByUserId(uid);if member and a.Players[member]then first=member;break end end
     if first then table.insert(groups,Party.get(first))end
    end
    S.Arrivals[id]=nil;S.CompletedAdmissions[id]=true
    if #groups>=C.MinSquads then S.createMatch(groups,a.Record.Map,id)else for p in a.Players do if S.States[p]then phase(p,'Lobby');notice(p,'Not enough opponents arrived. Please queue again.')end end end
   end
  end
  -- Retire result-only matches after everyone has left them; release dynamic Teams.
  for id,m in S.Matches do if m.Phase=='Results'then local used=false
   for _,p in m.Players do if S.States[p]and S.States[p].Match==id then used=true;break end end
   if not used then for _,g in m.Groups do g.Team:Destroy()end;S.Matches[id]=nil end
  end end
  S.broadcast();task.wait(1)
 end end)
end
return S

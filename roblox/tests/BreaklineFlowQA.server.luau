-- Native six-client integration. Tests use the real remotes and native service VM.
local ST=game:GetService('StudioTestService');local args=ST:GetTestArgs()
if type(args)~='table'or args.Suite~='BreaklineFlow'then return end
local checks={};local function check(ok,name)assert(ok,name);table.insert(checks,name)end
local P=game:GetService('Players');local F=game.ReplicatedStorage.HeroPlaytest;local Q=Instance.new('RemoteEvent');Q.Name='FlowQA';Q.Parent=F
local Reports,Notices,Seen,Inspections={},{},{},{}
F.Action.OnServerEvent:Connect(function(p,action)Seen[p]=Seen[p]or {};Seen[p][action]=(Seen[p][action]or 0)+1 end)
Q.OnServerEvent:Connect(function(p,action,data)if action=='Inspected'then Reports[p]=data;Inspections[p]=(Inspections[p]or 0)+1 elseif action=='Notice'then Notices[p.Name]=data end end)
local function waitFor(fn,seconds,message)local endAt=os.clock()+(seconds or 15);repeat if fn()then return end;task.wait(.1)until os.clock()>endAt;error(message or 'Timed out')end
local function command(p,action,data)
 local old=action=='Inspect'and(Inspections[p]or 0)or(Seen[p]and Seen[p][action]or 0)
 Q:FireClient(p,action,data)
 waitFor(function()local nextCount=action=='Inspect'and(Inspections[p]or 0)or(Seen[p]and Seen[p][action]or 0);return nextCount>old end,20,'Remote acknowledgement missing: '..action..' / '..p.Name)
 task.wait()
end
local function run()
 waitFor(function()return #P:GetPlayers()>=6 end,70,'Six clients did not join')
 task.wait(4)
 local people=P:GetPlayers();table.sort(people,function(a,b)return a.UserId<b.UserId end)
 local S=require(game.ServerScriptService.HeroPlaytestService);local A=require(game.ServerScriptService.HeroPartyService);local C=require(F.PlaytestConfig)
 local W=require(game.ServerScriptService.HeroWeaponService);local V=require(game.ServerScriptService.HeroSurvivalService)
 for _,p in people do command(p,'EnterLobby')end
 waitFor(function()for _,p in people do if p:GetAttribute('SessionPhase')~='Lobby'then return false end end;return true end,15,'Lobby handshake failed')
 check(true,'All six clients entered lobby over the real remote')
 local function invite(from,to)
  command(from,'Invite',to.UserId);local token
  waitFor(function()for t,v in A.Invites[to]or {}do if v.From==from then token=t;return true end end;return false end,12,'Invite missing: '..from.Name..' -> '..to.Name)
  check(token~=nil,'Invitation issued to '..to.Name);command(to,'AcceptInvite',token)
  waitFor(function()return A.ByPlayer[to]==A.ByPlayer[from]end,8,'Invite acceptance failed')
 end
 invite(people[1],people[2]);invite(people[1],people[3]);invite(people[4],people[5])
 check(#A.get(people[1]).Members==3 and #A.get(people[4]).Members==2 and #A.get(people[6]).Members==1,'Solo, duo, and trio squads are formed')
 local ok=A.invite(people[1],people[6],function()return true end);check(not ok,'Fourth squad member rejected')
 command(people[2],'Ready');check(S.States[people[2]].Phase=='Lobby','Nonleader cannot queue the squad')
 command(people[6],'Ready');check(S.States[people[6]].Phase=='Queued','Solo enters queue')
 command(people[6],'Cancel');check(S.States[people[6]].Phase=='Lobby','Cancel returns solo to lobby')
 C.QueueBatchSeconds=120;C.LoadingSeconds=1;C.CharacterSeconds=90;C.LoadoutSeconds=90;C.CountdownSeconds=1
 for _,i in {1,4,6}do command(people[i],'Ready')end
 for _,entry in S.Queue do entry.At=os.clock()-121 end
 waitFor(function()return people[1]:GetAttribute('SessionPhase')=='CharacterSelect'end,20,'Queue did not make a match')
 local m=S.Matches[S.States[people[1]].Match]
 check(m and #m.Players==6 and #m.Groups==3,'Six clients matched into three intact squads')
 for i,p in people do command(p,'Hero',C.Heroes[(i-1)%3+1])end
 check(S.snapshot(people[1]).Squad[2].Hero==S.States[people[2]].Hero,'Teammate character choice appears in squad snapshot')
 for _,p in people do command(p,'Inspect')end
 waitFor(function()for _,p in people do if not Reports[p]then return false end end;return true end,8)
 for _,p in people do check(Reports[p].GUI and Reports[p].Portraits==28,'Client renders all 28 character slots: '..p.Name)end
 for _,p in people do command(p,'LockHero')end
 waitFor(function()return m.Phase=='Loadout'end,10,'Character confirmation did not advance')
 for i,p in people do command(p,'Loadout',(i-1)%#C.Loadouts+1)end
 command(people[1],'Loadout',{'SR_A','SMG_F'})
 command(people[1],'Loadout',{'Vector','SMG_F'})
 check(S.States[people[1]].CustomWeapons[1]=='SR_A','Invalid loadout cannot replace validated custom pair')
 for _,p in people do command(p,'LockLoadout')end
 waitFor(function()return m.Phase=='Match'end,12,'Loadout confirmation did not deploy')
 check(math.abs(m.EndAt-workspace:GetServerTimeNow()-120)<2,'Production round clock is two minutes')
 waitFor(function()for _,p in people do local c=p.Character;if not c or c:GetAttribute('BreaklineSpawnReady')~=true or c.HumanoidRootPart.Anchored or not W.States[p]or not W.States[p].Inventory.Slots[1]then return false end end;return true end,20,'One or more clients failed to spawn')
 task.wait(1)
 for _,p in people do
  local st=S.States[p];local c=p.Character;check((c.HumanoidRootPart.Position-st.Spawn.Position).Magnitude<9,'Player starts in assigned squad bay: '..p.Name)
  local inv=W.States[p].Inventory;check(inv.Slots[1]and inv.Slots[2]and inv.Slots[1].Magazine==require(game.ReplicatedStorage.HeroWeapons.WeaponConfig).Weapons[inv.Slots[1].Id].Magazine,'Two full weapons granted: '..p.Name)
  check(c:GetAttribute('Shield')==100,'Full shield granted: '..p.Name)
 end
 check(people[1].Team==people[2].Team and people[1].Team~=people[4].Team,'Roblox Teams preserve friendly and enemy identities')
 -- Every member's starting eye position must be screened from rival groups.
 local rp=RaycastParams.new();rp.FilterType=Enum.RaycastFilterType.Include;rp.FilterDescendantsInstances={workspace.CombatPOIs}
 for a=1,6 do for b=a+1,6 do if S.States[people[a]].Group~=S.States[people[b]].Group then
  local origin=people[a].Character.Head.Position;check(workspace:Raycast(origin,people[b].Character.Head.Position-origin,rp)~=nil,'No starting sightline: '..a..' / '..b)
 end end end
 task.wait(3)
 for _,p in people do local ff=p.Character:FindFirstChildOfClass('ForceField');if ff then ff:Destroy()end end
 local ally=people[2].Character.Humanoid;local hp=ally.Health;local sh=people[2].Character:GetAttribute('Shield');V.damage(ally,100,people[1]);check(ally.Health==hp and people[2].Character:GetAttribute('Shield')==sh,'Squad friendly fire blocked')
 local victim=people[4];local old=victim.Character;V.damage(old.Humanoid,1000,people[1],true)
 waitFor(function()return S.States[people[1]].Kills==1 end,5,'Kill credit missing')
 check(S.States[victim].Deaths==1,'Death counted once')
 waitFor(function()return victim.Character~=old and victim.Character and victim.Character:FindFirstChild('HumanoidRootPart')and victim.Character:GetAttribute('BreaklineSpawnReady')==true and not victim.Character.HumanoidRootPart.Anchored end,15,'Respawn did not complete')
 check((victim.Character.HumanoidRootPart.Position-S.States[victim].Spawn.Position).Magnitude<9,'Death respawns at the original assigned bay')
 check(W.States[victim].Inventory.Slots[1]~=nil,'Respawn restores the selected loadout')
 m.EndAt=workspace:GetServerTimeNow()+1
 waitFor(function()return m.Phase=='Results'end,6,'Round failed to finish')
 check(m.Result.Winners[1].UserId==people[1].UserId and not m.Result.Draw,'Winner card names the player with most kills')
 local before=people[2].Character.Humanoid.Health;V.damage(people[2].Character.Humanoid,1000,people[1],true);check(people[2].Character.Humanoid.Health==before,'Results phase rejects damage')
 for _,i in {1,2,3,4,5}do command(people[i],'Lobby')end
 command(people[6],'Requeue');check(S.States[people[6]].Phase=='Queued','Results Requeue works')
 command(people[6],'Cancel')
 for _,p in people do check(S.States[p].Phase=='Lobby','Back to Lobby works: '..p.Name)end
 return {Passed=#checks,Checks=checks}
end
local ok,result=xpcall(run,debug.traceback);if not ok then result={Passed=#checks,Error=result,Checks=checks,Notices=Notices}end
ST:EndTest(game.HttpService:JSONEncode(result))

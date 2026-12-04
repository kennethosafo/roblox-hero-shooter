-- Cross-server party queue. A short elected lease serializes match allocation;
-- per-ticket compare/update protects cancel races. Destination validates its roster
-- against MemoryStore; TeleportData alone never grants match admission.
local Run=game:GetService('RunService');local MS=game:GetService('MemoryStoreService')
local TS=game:GetService('TeleportService');local H=game:GetService('HttpService');local P=game:GetService('Players')
local C=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig)
local B={Tickets={},Enabled=C.GlobalMatchmaking and not Run:IsStudio(),OnFailure=nil,OnConnecting=nil}
local queue=MS:GetSortedMap('BreaklineQueue_v1');local matches=MS:GetHashMap('BreaklineMatches_v1');local locks=MS:GetHashMap('BreaklineDirector_v1')
local function safe(fn) local ok,result=pcall(fn);return ok,result end
local function fail(ticket,message)
 B.Tickets[ticket.Id]=nil
 if B.OnFailure then B.OnFailure(ticket.Party,message)end
end
function B.enqueue(party,choices)
 if not B.Enabled then return true end
 local users={};for _,p in party.Members do table.insert(users,p.UserId)end
 local id=H:GenerateGUID(false);local stamp=os.time()
 local value={Id=id,PartyId=party.Id,Users=users,Choices=choices,Job=game.JobId,Created=stamp,Heartbeat=stamp,State='Queued'}
 local ok=safe(function()queue:SetAsync(id,value,C.QueueTTL,stamp)end)
 if not ok then return false,'Matchmaking is temporarily unavailable. Try Ready again.'end
 B.Tickets[id]={Id=id,Party=party,Value=value,Since=os.clock()};party.Ticket=id;return true
end
function B.cancel(party)
 local id=party.Ticket;if not id then return true end
 local ok,result=safe(function()return queue:UpdateAsync(id,function(v,k)
  if not v then return nil end
  if v.State=='Matched'then return v,k end
  v.State='Cancelled';return v,k
 end,15)end)
 if not ok then return false,'Could not cancel yet. Please try again.'end
 if result and result.State=='Matched'then return false,'Match found; connecting your squad.'end
 B.Tickets[id]=nil;party.Ticket=nil;return true
end
local function director()
 local stamp=os.time();local ok,lease=safe(function()return locks:UpdateAsync('lease',function(v)
  if v and v.Until>stamp and v.Job~=game.JobId then return nil end
  return {Job=game.JobId,Until=stamp+30}
 end,35)end)
 if not ok or not lease or lease.Job~=game.JobId then return end
 local read,rows=safe(function()return queue:GetRangeAsync(Enum.SortDirection.Ascending,60)end);if not read then return end
 local selected={};local count=0
 for _,row in rows do local v=row.value
  if v.State=='Queued'and stamp-v.Heartbeat<12 and stamp-v.Created>=C.QueueBatchSeconds and #v.Users>=1 and #v.Users<=C.MaxSquad and count+#v.Users<=C.MaxPlayers then
   table.insert(selected,v);count+=#v.Users;if #selected>=C.MaxSquads then break end
  end
 end
 if #selected<C.MinSquads then return end
 local id=H:GenerateGUID(false);local claimed={}
 for _,ticket in selected do
  local success,v=safe(function()return queue:UpdateAsync(ticket.Id,function(old,k)
   if not old or old.State~='Queued'or os.time()-old.Heartbeat>=12 then return nil end
   old.State='Claimed';old.Match=id;old.ClaimedAt=os.time();return old,k
  end,C.QueueTTL)end)
  if success and v and v.State=='Claimed'and v.Match==id then table.insert(claimed,v)end
 end
 if #claimed<C.MinSquads then
  for _,v in claimed do safe(function()queue:UpdateAsync(v.Id,function(old,k)if old and old.State=='Claimed'and old.Match==id then old.State='Queued';return old,k end;return nil end,C.QueueTTL)end)end
  return
 end
 local groups={};local expected=0
 for _,v in claimed do table.insert(groups,{Id=v.PartyId,Users=v.Users,Choices=v.Choices});expected+=#v.Users end
 local record={Id=id,Server=H:GenerateGUID(false),Groups=groups,Expected=expected,Map=C.Order[(stamp%#C.Order)+1],Created=stamp}
 local saved=safe(function()matches:SetAsync(id,record,180)end)
 if not saved then
  for _,v in claimed do safe(function()queue:UpdateAsync(v.Id,function(old,k)if old and old.State=='Claimed'and old.Match==id then old.State='Queued';return old,k end;return nil end,C.QueueTTL)end)end
  return
 end
 for _,v in claimed do safe(function()queue:UpdateAsync(v.Id,function(old,k)
  if old and old.State=='Claimed'and old.Match==id then old.State='Matched';old.Server=record.Server;return old,k end;return nil
 end,C.QueueTTL)end)end
end
function B.admission(p)
 if not B.Enabled then return nil end
 local data=p:GetJoinData().TeleportData
 if type(data)~='table'or type(data.BreaklineMatch)~='string'or #data.BreaklineMatch>60 then return nil end
 local ok,record=safe(function()return matches:GetAsync(data.BreaklineMatch)end)
 if not ok or not record or os.time()-record.Created>150 then return nil end
 for _,group in record.Groups do if table.find(group.Users,p.UserId)then return record end end
 return nil
end
local function poll()
 for id,t in B.Tickets do
  if not t.Teleporting then
   local complete=#t.Party.Members==#t.Value.Users
   for _,member in t.Party.Members do if member.Parent~=P then complete=false end end
   if not complete then safe(function()queue:RemoveAsync(id)end);fail(t,'Squad changed. Please queue again.');continue end
  end
  if t.Teleporting then
   local remaining=false;for _,p in t.Party.Members do if p.Parent==P then remaining=true end end
   if not remaining then B.Tickets[id]=nil
   elseif os.clock()-(t.TeleportAt or os.clock())>35 then fail(t,'Connection timed out. Please queue again.')end
   continue
  end
  local ok,v=safe(function()return queue:UpdateAsync(id,function(old,k)
   if not old then return nil end
   if old.State=='Claimed'and os.time()-(old.ClaimedAt or 0)>35 then old.State='Queued';old.Match=nil end
   if old.State=='Queued'then old.Heartbeat=os.time()end
   return old,k
  end,C.QueueTTL)end)
  if not ok then if os.clock()-t.Since>30 then fail(t,'Connection to matchmaking lost. Please queue again.')end;continue end
  t.Since=os.clock()
  if not v or v.State=='Cancelled'then fail(t,'Queue cancelled.');continue end
  if v.State=='Matched'and not t.Teleporting then
   t.Teleporting=true;t.TeleportAt=os.clock()
   local members={};for _,p in t.Party.Members do if p.Parent==P then table.insert(members,p)end end
   if #members~=#v.Users then fail(t,'Squad changed before the match. Queue again.');continue end
   if B.OnConnecting then B.OnConnecting(t.Party)end
   local options=Instance.new('TeleportOptions');options.ReservedServerId=v.Server;options:SetTeleportData({BreaklineMatch=v.Match})
   local teleported=safe(function()TS:TeleportAsync(game.PlaceId,members,options)end)
   if not teleported then fail(t,'Teleport failed. Your squad can queue again.')else safe(function()queue:RemoveAsync(id)end)end
  end
 end
end
function B.start()
 if not B.Enabled then return end
 TS.TeleportInitFailed:Connect(function(p)
  for _,t in B.Tickets do if table.find(t.Party.Members,p)then fail(t,'Teleport interrupted. Please queue again.');break end end
 end)
 task.spawn(function()while true do local ok,err=pcall(poll);if not ok then warn('[BREAKLINE queue poll] '..tostring(err))end;task.wait(3)end end)
 task.spawn(function()while true do local ok,err=pcall(director);if not ok then warn('[BREAKLINE match director] '..tostring(err))end;task.wait(5)end end)
 game:BindToClose(function()for _,t in B.Tickets do safe(function()queue:RemoveAsync(t.Id)end)end end)
end
return B

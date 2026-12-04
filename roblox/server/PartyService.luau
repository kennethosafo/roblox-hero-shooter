-- Explicit, expiring invitations; membership is never accepted from the client.
local P=game:GetService('Players');local H=game:GetService('HttpService')
local C=require(game.ReplicatedStorage.HeroPlaytest.PlaytestConfig)
local A={Parties={},ByPlayer={},Invites={}}
function A.get(p)
 local party=A.ByPlayer[p]
 if not party then party={Id=H:GenerateGUID(false),Leader=p,Members={p}};A.Parties[party.Id]=party;A.ByPlayer[p]=party end
 return party
end
function A.leave(p)
 local party=A.ByPlayer[p];if not party then return end
 local i=table.find(party.Members,p);if i then table.remove(party.Members,i)end
 A.ByPlayer[p]=nil
 if #party.Members==0 then A.Parties[party.Id]=nil elseif party.Leader==p then party.Leader=party.Members[1]end
end
function A.invite(p,target,available)
 local party=A.get(p)
 if party.Leader~=p then return false,'Only the squad leader can invite.'end
 if not target or target==p or #party.Members>=C.MaxSquad or not available(p)or not available(target)then return false,'Player unavailable or squad full.'end
 if A.get(target)==party then return false,'Already in your squad.'end
 local token=H:GenerateGUID(false);A.Invites[target]=A.Invites[target]or{}
 A.Invites[target][token]={From=p,Party=party,Expires=os.clock()+C.InviteSeconds}
 return true,token
end
function A.accept(p,token,available)
 local invite=A.Invites[p]and A.Invites[p][token]
 if not invite then return false,'Invitation unavailable.'end
 A.Invites[p][token]=nil
 local party=invite.Party
 if invite.Expires<os.clock()or not invite.From.Parent or A.Parties[party.Id]~=party or #party.Members>=C.MaxSquad then return false,'Invitation expired or squad full.'end
 if not available(p)then return false,'Leave your queue or match first.'end
 for _,member in party.Members do if not available(member)then return false,'Squad is already queuing.'end end
 A.leave(p);table.insert(party.Members,p);A.ByPlayer[p]=party;return true
end
function A.restore(groups)
 for _,group in groups do
  local members={};for _,uid in group.Users do local p=P:GetPlayerByUserId(uid);if p then A.leave(p);table.insert(members,p)end end
  if #members>0 then local party={Id=group.Id,Leader=members[1],Members=members};A.Parties[party.Id]=party;for _,p in members do A.ByPlayer[p]=party end end
 end
end
return A

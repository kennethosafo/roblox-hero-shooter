-- Play-only case sequencing. Never save these fixtures to Edit.
local f=game.ReplicatedStorage.HeroWeapons;local C=require(f.WeaponConfig);local S=require(game.ServerScriptService.HeroWeaponService)
local J=game:GetService('HttpService');local p=game.Players:GetPlayers()[1]
local event=Instance.new('RemoteEvent');event.Name='WeaponFitQA';event.Parent=f
local control=Instance.new('StringValue');control.Name='WeaponFitQAControl';control.Parent=game.ReplicatedStorage
local output=Instance.new('StringValue');output.Name='WeaponFitQAResults';output.Parent=game.ReplicatedStorage
local replies={};local sequence=100;local all={};local busy=false
local done=Instance.new('StringValue');done.Name='WeaponFitQAStatus';done.Parent=game.ReplicatedStorage
 event.OnServerEvent:Connect(function(player,id,row)if player==p then replies[id]=row end end)
control.Changed:Connect(function(mode)
 if busy then return end;busy=true;done.Value='running '..mode
 for _,id in C.Order do
  local def=C.Weapons[id]
  if mode=='Reload' and def.UsesReserve then continue end
  for _,optic in {'Iron','RedDot','Scope2x','Scope4x','Scope6x'} do
   if mode=='Reload' and optic~='Iron' then continue end
   if optic~='Iron' and not C.canAttach(id,optic) then continue end
   sequence+=1
   game.ReplicatedStorage.WeaponRefreshReviewCommand.Value=J:JSONEncode({id=id,optic=optic~='Iron' and optic or nil,magazine=mode=='Reload' and 0 or def.Magazine,sequence=sequence})
   task.wait(.45)
   event:FireClient(p,{id=id,optic=optic~='Iron' and optic or nil,sequence=sequence,mode=mode})
   if mode=='Reload' then task.wait(.25);S.Reload(p) end
   local start=os.clock();repeat task.wait(.025) until replies[sequence] or os.clock()-start>12
   table.insert(all,{id=id,optic=optic,mode=mode,row=replies[sequence] or {ok=false,result='QA timeout'}})
   output.Value=J:JSONEncode(all)
  end
 end
 busy=false;done.Value='done '..mode
end)

local f=game.ReplicatedStorage.HeroWeapons
local H=require(f.WeaponHandling);local P=require(f.WeaponPresentation);local C=require(f.WeaponConfig)
local checks=0;local function check(value,label)assert(value,label);checks+=1 end
for _,speed in {0,18,28,100} do for _,degrees in {0,45,90,135,180,225,270,315} do
 local direction=CFrame.Angles(0,math.rad(degrees),0).LookVector
 local side=direction:Cross(Vector3.yAxis);local origin=Vector3.new(0,200,0);local lead=.8+math.min(speed,28)*C.MaxOriginLeadSeconds
 check(H.validOrigin(origin,origin+direction*.7,direction*speed,28,C.MaxOriginLeadSeconds),'Valid camera origin')
 check(not H.validOrigin(origin,origin+direction*(lead+.1),direction*speed,28,C.MaxOriginLeadSeconds),'Forward origin bounded')
 check(not H.validOrigin(origin,origin+side*.9,direction*speed,28,C.MaxOriginLeadSeconds),'Sideways peek rejected')
 check(not H.validOrigin(origin,origin-direction*.9,direction*speed,28,C.MaxOriginLeadSeconds),'Rear origin rejected')
 check(not H.validOrigin(origin,origin+Vector3.yAxis*2.3,direction*speed,28,C.MaxOriginLeadSeconds),'Vertical origin rejected')
end end
for i=0,100 do local r=P.reload(i/100);check(r.Grab>=0 and r.Grab<=1,'Reload grab bounds');check(r.Drop>=0 and r.Drop<=1,'Magazine travel bounds');check(math.abs(r.Roll)<=22.001,'Visible bounded reload roll') end
for _,t in {0,1} do local r=P.reload(t);check(r.Grab==0 and r.Drop==0 and math.abs(r.Roll)<1e-5 and not r.Hide,'Exact neutral reload endpoints') end
for _,id in C.Order do for optic,item in C.Attachments do if item.Slot=='Optic' then
 local s=require(f.WeaponInventory).new();s.Slots[1]=require(f.WeaponInventory).weapon(id,'test');local accepted=require(f.WeaponInventory).attach(s,optic)
 check((not not accepted)==C.canAttach(id,optic),'Inventory enforces mount '..id..'/'..optic)
end end end
return {passed=checks}

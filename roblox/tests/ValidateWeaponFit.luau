local f=game.ReplicatedStorage.HeroWeapons
local C=require(f.WeaponConfig);local H=require(f.WeaponHandling);local V=require(f.WeaponVisual);local P=require(f.WeaponPresentation)
local D=require(game.ReplicatedStorage.HeroMovement.MovementDynamics);local M=require(game.ReplicatedStorage.HeroMovement.MovementConfig)
local checks=0;local function check(v,msg)assert(v,msg);checks+=1 end
check(C.Weapons.SMG_F.Reload<C.Weapons.AR_M.Reload,'Light SMG reloads faster than heavy rifle')
check(C.Weapons.SMG_H.Reload<C.Weapons.SR_A.Reload,'SMG reloads faster than sniper')
check(C.Weapons.AR_O.Reload<C.Weapons.AR_P.Reload,'Light carbine reloads faster than heavy burst')
check(C.Weapons.Pistol_G.Reload<2,'Compact paired reload is quick')
local pump=C.Weapons.SG_PUMP
check(pump.ReloadStart+pump.ShellInsert+pump.ReloadFinish<pump.Reload,'Partial pump feed quicker than empty feed')
local kinds={}
for _,id in C.Order do local d=C.Weapons[id];if not d.UsesReserve then
 check(d.Reload>=1.2 and d.Reload<=2.5,id..' bounded prototype reload');kinds[d.ReloadKind]=true
end end
for kind in kinds do
 local maxRoll=0
 for i=0,100 do local r=P.reload(i/100,kind,6)
  check(r.Grab>=0 and r.Grab<=1,'Bounded hand reach '..kind)
  check(r.Drop>=0 and r.Drop<=1,'Bounded magazine/shell stroke '..kind)
  maxRoll=math.max(maxRoll,math.abs(r.Roll))
 end
 check(maxRoll>=15 and maxRoll<=22.001,'Visible gun action '..kind)
 for _,t in {0,1} do local r=P.reload(t,kind,6);local _,angle=r.Gun:ToAxisAngle();check(r.Gun.Position.Magnitude<1e-5 and math.abs(angle)<1e-5 and r.Grab==0 and r.Drop<1e-5,'Reload neutral endpoints '..kind) end
end
local variants=0
for _,id in C.Order do for _,optic in {'Iron','RedDot','Scope2x','Scope4x','Scope6x'} do
 if optic~='Iron' and not C.canAttach(id,optic) then continue end
 local m=assert(V.build(id,optic=='Iron' and {} or {Optic=optic}));variants+=1
 local markers=H.markers(m.PrimaryPart,.65);local hip=H.frame(CFrame.identity,markers,0)
 for _,part in m:GetDescendants() do if part:IsA('BasePart') and part.Transparency<.99 then
  for _,x in {-1,1} do for _,y in {-1,1} do for _,z in {-1,1} do
   local v=m.PrimaryPart.CFrame:PointToObjectSpace(part.CFrame*Vector3.new(x*part.Size.X/2,y*part.Size.Y/2,z*part.Size.Z/2))*.65
   local p=hip*v
   check(p.Z<=-1+1e-4,id..' stock stays away from camera')
   check(p.Y/(-p.Z)<=-.06+1e-4,id..' silhouette below sight line')
  end end end
 end end
 m:Destroy()
end end
for _,fps in {15,30,60,144} do
 local v=Vector3.zero
 for _=1,math.ceil(fps*.3) do v=D.approach(v,Vector3.new(18,0,0),D.rate(v,Vector3.xAxis,M),1/fps) end
 check(math.abs(v.X-18)<.01,'Equal target speed at '..fps..' FPS')
 local elapsed=0
 while v.X>-.01 and elapsed<1 do v=D.approach(v,Vector3.new(-18,0,0),D.rate(v,-Vector3.xAxis,M),1/fps);elapsed+=1/fps end
 check(elapsed<=.14,'Responsive direction reversal '..fps)
end
return {passed=checks,variants=variants,reloadKinds=6}

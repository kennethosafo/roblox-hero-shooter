local f=game.ReplicatedStorage.HeroWeapons
local H=require(f.WeaponHandling);local B=require(f.WeaponBallistics);local V=require(f.WeaponVisual);local C=require(f.WeaponConfig)
local D=require(game.ReplicatedStorage.HeroMovement.MovementDynamics)
local cfg=require(game.ReplicatedStorage.HeroMovement.MovementConfig)
local count=0;local function check(v,message)assert(v,message);count+=1 end
for _,fps in {30,60,144} do
 local velocity=Vector3.zero
 for _=1,math.ceil(fps*.3) do velocity=D.approach(velocity,Vector3.new(18,0,0),cfg.GroundAcceleration,1/fps) end
 check(math.abs(velocity.X-18)<.01,'Walk acceleration')
 for _=1,math.ceil(fps*.25) do velocity=D.approach(velocity,Vector3.new(-18,0,0),cfg.StrafeAcceleration,1/fps) end
 check(math.abs(velocity.X+18)<.01,'Counterstrafe')
 for _=1,math.ceil(fps*.2) do velocity=D.approach(velocity,Vector3.zero,cfg.GroundDeceleration,1/fps) end
 check(velocity.Magnitude<.01,'Stop without drift')
end
local fixtures=Instance.new('Folder');fixtures.Name='FeedbackRaycastTests';fixtures.Parent=workspace
local params=RaycastParams.new();params.FilterType=Enum.RaycastFilterType.Include;params.FilterDescendantsInstances={fixtures}
local function part(name,position,size,look)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.Size=size;p.CFrame=look and CFrame.lookAt(position,look) or CFrame.new(position);p.Parent=fixtures;return p
end
local origin=Vector3.new(0,250,0)
local rows={}
local ok,err=pcall(function()
 for _,id in C.Order do
  for _,optic in {'Iron','RedDot','Scope2x','Scope4x','Scope6x'} do
   if optic~='Iron' and not C.canAttach(id,optic) then continue end
   local gun=V.build(id,optic=='Iron' and {} or {Optic=optic})
   local markers=H.markers(gun.PrimaryPart,H.Scale)
   for _,angle in {0,30,65} do
    local direction=Vector3.new(0,-math.sin(math.rad(angle)),-math.cos(math.rad(angle)))
    local camera=CFrame.lookAt(origin,origin+direction)
    local frame=H.frame(camera,markers,1)
    local sight=frame*markers.Aim
    local localSight=camera:PointToObjectSpace(sight.Position)
    check(Vector2.new(localSight.X,localSight.Y).Magnitude<1e-4,id..' sight centre '..optic)
    for _,distance in {10,50,150} do
     local centre=origin+direction*distance
     local target=part('Target',centre,Vector3.new(1,1,.1),origin)
     local muzzle=(frame*markers.Muzzle).Position
     local hit,point,aimPoint,blocked=B.resolve(workspace,origin,origin,direction,250,muzzle,params)
     check(hit and hit.Instance==target and not blocked,id..' actual hit '..optic)
     check((point-aimPoint).Magnitude<.035,id..' sight/impact agreement')
     target:Destroy()
    end
   end
   rows[#rows+1]={id=id,optic=optic};gun:Destroy()
  end
 end
 local target=part('CoverTarget',origin+Vector3.new(0,0,-30),Vector3.new(3,3,.1))
 local cover=part('Cover',origin+Vector3.new(.38,-.49,-1.5),Vector3.new(.3,.25,.2))
 local hit,_,_,blocked=B.resolve(workspace,origin,origin,Vector3.new(0,0,-1),100,origin+Vector3.new(.4,-.5,-1.2),params)
 check(hit and hit.Instance==cover and blocked,'Barrel-only cover blocks shots while sight sees target')
 cover:Destroy();target:Destroy()
 local wall=part('NearWall',origin+Vector3.new(0,0,-.6),Vector3.new(5,5,.1))
 local gun=V.build('AR_L',{});local markers=H.markers(gun.PrimaryPart,H.Scale);local camera=CFrame.new(origin)
 check(H.obstruction(camera,H.frame(camera,markers,0),markers,params)>.1,'Near wall triggers lowering')
 wall:Destroy();gun:Destroy()
end)
fixtures:Destroy();assert(ok,err)
return {passed=count,presentationVariants=#rows,angleDistanceCases=#rows*9,variants=rows}

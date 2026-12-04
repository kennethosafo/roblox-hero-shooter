-- One authoritative aim point, then an independently checked muzzle-to-target path.
local B={}
function B.resolve(world,head,origin,direction,range,muzzle,params)
 local cameraHit=world:Raycast(origin,direction*range,params)
 local aimPoint=cameraHit and cameraHit.Position or origin+direction*range
 local between=muzzle-head
 local blocked=between.Magnitude>.001 and world:Raycast(head,between,params) or nil
 if blocked then return blocked,blocked.Position,aimPoint,true end
 local line=aimPoint-muzzle
 local hit=line.Magnitude>.001 and world:Raycast(muzzle,line.Unit*(line.Magnitude+.03),params) or nil
 hit=hit or cameraHit
 local position=hit and hit.Position or aimPoint
 return hit,position,aimPoint,hit~=nil and (position-aimPoint).Magnitude>.1
end
return B

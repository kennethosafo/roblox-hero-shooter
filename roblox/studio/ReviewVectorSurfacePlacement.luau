-- Edit-only deterministic geometry checks; all instances removed after execution.
local folder=Instance.new('Folder');folder.Name='VectorSurfaceQA';folder.Parent=workspace
local modules=Instance.new('Folder');modules.Parent=folder
for _,name in {'VectorConfig','VectorQuery'}do game.ReplicatedStorage.HeroAbilities[name]:Clone().Parent=modules end
local Q=require(modules.VectorQuery)
local origin=Vector3.new(-350,0,350)
local function part(name,pos,size)
 local p=Instance.new('Part');p.Name=name;p.Anchored=true;p.Position=origin+pos;p.Size=size;p.Parent=folder;return p
end
local floor=part('Floor',Vector3.new(0,-.5,0),Vector3.new(1400,1,1400))
local c=Instance.new('Model');c.Name='Probe';c.Parent=folder
for name,pos in {Head=Vector3.new(0,5.5,0),HumanoidRootPart=Vector3.new(0,3.6,0)}do local p=part(name,pos,Vector3.one);p.Parent=c end
local checks={};local info={}
local function check(name,value)checks[name]=value==true;assert(value,name)end
local function run()
 local wall=part('TallWall',Vector3.new(0,45,-110),Vector3.new(35,90,3))
 local dir=(origin+Vector3.new(0,28,-108.5)-c.Head.Position).Unit
 local a,b,meta=Q.zip(c,dir);check('Direct tall wall supported',a~=nil and meta.Wall);check('Wall standoff',math.abs(b.Z-(wall.Position.Z+1.5+1.8))<.1);info.WallDistance=(b-a).Magnitude
 wall:Destroy()
 local platform=part('RaisedPlatform',Vector3.new(0,12,-110),Vector3.new(35,24,25))
 dir=(origin+Vector3.new(0,24,-110)-c.Head.Position).Unit
 a,b,meta=Q.zip(c,dir);check('Raised platform supported',a~=nil and not meta.Wall);check('Platform cable above top',b.Y>platform.Position.Y+12+6)
 platform:Destroy()
 local far=part('LongRangeWall',Vector3.new(0,50,-480),Vector3.new(40,100,3))
 dir=(origin+Vector3.new(0,35,-478.5)-c.Head.Position).Unit
 a,b,meta=Q.zip(c,dir);check('Long range over 230 supported',a~=nil and(b-a).Magnitude>450);info.LongRange=(b-a).Magnitude
 local blocker=part('BlockedCorridor',Vector3.new(0,20,-240),Vector3.new(40,40,5))
 check('Blocked travel corridor rejected',not Q.corridor(c,a,b));blocker:Destroy();far:Destroy()
 local outside=part('OutsideRange',Vector3.new(0,50,-650),Vector3.new(40,100,3))
 dir=(origin+Vector3.new(0,35,-648.5)-c.Head.Position).Unit
 check('Out of range rejected',Q.zip(c,dir)==nil);outside:Destroy()
 check('Invalid direction rejected',Q.zip(c,Vector3.new(0/0,0,0))==nil)
end
local ok,err=pcall(run);folder:Destroy();return {Passed=ok,Error=err,Checks=checks,Info=info}

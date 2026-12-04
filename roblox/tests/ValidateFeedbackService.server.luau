-- Temporary Play-mode regression; never installed in the saved place.
local S=require(game.ServerScriptService.HeroWeaponService)
local F=game.ReplicatedStorage.HeroWeapons
local I=require(F.WeaponInventory);local C=require(F.WeaponConfig);local H=require(F.WeaponHandling)
local p=game.Players:GetPlayers()[1];local c=p.Character;local root=c.HumanoidRootPart;local original=c:GetPivot()
local result=Instance.new('StringValue');result.Name='FeedbackServiceResults';result.Parent=game.ServerStorage
local count=0;local rows={};local worst=0
local function check(v,text)assert(v,text);count+=1 end
local target=Instance.new('Model');target.Name='FeedbackPrecisionTarget';target:SetAttribute('WeaponTarget',true)
local body=Instance.new('Part');body.Name='Torso';body.Size=Vector3.new(2,2,.1);body.Anchored=true;body.Parent=target
local health=Instance.new('Humanoid');health.RequiresNeck=false;health.BreakJointsOnDeath=false;health.MaxHealth=100000;health.Health=100000;health.Parent=target;target.Parent=workspace
local ok,err=pcall(function()
 root.Anchored=true;c:PivotTo(CFrame.new(-120,350,-120));task.wait(.2)
 local state=S.States[p]
 for index,id in C.Order do
  local weapon=I.weapon(id,'Feedback_'..index);weapon.Attachments.Optic=C.Weapons[id].Class=='Sniper' and 'Scope6x' or (C.canAttach(id,'Scope2x') and 'Scope2x' or 'RedDot')
  state.Inventory.Slots={weapon,false};state.Inventory.Active=1;state.Reloading=nil;state.SwitchUntil=0
  S.Held(p);S.Send(p);task.wait(.25);S.Handle(p,'Aim',true);task.wait(.5)
  local held=c.EquippedWeapon;check(held.PrimaryPart.WeaponHold.Part0==c.RightHand,id..' right-hand attachment')
  local gripError=(held.PrimaryPart.GripPoint.WorldPosition-(c.RightHand.CFrame*H.contact(c.RightHand)).Position).Magnitude
  check(gripError<.05,id..' physical hand grip offset')
  local errors={}
  for _,degrees in {0,30,65} do
   for _,distance in {10,50,200} do
    local origin=c.Head.Position;local direction=Vector3.new(0,-math.sin(math.rad(degrees)),-math.cos(math.rad(degrees)))
    body.Name='Torso';body.CFrame=CFrame.lookAt(origin+direction*distance,origin)
    weapon.Magazine=C.Weapons[id].Magazine;weapon.NextShot=0
    local fired,damage,shot=S.Fire(p,{Uid=weapon.Uid,Origin=origin,Direction=direction,Aiming=true,AimBlend=1})
    check(fired and damage>0,id..' real service hit '..degrees..' / '..distance)
    check(shot.AimBlend>=.98,id..' authoritative settled ADS')
    local delta=shot.To-origin;local error=(delta-direction*delta:Dot(direction)).Magnitude;worst=math.max(worst,error)
    check(error<.04 and (shot.AimPoint-shot.To).Magnitude<.04,id..' sight/impact alignment')
    table.insert(errors,{angle=degrees,distance=distance,error=error,damage=damage})
   end
  end
  local origin=c.Head.Position;body.Name='Head';body.CFrame=CFrame.new(origin+Vector3.new(0,0,-50));weapon.Magazine=5;weapon.NextShot=0
  local fired,damage=S.Fire(p,{Uid=weapon.Uid,Origin=origin,Direction=Vector3.new(0,0,-1),Aiming=true,AimBlend=1})
  check(fired and math.abs(damage-S.Definitions[id].Damage*1.5)<.01,id..' headshot accuracy')
  rows[#rows+1]={id=id,gripError=gripError,hits=errors,headDamage=damage}
 end
end)
S.Handle(p,'Aim',false);target:Destroy();c:PivotTo(original);task.wait(.2);root.Anchored=false;root.AssemblyLinearVelocity=Vector3.zero
result.Value=game:GetService('HttpService'):JSONEncode({success=ok,passed=count,error=ok and '' or tostring(err),weapons=rows,maxPerpendicularHitError=worst})

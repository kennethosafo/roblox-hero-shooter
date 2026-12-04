-- Pure inventory operations; no networking, world edits or client authority.
local Config=require(script.Parent.WeaponConfig)
local Survival=require(script.Parent.SurvivalConfig)
local Inventory={}
function Inventory.new()
 return {Slots={false,false},Active=1,BackpackTier=1,Ammo={Light=0,Heavy=0,Energy=0,Shells=0},Items={},SpareAttachments={}}
end
function Inventory.weapon(id,uid)
 assert(Config.Weapons[id],'Unknown weapon')
 return {Id=id,Uid=uid,Magazine=0,Attachments={},NextShot=0}
end
function Inventory.active(state) return state.Slots[state.Active] end
function Inventory.pickupWeapon(state,weapon)
 if not Config.Weapons[weapon.Id] then return false,'Unknown weapon' end
 local slot=not state.Slots[1] and 1 or (not state.Slots[2] and 2 or state.Active)
 local previous=state.Slots[slot];state.Slots[slot]=weapon;state.Active=slot
 return true,previous
end
function Inventory.switch(state,slot)
 if (slot~=1 and slot~=2) or not state.Slots[slot] or slot==state.Active then return false end
 state.Active=slot;return true
end
function Inventory.ammo(state,kind,amount)
 local info=Config.Ammo[kind]
 if not info or type(amount)~='number' or amount<=0 or amount%1~=0 then return 0 end
 local count=state.Ammo[kind] or 0;local stack=info.Pickup
 local room=math.max(0,Inventory.capacity(state)-Inventory.packUsed(state))*stack+math.ceil(count/stack)*stack-count
 local added=math.min(amount,info.Cap-count,room);state.Ammo[kind]=(state.Ammo[kind] or 0)+added;return added
end
function Inventory.attach(state,id)
 local gun=Inventory.active(state);local item=Config.Attachments[id]
 if not gun then return false,'Select a gun first' end
 if not Config.canAttach(gun.Id,id) then return false,'Attachment is incompatible with '..gun.Id end
 local old=gun.Attachments[item.Slot]
 if old==id then return false,'Already equipped' end
 gun.Attachments[item.Slot]=id;return true,old
end
function Inventory.reload(state,definition)
 local gun=Inventory.active(state)
 if not gun then return 0 end
 definition=definition or Config.Weapons[gun.Id]
 if definition.UsesReserve then return 0 end
 local n=math.min(definition.Magazine-gun.Magazine,state.Ammo[definition.Ammo])
 if n<=0 then return 0 end
 gun.Magazine+=n;state.Ammo[definition.Ammo]-=n;return n
end
function Inventory.snapshot(state)
 local copy={Slots={false,false},Active=state.Active,Ammo=table.clone(state.Ammo),Items=table.clone(state.Items or {}),SpareAttachments=table.clone(state.SpareAttachments or {}),PackUsed=Inventory.packUsed(state),PackSlots=Inventory.capacity(state),BackpackTier=state.BackpackTier or 1}
 for i=1,2 do local g=state.Slots[i];if g then copy.Slots[i]={Id=g.Id,Uid=g.Uid,Magazine=g.Magazine,Attachments=table.clone(g.Attachments),Heat=g.Heat or 0,Charge=g.Charge or 0,Overheated=g.Overheated==true,Hand=g.Hand or 0} end end
 return copy
end
function Inventory.capacity(state)
 return Survival.Backpacks[state.BackpackTier or 1].Slots
end
function Inventory.upgradePack(state,id)
 local tier
 for i,def in Survival.Backpacks do if def.Id==id then tier=i end end
 if not tier or tier<=(state.BackpackTier or 1) then return false,'Already have this backpack or better' end
 state.BackpackTier=tier;return true
end
function Inventory.packUsed(state)
 local used=0
 for kind,count in state.Ammo do used+=math.ceil(count/Config.Ammo[kind].Pickup) end
 for id,count in state.Items or {} do used+=math.ceil(count/Survival.Items[id].Stack) end
 for _,count in state.SpareAttachments or {} do used+=count end
 return used
end
function Inventory.addItem(state,id)
 local def=Survival.Items[id];if not def then return false end
 local count=(state.Items or {})[id] or 0
 if count%def.Stack==0 and Inventory.packUsed(state)>=Inventory.capacity(state) then return false end
 state.Items=state.Items or {};state.Items[id]=count+1;return true
end
function Inventory.storeAttachment(state,id)
 if not Config.Attachments[id] or Inventory.packUsed(state)>=Inventory.capacity(state) then return false end
 state.SpareAttachments=state.SpareAttachments or {};state.SpareAttachments[id]=(state.SpareAttachments[id] or 0)+1;return true
end
return Inventory

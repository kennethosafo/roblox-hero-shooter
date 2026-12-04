-- Supply/backpack presentation uses generated mesh templates everywhere.
local C=require(script.Parent.SurvivalConfig)
local Visual=require(script.Parent.GeneratedPropVisual)
local M={}
function M.backpack(id)
 local found=false;for _,def in C.Backpacks do if def.Id==id then found=true end end
 if not found then return nil end
 local m=Visual.build('Backpack'..id);m:SetAttribute('BackpackId',id);return m
end
function M.build(id)
 if not C.Items[id] then return nil end
 local m=Visual.build(id);m:SetAttribute('SupplyId',id);return m
end
function M.ammo(id)
 local m=Visual.build('Ammo'..id);m:SetAttribute('AmmoKind',id);return m
end
return M

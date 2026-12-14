local Players=game:GetService("Players")
local DSS=game:GetService("DataStoreService")
local RunService=game:GetService("RunService")
local HttpService=game:GetService("HttpService")
local Marketplace=game:GetService("MarketplaceService")
local C=require(game.ReplicatedStorage.BalloonRivals.Config)
local P={Profiles={},Status={},Saving={},TransferPending={},PassRuntime={},CurrencyRuntime={}}
local store=not RunService:IsStudio() and DSS:GetDataStore("BalloonRivals_Profile_v1") or nil
local session=game.JobId~="" and game.JobId or HttpService:GenerateGUID(false)
local function defaults()
 local mastery={}
 for _,kind in ipairs(C.TowerOrder) do mastery[kind]=0 end
 return {Coins=200,Gems=0,XP=0,Rating=0,Wins=0,Losses=0,Played=0,Hero="Ember",Map="SkyGarden",
  Owned={Ember=true},Claims={},Skin="Classic",OwnedSkins={Classic=true},
  Mastery=mastery,EquippedSkins={},OwnedTowerSkins={},
  PurchaseReceipts={},Season=C.Season,Loadout=C.copyLoadout(nil),Settings=C.copySettings(nil)}
end
local function normalizeCollection(base)
 -- Rebuild from known keys. Earned skins derive solely from XP, never ownership flags.
 local globals,mastery,owned,selected=base.OwnedSkins,base.Mastery,base.OwnedTowerSkins,base.EquippedSkins
 base.OwnedSkins={Classic=true}; base.Mastery={}; base.OwnedTowerSkins={}; base.EquippedSkins={}
 for key,skin in pairs(C.TowerSkins) do
  if skin.Global and globals[key]==true then base.OwnedSkins[key]=true end
 end
 if not base.OwnedSkins[base.Skin] then base.Skin="Classic" end
 for _,kind in ipairs(C.TowerOrder) do
  local xp=mastery[kind]
  base.Mastery[kind]=type(xp)=="number" and xp%1==0 and xp>=0 and xp<=C.MasteryMax and xp or 0
  if type(owned[kind])=="table" then
   for key,skin in pairs(C.TowerSkins) do
    if not skin.Global and skin.Currency and owned[kind][key]==true then
     base.OwnedTowerSkins[kind]=base.OwnedTowerSkins[kind] or {}
     base.OwnedTowerSkins[kind][key]=true
    end
   end
  end
  local key=selected[kind]
  if type(key)=="string" and C.ownsTowerSkin(base,kind,key) then base.EquippedSkins[kind]=key end
 end
end
local function normalize(d)
 local base=defaults()
 if type(d)~="table" then return base end
 for k,v in pairs(base) do if type(d[k])==type(v) then base[k]=d[k] end end
 if not C.Maps[base.Map] then base.Map="SkyGarden" end
 base.Loadout=C.copyLoadout(base.Loadout)
 base.Settings=C.copySettings(base.Settings)
 base.Owned.Ember=true
 normalizeCollection(base)
 for _,name in ipairs({"Coins","Gems"}) do
  if base[name]<0 or base[name]%1~=0 then base[name]=0 end
 end
 if not base.Owned[base.Hero] or not C.Heroes[base.Hero] then base.Hero="Ember" end
 if base.Season~=C.Season then base.XP=0; base.Claims={}; base.Season=C.Season end
 return base
end
local passProduct={GamePassId=0,Available=false,PriceRobux=C.PassPriceRobux}
local function passId()
 local id=C.PassGamePassId
 return type(id)=="number" and id==id and id>0 and id<9e15 and id%1==0 and id or 0
end
local function changed(player)
 if P.PassChanged and player.Parent and P.Profiles[player] then P.PassChanged(player) end
end
local function passRuntime(player)
 local id=passId(); local runtime=P.PassRuntime[player]
 if not runtime or runtime.GamePassId~=id then
  runtime={GamePassId=id,Owned=false,Checking=false,Checked=false,RetryAt=0,NextPromptAt=0,PromptUntil=0}
  P.PassRuntime[player]=runtime
 end
 return runtime
end
local function productInfo(force)
 local id=passId()
 if passProduct.GamePassId~=id then passProduct={GamePassId=id,Available=false,PriceRobux=C.PassPriceRobux} end
 local product=passProduct
 if id==0 or product.Checking or (not force and product.CheckedAt and os.clock()-product.CheckedAt<(product.Error and 3 or 60)) then return product end
 product.Checking=true
 local ok,info=pcall(function() return Marketplace:GetProductInfoAsync(id,Enum.InfoType.GamePass) end)
 if passProduct~=product or passId()~=id then return product end
 product.Checking=false; product.CheckedAt=os.clock()
 local price=ok and type(info)=="table" and info.PriceInRobux
 local validPrice=type(price)=="number" and price==price and price>=1 and price<1e9 and price%1==0
 product.Available=ok and type(info)=="table" and info.IsForSale==true and validPrice or false
 product.Error=not ok or type(info)~="table"
 if validPrice then product.PriceRobux=price end
 for player,runtime in pairs(P.PassRuntime) do if runtime.GamePassId==id then changed(player) end end
 return product
end
function P.passState(player)
 local runtime=passRuntime(player); local id=runtime.GamePassId
 local product=passProduct.GamePassId==id and passProduct or nil
 local checking=runtime.Checking or runtime.PurchasingGuard or (product and product.Checking) or false
 local status=id==0 and "Premium purchases are not available yet." or (runtime.Error or (product and product.Error and "Roblox store unavailable. Try again shortly.") or nil)
 return {Owned=id>0 and runtime.Owned==true,Checking=checking,Available=id>0 and product~=nil and product.Available==true,PriceRobux=product and product.PriceRobux or C.PassPriceRobux,GamePassId=id,Prompting=runtime.PromptUntil>os.clock(),Status=status}
end
function P.verifyPass(player,force)
 if not P.Profiles[player] or not player.Parent then return nil,"Profile loading" end
 local runtime=passRuntime(player); local id=runtime.GamePassId
 if id==0 then return false,"Premium purchases are not available yet." end
 if runtime.Checking then return nil,"Checking premium ownership. Try again in a moment." end
 if not force and runtime.Checked and not runtime.Error and os.clock()-(runtime.CheckedAt or 0)<30 then return runtime.Owned end
 if os.clock()<runtime.RetryAt then return nil,runtime.Error or "Try again shortly." end
 runtime.Checking=true; changed(player)
 local profile=P.Profiles[player]
 local ok,owned=pcall(function() return Marketplace:UserOwnsGamePassAsync(player.UserId,id) end)
 if not player.Parent or P.Profiles[player]~=profile or P.PassRuntime[player]~=runtime or passId()~=id then return nil,"Profile changed. Try again." end
 runtime.Checking=false
 if ok and type(owned)=="boolean" then
  runtime.Owned=owned; runtime.Checked=true; runtime.CheckedAt=os.clock(); runtime.Error=nil; runtime.RetryAt=0
 else
  runtime.Error="Could not verify premium ownership. Try again shortly."; runtime.RetryAt=os.clock()+3
 end
 changed(player)
 if runtime.RecheckAfter then
  runtime.RecheckAfter=nil
  task.delay(0,function() if P.PassRuntime[player]==runtime and P.Profiles[player] and player.Parent then P.refreshPass(player,true) end end)
 end
 if not ok or type(owned)~="boolean" then return nil,runtime.Error end
 return owned,owned and "Premium pass active" or "Premium pass required to claim rewards"
end
function P.refreshPass(player,force,attempt)
 if not P.Profiles[player] or not player.Parent then return end
 local runtime=passRuntime(player)
 if runtime.Checking then return end
 task.spawn(function()
  local owned=P.verifyPass(player,force)
  if not player.Parent or P.PassRuntime[player]~=runtime or not P.Profiles[player] then return end
  productInfo(false); changed(player)
  if owned==nil and (attempt or 1)<3 and not runtime.RetryScheduled then
   runtime.RetryScheduled=true
   task.delay(3.1,function()
    if P.PassRuntime[player]==runtime and P.Profiles[player] and player.Parent then runtime.RetryScheduled=false; P.refreshPass(player,true,(attempt or 1)+1) end
   end)
  end
 end)
end
function P.buyPass(player)
 if not P.Profiles[player] or not player.Parent then return false,"Profile loading" end
 local runtime=passRuntime(player); local id=runtime.GamePassId; local now=os.clock()
 if id==0 then return false,"Premium purchases are not available yet." end
 if P.Status[player]~="Cloud save connected" then return false,"Purchases require connected cloud saves. Rejoin to restore saving." end
 if P.CanPurchasePass and not P.CanPurchasePass(player) then return false,"Return to the lobby before purchasing the premium pass." end
 local profile=P.Profiles[player]
 local currency=P.CurrencyRuntime[player]
 if currency and (currency.Buying or currency.PromptUntil>now) then return false,"Finish the current Roblox purchase prompt first." end
 if runtime.PurchasingGuard or runtime.Checking or runtime.PromptUntil>now then return false,"Finish the current Roblox purchase prompt first." end
 if now<runtime.NextPromptAt then return false,"Please wait a moment before opening another purchase prompt." end
 runtime.NextPromptAt=now+5; runtime.PurchasingGuard=true; changed(player)
 local function done(ok,message) runtime.PurchasingGuard=false; changed(player); return ok,message end
 local owned,message=P.verifyPass(player,true)
 if owned==nil then return done(false,message) end
 if owned then return done(false,"You already own the premium pass.") end
 local product=productInfo(true)
 if not player.Parent or P.PassRuntime[player]~=runtime or P.Profiles[player]~=profile or passId()~=id then return done(false,"Profile changed. Try again.") end
 if product.Checking then return done(false,"Checking the Roblox store. Try again in a moment.") end
 if not product.Available then return done(false,"The premium pass is currently unavailable in the Roblox store.") end
 -- Both Marketplace calls yield. Purchase eligibility must still hold now.
 if P.Status[player]~="Cloud save connected" then return done(false,"Purchases require connected cloud saves. Rejoin to restore saving.") end
 if P.CanPurchasePass and not P.CanPurchasePass(player) then return done(false,"Return to the lobby before purchasing the premium pass.") end
 runtime.PromptUntil=os.clock()+120
 local ok=pcall(function() Marketplace:PromptGamePassPurchase(player,id) end)
 if not ok then runtime.PromptUntil=0; return done(false,"Could not open the Roblox purchase prompt. Try again shortly.") end
 return done(true,"Complete your purchase in the Roblox prompt.")
end
function P.clearPass(player) P.PassRuntime[player]=nil end
Marketplace.PromptGamePassPurchaseFinished:Connect(function(player,id,purchased)
 if id~=passId() or id==0 or not P.Profiles[player] or not player.Parent then return end
 local runtime=passRuntime(player); runtime.PromptUntil=0
 if purchased==true then
  -- The event is a signal to re-check Roblox, never proof of ownership itself.
  if runtime.Checking then runtime.RecheckAfter=true
  else P.refreshPass(player,true) end
 end
 changed(player)
end)
local currencyProducts={}
local function validId(id) return type(id)=="number" and id==id and id>0 and id<9e15 and id%1==0 end
local function currencyPack(key)
 if type(key)~="string" or not table.find(C.CurrencyPackOrder,key) then return nil end
 local pack=C.CurrencyPacks[key]
 if type(pack)~="table" or (pack.Currency~="Coins" and pack.Currency~="Gems") or type(pack.Amount)~="number" or pack.Amount~=pack.Amount or pack.Amount<1 or pack.Amount>1e9 or pack.Amount%1~=0 or not validId(pack.ProductId) then return nil end
 for otherKey,other in pairs(C.CurrencyPacks) do if otherKey~=key and type(other)=="table" and other.ProductId==pack.ProductId then return nil end end
 return pack
end
local function packForProduct(id)
 if not validId(id) then return nil end
 for _,key in ipairs(C.CurrencyPackOrder) do local pack=currencyPack(key); if pack and pack.ProductId==id then return pack,key end end
 return nil
end
local function shopChanged(player)
 if P.ShopChanged and player.Parent and P.Profiles[player] then P.ShopChanged(player) end
end
local function currencyRuntime(player)
 local runtime=P.CurrencyRuntime[player]
 if not runtime then runtime={Buying=false,PromptUntil=0,NextPromptAt=0}; P.CurrencyRuntime[player]=runtime end
 return runtime
end
local function currencyProductInfo(key,force)
 local pack=currencyPack(key); if not pack then return nil end
 local product=currencyProducts[key]
 if not product or product.ProductId~=pack.ProductId then
  product={ProductId=pack.ProductId,PriceRobux=pack.PriceRobux,Available=false}; currencyProducts[key]=product
 end
 if product.Checking or (not force and product.CheckedAt and os.clock()-product.CheckedAt<(product.Error and 3 or 60)) then return product end
 product.Checking=true
 for player in pairs(P.CurrencyRuntime) do shopChanged(player) end
 local id=pack.ProductId
 local ok,info=pcall(function() return Marketplace:GetProductInfoAsync(id,Enum.InfoType.Product) end)
 local current=currencyPack(key)
 if not current or current.ProductId~=id or currencyProducts[key]~=product then return product end
 product.Checking=false; product.CheckedAt=os.clock()
 local price=ok and type(info)=="table" and info.PriceInRobux
 local validPrice=type(price)=="number" and price==price and price>=1 and price<1e9 and price%1==0
 product.Available=ok and type(info)=="table" and info.IsForSale==true and validPrice or false
 product.Error=not ok or type(info)~="table"
 if validPrice then product.PriceRobux=price end
 for player in pairs(P.CurrencyRuntime) do shopChanged(player) end
 return product
end
function P.shopState(player)
 local runtime=currencyRuntime(player); local packs={}; local checking=runtime.Buying
 for _,key in ipairs(C.CurrencyPackOrder) do
  local pack=currencyPack(key); local configured=C.CurrencyPacks[key]; local product=pack and currencyProducts[key]
  if product and product.ProductId~=pack.ProductId then product=nil end
  packs[key]={ProductId=pack and pack.ProductId or 0,Available=pack~=nil and product~=nil and product.Available==true,Checking=product and product.Checking==true or false,PriceRobux=product and product.PriceRobux or configured.PriceRobux,Status=not pack and "Coming soon" or (product and product.Error and "Store unavailable. Try again shortly." or nil)}
  checking=checking or packs[key].Checking
 end
 return {Packs=packs,Checking=checking==true,Prompting=runtime.PromptUntil>os.clock()}
end
function P.refreshShop(player)
 if not P.Profiles[player] or not player.Parent then return end
 currencyRuntime(player)
 for _,key in ipairs(C.CurrencyPackOrder) do if currencyPack(key) then task.spawn(function() currencyProductInfo(key,false) end) end end
end
function P.buyCurrency(player,key)
 if not P.Profiles[player] or not player.Parent then return false,"Profile loading" end
 local pack=currencyPack(key); if not pack then return false,"This currency pack is not available yet." end
 if P.Status[player]~="Cloud save connected" then return false,"Purchases require connected cloud saves. Rejoin to restore saving." end
 local eligible=P.CanPurchaseCurrency or P.CanPurchasePass
 if eligible and not eligible(player) then return false,"Return to the lobby before buying currency." end
 local runtime=currencyRuntime(player); local now=os.clock(); local pass=P.PassRuntime[player]
 if runtime.Buying or runtime.PromptUntil>now or (pass and (pass.PurchasingGuard or pass.Checking or pass.PromptUntil>now)) then return false,"Finish the current Roblox purchase prompt first." end
 if now<runtime.NextPromptAt then return false,"Please wait a moment before opening another purchase prompt." end
 runtime.NextPromptAt=now+5; runtime.Buying=true; shopChanged(player)
 local profile=P.Profiles[player]; local id,currency,amount=pack.ProductId,pack.Currency,pack.Amount
 local product=currencyProductInfo(key,true)
 local current=currencyPack(key)
 runtime.Buying=false
 if not player.Parent or P.Profiles[player]~=profile or P.CurrencyRuntime[player]~=runtime or not current or current.ProductId~=id or current.Currency~=currency or current.Amount~=amount then shopChanged(player); return false,"Your shop changed. Try again." end
 if not product or product.Checking or not product.Available then shopChanged(player); return false,"This pack is currently unavailable in the Roblox store." end
 -- The product lookup yields; enforce the purchase policy again at the prompt.
 if P.Status[player]~="Cloud save connected" then shopChanged(player); return false,"Purchases require connected cloud saves. Rejoin to restore saving." end
 if eligible and not eligible(player) then shopChanged(player); return false,"Return to the lobby before buying currency." end
 runtime.PendingProductId=id; runtime.PromptUntil=os.clock()+120
 local ok=pcall(function() Marketplace:PromptProductPurchase(player,id) end)
 if not ok then runtime.PendingProductId=nil; runtime.PromptUntil=0; shopChanged(player); return false,"Could not open the Roblox purchase prompt. Try again shortly." end
 shopChanged(player); return true,"Complete your purchase in the Roblox prompt."
end
Marketplace.PromptProductPurchaseFinished:Connect(function(userId,id,_purchased)
 -- Closing a prompt is UI feedback only. ProcessReceipt is the sole grant path.
 local player=Players:GetPlayerByUserId(userId); local runtime=player and P.CurrencyRuntime[player]
 if runtime and runtime.PendingProductId==id then runtime.PendingProductId=nil; runtime.PromptUntil=0; shopChanged(player) end
end)
function P.clearShop(player) P.CurrencyRuntime[player]=nil end
local function copyData(value)
 if type(value)~="table" then return value end
 local result={}; for key,item in pairs(value) do result[key]=copyData(item) end; return result
end
local function validReceipt(entry,userId)
 return type(entry)=="table" and validId(entry.ProductId) and entry.PlayerId==userId and (entry.Currency=="Coins" or entry.Currency=="Gems") and type(entry.Amount)=="number" and entry.Amount==entry.Amount and entry.Amount>0 and entry.Amount<=1e9 and entry.Amount%1==0
end
local function mergeReceiptLedger(snapshot,saved,userId)
 local result=copyData(snapshot); result.PurchaseReceipts=result.PurchaseReceipts or {}
 local ledger=type(saved)=="table" and saved.PurchaseReceipts or nil
 if ledger~=nil and type(ledger)~="table" then return nil end
 for purchaseId,entry in pairs(ledger or {}) do
  if type(purchaseId)~="string" or not validReceipt(entry,userId) then return nil end
  local known=result.PurchaseReceipts[purchaseId]
  if known then
   if not validReceipt(known,userId) or known.ProductId~=entry.ProductId or known.Currency~=entry.Currency or known.Amount~=entry.Amount then return nil end
  else
   result[entry.Currency]+=entry.Amount; result.PurchaseReceipts[purchaseId]=copyData(entry)
  end
 end
 return result
end
local function applyCommittedReceipts(player,profile,ledger)
 if P.Profiles[player]~=profile then return end
 profile.PurchaseReceipts=profile.PurchaseReceipts or {}
 local applied={}
 for purchaseId,entry in pairs(ledger or {}) do
  if not profile.PurchaseReceipts[purchaseId] and validReceipt(entry,player.UserId) then
   profile[entry.Currency]+=entry.Amount; profile.PurchaseReceipts[purchaseId]=copyData(entry); table.insert(applied,entry)
  end
 end
 if #applied>0 then
  P.refresh(player); shopChanged(player)
  for _,entry in ipairs(applied) do if P.CurrencyGranted then P.CurrencyGranted(player,entry.Currency,entry.Amount) end end
 end
end
function P.processReceipt(receipt)
 local retry=Enum.ProductPurchaseDecision.NotProcessedYet
 if type(receipt)~="table" or not validId(receipt.PlayerId) or not validId(receipt.ProductId) or type(receipt.PurchaseId)~="string" or #receipt.PurchaseId<1 or #receipt.PurchaseId>200 then return retry end
 local pack=packForProduct(receipt.ProductId); if not pack or not store then return retry end
 local player=Players:GetPlayerByUserId(receipt.PlayerId); local profile=player and P.Profiles[player]
 if not profile or P.Status[player]~="Cloud save connected" then return retry end
 local started=os.clock()
 while P.Saving[player] do
  if os.clock()-started>20 then return retry end
  task.wait(.05)
 end
 if not player.Parent or P.Profiles[player]~=profile or P.Status[player]~="Cloud save connected" then return retry end
 P.Saving[player]=true
 local snapshot=copyData(profile)
 local id=receipt.PurchaseId
 local entry={ProductId=receipt.ProductId,PlayerId=receipt.PlayerId,Currency=pack.Currency,Amount=pack.Amount,GrantedAt=os.time()}
 local ok,result=pcall(function()
  return store:UpdateAsync("u_"..player.UserId,function(old)
   if type(old)~="table" or not old.Lock or old.Lock.ID~=session then return nil end
   local data=mergeReceiptLedger(snapshot,old.Data,player.UserId); if not data then return nil end
   local prior=data.PurchaseReceipts[id]
   if prior then
    if not validReceipt(prior,player.UserId) or prior.ProductId~=receipt.ProductId then return nil end
   else data[entry.Currency]+=entry.Amount; data.PurchaseReceipts[id]=copyData(entry) end
   return {Data=data,Lock={ID=session,Expires=os.time()+180}}
  end)
 end)
 if ok and result and result.Data and result.Data.PurchaseReceipts and result.Data.PurchaseReceipts[id] then applyCommittedReceipts(player,profile,result.Data.PurchaseReceipts) end
 P.Saving[player]=nil
 if not ok or not result or not result.Data or not result.Data.PurchaseReceipts or not result.Data.PurchaseReceipts[id] then return retry end
 if not player.Parent or P.Profiles[player]~=profile or P.Status[player]~="Cloud save connected" then return retry end
 local runtime=P.CurrencyRuntime[player]
 if runtime and runtime.PendingProductId==receipt.ProductId then runtime.PendingProductId=nil; runtime.PromptUntil=0; shopChanged(player) end
 return Enum.ProductPurchaseDecision.PurchaseGranted
end
Marketplace.ProcessReceipt=P.processReceipt
function P.load(player)
 if P.Profiles[player] then return end
 P.Status[player]="Loading"
 local profile
 if RunService:IsStudio() then
  profile=defaults(); P.Status[player]="Studio session • saves disabled"
 else
  local ok,result=pcall(function()
   return store:UpdateAsync("u_"..player.UserId,function(old)
    old=type(old)=="table" and old or {}
    if old.Lock and old.Lock.ID~=session and (old.Lock.Expires or 0)>os.time() then return nil end
    return {Data=normalize(old.Data),Lock={ID=session,Expires=os.time()+180}}
   end)
  end)
  if ok and result and result.Lock and result.Lock.ID==session then
   profile=normalize(result.Data); P.Status[player]="Cloud save connected"
  else
   profile=defaults(); P.Status[player]="Temporary session • cloud save unavailable"
   warn("BalloonRivals: profile unavailable; using unsaved session for "..player.UserId)
  end
 end
 if not player.Parent then return end
 P.Profiles[player]=profile
 local stats=Instance.new("Folder"); stats.Name="leaderstats"; stats.Parent=player
 for _,name in ipairs({"Rating","Wins","Coins"}) do
  local val=Instance.new("IntValue"); val.Name=name; val.Value=profile[name]; val.Parent=stats
 end
 P.refreshPass(player,true); P.refreshShop(player)
end
function P.refresh(player)
 local d=P.Profiles[player]; if not d then return end
 local stats=player:FindFirstChild("leaderstats")
 if stats then for _,v in ipairs(stats:GetChildren()) do v.Value=d[v.Name] or 0 end end
end
function P.save(player,release)
 local started=os.clock()
 while P.Saving[player] do
  if os.clock()-started>20 then return false end
  task.wait(.05)
 end
 local d=P.Profiles[player]
 if not d or P.Status[player]~="Cloud save connected" then return true end
 P.Saving[player]=true
 -- Freeze a snapshot before yielding, so a later reward cannot mutate the write.
 local snapshot=HttpService:JSONDecode(HttpService:JSONEncode(d))
 local ok,result=pcall(function()
  return store:UpdateAsync("u_"..player.UserId,function(old)
   if type(old)~="table" or not old.Lock or old.Lock.ID~=session then return nil end
   local merged=mergeReceiptLedger(snapshot,old.Data,player.UserId); if not merged then return nil end
   return {Data=merged,Lock=not release and {ID=session,Expires=os.time()+180} or nil}
  end)
 end)
 if ok and result and result.Data then applyCommittedReceipts(player,d,result.Data.PurchaseReceipts) end
 P.Saving[player]=nil
 if not ok or not result then warn("BalloonRivals: save failed for "..player.UserId) end
 return ok and result~=nil
end
function P.claim(player,tier)
 local d=P.Profiles[player]
 if not d or type(tier)~="number" or tier%1~=0 or tier<1 or tier>C.PassTiers then return false,"Invalid tier" end
 local key=tostring(tier)
 if d.Claims[key] then return false,"Already claimed" end
 if d.XP<tier*C.PassXP then return false,"Earn more season XP" end
 local owned,message=P.verifyPass(player,true)
 if owned~=true then return false,message or "Premium pass required to claim rewards" end
 -- Ownership checks yield. Re-check the authoritative profile and tier after them.
 if P.Profiles[player]~=d then return false,"Profile changed. Try again." end
 if P.Status[player]=="Transferring profile" then return false,"Joining your arena. Claim rewards after arrival." end
 if d.Claims[key] then return false,"Already claimed" end
 if d.XP<tier*C.PassXP then return false,"Earn more season XP" end
 local reward=C.reward(tier)
 d.Claims[key]=true
 if reward.Kind=="Hero" then
  if d.Owned.Orbit then d.Gems+=100 else d.Owned.Orbit=true end
 else d[reward.Kind]+=reward.Amount end
 P.refresh(player); return true,reward.Label.." claimed!"
end
function P.transfer(player)
 if P.Status[player]~="Cloud save connected" or P.TransferPending[player] then return false end
 P.TransferPending[player]=true
 if not P.save(player,true) then P.TransferPending[player]=nil; return false end
 P.Status[player]="Transferring profile"
 return true
end
function P.resume(player)
 if P.Status[player]~="Transferring profile" then return end
 local ok,result=pcall(function()
  return store:UpdateAsync("u_"..player.UserId,function(old)
   if type(old)~="table" then return nil end
   if old.Lock and old.Lock.ID~=session and old.Lock.Expires>os.time() then return nil end
   return {Data=old.Data,Lock={ID=session,Expires=os.time()+180}}
  end)
 end)
 P.Status[player]=ok and result and "Cloud save connected" or "Temporary session • cloud save unavailable"
 P.TransferPending[player]=nil
end
function P.settings(player,value)
 local profile=P.Profiles[player]
 if not profile then return false,"Profile loading" end
 if P.TransferPending[player] or P.Status[player]=="Transferring profile" then
  return false,"Joining your arena. Update settings after arrival."
 end
 if not C.validSettings(value) then return false,"Invalid settings or conflicting keybinds" end
 profile.Settings=C.copySettings(value)
 return true,"Settings updated"
end
function P.hero(player,key)
 local d=P.Profiles[player]; local h=C.Heroes[key]
 if not d or not h then return false,"Unknown hero" end
 if not d.Owned[key] then
  if d.Gems<h.Cost then return false,"Need "..h.Cost.." gems" end
  d.Gems-=h.Cost; d.Owned[key]=true
 end
 d.Hero=key; return true,h.Name.." equipped"
end
function P.map(player,key)
 local d=P.Profiles[player]; local m=C.Maps[key]
 if not d or not m then return false,"Unknown map" end
 d.Map=key; return true,m.Name.." selected for solo play"
end
local function equipSkin(player,kind,key,buy)
 local d=P.Profiles[player]; if not d then return false,"Profile loading" end
 if P.TransferPending[player] or P.Status[player]=="Transferring profile" then return false,"Joining your arena" end
 if kind and key=="Default" then
  d.EquippedSkins[kind]=nil
  return true,C.Towers[kind].Name.." uses your default style"
 end
 local skin=C.TowerSkins[key]
 if not skin or (not kind and not skin.Global) then return false,"Unknown skin" end
 local owned=skin.Global and d.OwnedSkins[key] or C.ownsTowerSkin(d,kind,key)
 if not owned then
  if skin.XP then return false,"Requires "..skin.XP.." mastery XP on "..C.Towers[kind].Name end
  if buy~=true or not skin.Currency then return false,"Confirm your purchase first" end
  if d[skin.Currency]<skin.Price then return false,"Need "..skin.Price.." "..skin.Currency end
  -- The debit and unlock share one non-yielding mutation and one saved profile.
  d[skin.Currency]-=skin.Price
  if skin.Global then d.OwnedSkins[key]=true
  else
   d.OwnedTowerSkins[kind]=d.OwnedTowerSkins[kind] or {}
   d.OwnedTowerSkins[kind][key]=true
  end
 end
 if kind then d.EquippedSkins[kind]=key else d.Skin=key end
 P.refresh(player)
 return true,C.skinName(kind,key).." equipped"
end
function P.towerSkin(player,kind,key,buy)
 if type(kind)~="string" or not C.Towers[kind] or type(key)~="string" then return false,"Unknown troop or skin" end
 return equipSkin(player,kind,key,buy)
end
function P.skin(player,key,buy)
 -- Existing global trims remain available to all towers without an override.
 return equipSkin(player,nil,key,buy)
end
function P.awardMastery(player,rounds)
 local d=P.Profiles[player]
 local earned,unlocked,bonus={},{},{Coins=0,Gems=0}
 for _,kind in ipairs(C.TowerOrder) do
  local active=rounds and rounds[kind] or 0
  if active>0 then
   local before=d.Mastery[kind]
   local after=math.min(C.MasteryMax,before+active*C.MasteryPerRound)
   if after>before then
    earned[kind]=after-before; d.Mastery[kind]=after
    for level=C.masteryLevel(before)+1,C.masteryLevel(after) do
     local reward=C.MasteryRewards[level]
     if reward.Skin then unlocked[kind]=reward.Skin
     else bonus[reward.Currency]+=reward.Amount end
    end
   end
  end
 end
 d.Coins+=bonus.Coins; d.Gems+=bonus.Gems
 return earned,unlocked,bonus
end
task.spawn(function()
 while task.wait(60) do for player in pairs(P.Profiles) do task.spawn(P.save,player,false) end end
end)
game:BindToClose(function()
 local pending=0
 for player in pairs(P.Profiles) do pending+=1; task.spawn(function() P.save(player,true); pending-=1 end) end
 local deadline=os.clock()+25
 while pending>0 and os.clock()<deadline do task.wait(.1) end
end)
return P

-- Global rating queue. MemoryStore records, not client teleport data, authorize matches.
-- Studio uses the server's deterministic local queue instead.
local Players=game:GetService("Players")
local RunService=game:GetService("RunService")
local MemoryStore=game:GetService("MemoryStoreService")
local Teleport=game:GetService("TeleportService")
local Http=game:GetService("HttpService")
local C=require(game.ReplicatedStorage.BalloonRivals.Config)
local M={Enabled=C.CrossServerMatchmaking and not RunService:IsStudio() and game.PlaceId>0,Waiting={},Arrivals={},Pending={}}
local tickets,records
if M.Enabled then
 tickets=MemoryStore:GetSortedMap("BR_RankedQueue_v1")
 records=MemoryStore:GetHashMap("BR_RankedRecords_v1")
end
local notify,matched,profiles,localQueue
local function attempt(fn)
 local ok,value=pcall(fn)
 if not ok then warn("BalloonRivals matchmaking: "..tostring(value)) end
 return ok,value
end
function M.cancel(player)
 local entry=M.Waiting[player]; M.Waiting[player]=nil
 M.Pending[player]=nil
 for id,lobby in pairs(M.Arrivals) do
  lobby.Players[player.UserId]=nil
  if not next(lobby.Players) then M.Arrivals[id]=nil end
 end
 if entry and M.Enabled then task.spawn(function()
  attempt(function() tickets:UpdateAsync(tostring(player.UserId),function(old)
   if old and old.Token==entry.Token then old.State="Cancelled"; return old end
   return nil
  end,3) end)
 end) end
end
function M.add(player,rating)
 if not M.Enabled then return end
 M.Waiting[player]={Token=Http:GenerateGUID(false),Rating=rating,Created=os.time()}
end
local function sendToMatch(player,entry,assignment)
 if M.Waiting[player]~=entry or not player.Parent then return end
 M.Waiting[player]=nil; localQueue[player]=nil
 if not profiles.transfer(player) then notify(player,"Cloud save unavailable. Please rejoin before ranked play."); return end
 notify(player,"Rival found! Joining your private arena...")
 local options=Instance.new("TeleportOptions")
 options.ReservedServerAccessCode=assignment.Code
 options:SetTeleportData({BalloonMatch=assignment.Match})
 local ok=attempt(function() Teleport:TeleportAsync(game.PlaceId,{player},options) end)
 if not ok then profiles.resume(player); notify(player,"Teleport failed. Your rating is unchanged; queue again.") end
end
local function lead()
 local now=os.time()
 local ok,lock=attempt(function() return records:UpdateAsync("Leader",function(old)
  if not old or old.Until<=now or old.Job==game.JobId then return {Job=game.JobId,Until=now+12} end
  return nil
 end,15) end)
 if not ok or not lock or lock.Job~=game.JobId then return end
 local got,entries=attempt(function() return tickets:GetRangeAsync(Enum.SortDirection.Ascending,40) end)
 if not got then return end
 local used={}
 for i,entry in ipairs(entries) do
  local a=entry.value
  if a.State=="Queued" and a.Updated>now-25 and not used[a.UserId] then
   local best,bestDiff
   for j=i+1,#entries do
    local b=entries[j].value
    local diff=math.abs(a.Rating-b.Rating)
    if b.State=="Queued" and b.Updated>now-25 and not used[b.UserId] and diff<=150+(now-a.Created)*15 and (not bestDiff or diff<bestDiff) then best=b; bestDiff=diff end
   end
   if best then
    local b=best; used[a.UserId]=true; used[b.UserId]=true
    local match=Http:GenerateGUID(false)
    local claimed={}
    for _,person in ipairs({a,b}) do
     local success,result=attempt(function() return tickets:UpdateAsync(tostring(person.UserId),function(old)
      if old and old.Token==person.Token and old.State=="Queued" then old.State="Claimed"; old.Match=match; old.ClaimUntil=now+20; return old,old.Created end
      return nil
     end,40) end)
     if success and result and result.Match==match then table.insert(claimed,person) end
    end
    if #claimed==2 then
     local reserved,code,privateId=pcall(function() return Teleport:ReserveServerAsync(game.PlaceId) end)
     if reserved then
      local saved=attempt(function() records:SetAsync("match_"..match,{Players={a.UserId,b.UserId},PrivateId=privateId,Expires=now+150},180) end)
      if saved then
       for _,person in ipairs(claimed) do
        local published=false
        for _=1,3 do
         local success=attempt(function() records:SetAsync("player_"..person.UserId,{Token=person.Token,Match=match,Code=code,Expires=now+90},100) end)
         if success then published=true; break end
        end
        if published then attempt(function() tickets:RemoveAsync(tostring(person.UserId)) end) end
       end
      end
     else warn("BalloonRivals: reserve server failed: "..tostring(code)) end
    else
     for _,person in ipairs(claimed) do attempt(function() tickets:UpdateAsync(tostring(person.UserId),function(old)
      if old and old.Match==match then old.State="Queued"; old.Match=nil; return old,old.Created end
      return nil
     end,60) end) end
    end
   end
  end
 end
end
function M.arrive(player)
 if not M.Enabled or game.PrivateServerId=="" then return false end
 if profiles.Status[player]~="Cloud save connected" then notify(player,"Ranked match requires a loaded cloud profile. Please rejoin."); return false end
 local data=player:GetJoinData().TeleportData
 local id=type(data)=="table" and data.BalloonMatch
 if type(id)~="string" or #id>80 then return false end
 local ok,record=attempt(function() return records:GetAsync("match_"..id) end)
 if not ok or not record or record.Expires<os.time() or record.PrivateId~=game.PrivateServerId then return false end
 if not table.find(record.Players,player.UserId) then return false end
 local lobby=M.Arrivals[id]
 if not lobby then lobby={Players={},Record=record}; M.Arrivals[id]=lobby end
 lobby.Players[player.UserId]=player
 M.Pending[player]=true
 notify(player,"Arena ready. Waiting for your rival to arrive...")
 local a,b=lobby.Players[record.Players[1]],lobby.Players[record.Players[2]]
 if a and b and a.Parent and b.Parent and not lobby.Started then lobby.Started=true; M.Pending[a]=nil; M.Pending[b]=nil; matched(a,b,true); M.Arrivals[id]=nil end
 task.delay(65,function()
  if player.Parent and not lobby.Started then
   lobby.Players[player.UserId]=nil
   M.Pending[player]=nil
   if not next(lobby.Players) then M.Arrivals[id]=nil end
   notify(player,"Your rival did not arrive. No rating was changed. You can queue again.")
  end
 end)
 return true
end
function M.start(profileModule,queue,notice,create)
 profiles=profileModule; localQueue=queue; notify=notice; matched=create
 if not M.Enabled then return end
 Teleport.TeleportInitFailed:Connect(function(player)
  profiles.resume(player)
  notify(player,"Travel interrupted. Your rating is unchanged; try the queue again.")
 end)
 task.spawn(function()
  while task.wait(3) do
   for player,entry in pairs(M.Waiting) do
    if not player.Parent or not localQueue[player] then M.cancel(player) else
     local ok,assignment=attempt(function() return records:GetAsync("player_"..player.UserId) end)
     if ok and assignment and assignment.Token==entry.Token and assignment.Expires>os.time() then
      task.spawn(sendToMatch,player,entry,assignment)
     else
      attempt(function() tickets:UpdateAsync(tostring(player.UserId),function(old)
       if old and old.Token==entry.Token and old.State=="Claimed" and (old.ClaimUntil or 0)>os.time() then return old,old.Created end
       return {UserId=player.UserId,Rating=entry.Rating,Token=entry.Token,Created=entry.Created,Updated=os.time(),State="Queued",Job=game.JobId},entry.Created
      end,60) end)
     end
    end
   end
   lead()
  end
 end)
end
return M

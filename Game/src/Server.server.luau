local Players=game:GetService("Players")
Players.CharacterAutoLoads=false -- Strategy camera; no avatar respawn loop.
local RS=game:GetService("ReplicatedStorage")
local RunService=game:GetService("RunService")
local Debris=game:GetService("Debris")
local root=RS:WaitForChild("BalloonRivals")
local C=require(root.Config)
local V=require(root.Visuals)
local Profiles=require(script.Parent.Profile)
local Matchmaking=require(script.Parent.Matchmaking)
-- Keep the editable map visible in Studio, then store it before creating live arenas.
local template=workspace:FindFirstChild("ArenaTemplate")
if template then template.Name="SkyGarden"; template.Parent=game.ServerStorage.MapTemplates end
local remote=root.Action
local stateEvent=root.State
local games,byPlayer,queue,rate={}, {}, {}, {}
local nextGame,nextTower,nextEnemy,nextSend=0,0,0,0
local function notify(p,msg)
 if p and p.Parent then stateEvent:FireClient(p,{Notice=msg}) end
end
local function finite(n) return type(n)=="number" and n==n and math.abs(n)<1e7 end
local function newSide(player)
 local d=player and Profiles.Profiles[player]
 local skins={}
 for _,kind in ipairs(C.TowerOrder) do skins[kind]=C.skinFor(d,kind) end
 return {Skins=skins,MasteryRounds={},LastUsedRound={},
  TowerBoosts=C.BoostCharges,EnemyBoosts=C.BoostCharges,TowerBoostUntil=0,EnemyBoostUntil=0,Loadout=C.copyLoadout(d and d.Loadout),Player=player,Name=player and player.DisplayName or "SENTINEL AI",Hero=d and d.Hero or "Ember",Cash=C.StartCash,Eco=C.StartEco,FarmEarned=0,DropEco=0,HeroPlaced=false,HeroLevel=1,HeroXP=0,HeroNext=0,Reveal=0,Gravity=0,Stop=0,LifeCap=C.StartLives,Lives=C.StartLives,Towers={},Balloons={},AliveCount=0,DeferredChildren={},Pending={},SendQueue={},Launches={},RushDamage=0,Pops=0,Sent=0,Ability=0,Freeze=0,Haste=0,Shield=0,SendAt=0,ActiveActions=0}
end
local function markTowerUse(s,kind,round)
 -- Every copy of this kind shares one credit per round, even after selling.
 if not s.Player or s.LastUsedRound[kind]==round then return end
 s.LastUsedRound[kind]=round
 s.MasteryRounds[kind]=(s.MasteryRounds[kind] or 0)+1
end
local function sacrificeQuote(s,t)
 local stage=t.Ascension or 0; local nextStage=C.Ascensions[stage+1]
 if not nextStage then return nil end
 local q={Name=nextStage.Name,Stage=stage+1,Fee=nextStage.Fee,Required=nextStage.Required,Value=0,Count=0,Consumed={}}
 local roles,keys={},{tostring(t.Id),tostring(stage),tostring(t.Spent)}
 for id,other in pairs(s.Towers) do
  if id~=t.Id and not C.Towers[other.Kind].Sacrifice and (other.X-t.X)^2+(other.Z-t.Z)^2<=C.SacrificeRadius^2 then
   q.Value+=other.Spent; q.Count+=1; roles[C.Towers[other.Kind].Role]=true
   table.insert(q.Consumed,{Id=id,Name=C.Towers[other.Kind].Name,Value=other.Spent})
  end
 end
 table.sort(q.Consumed,function(a,b) return a.Id<b.Id end)
 for _,item in ipairs(q.Consumed) do table.insert(keys,item.Id..":"..item.Value) end
 local diversity=0; for _ in pairs(roles) do diversity+=1 end
 q.Bonus=1+math.max(0,diversity-1)*.15
 q.Stats=C.stats(t.Kind,t.A,t.B,stage+1,math.max(t.SacrificeBonus or 1,q.Bonus))
 q.Key=table.concat(keys,"/"); return q
end
local function world(g,side,x,z,y) return Vector3.new(C.Centers[side]+x,y or 1,g.Offset+z) end
local function point(g,side,d,height,routeKind)
 local path=routeKind=="BossSend" and g.Map.BossSendPath or (routeKind=="Send" and g.Map.SendPath) or g.Map.Path
 local lengths=routeKind=="BossSend" and g.BossSendLengths or (routeKind=="Send" and g.SendLengths) or g.Lengths
 for i,len in ipairs(lengths) do
  if d<=len then
   local a,b=path[i],path[i+1]; local t=d/len
   return world(g,side,a[1]+(b[1]-a[1])*t,a[2]+(b[2]-a[2])*t,height or 4)
  end
  d-=len
 end
 local p=path[#path]; return world(g,side,p[1],p[2],height or 4)
end
local function profileState(p)
 -- Only copy the outer record. The receipt ledger stays on the server, with
 -- no per-frame serialization of a player's growing purchase history.
 local profile=Profiles.Profiles[p]
 local data=profile and table.clone(profile)
 if data then data.PurchaseReceipts=nil end
 return {Data=data,SaveStatus=Profiles.Status[p] or "Loading profile",Pass=Profiles.passState(p),Shop=Profiles.shopState(p)}
end
local function activeHeroStats(s)
 -- Level-one passives are neutral. An undeployed hero cannot grant unlocked perks.
 return C.heroStats(s.Hero,s.HeroPlaced and s.HeroLevel or 1)
end
local function pruneSendQueue(s)
 for i=#s.SendQueue,1,-1 do
  if s.SendQueue[i].Remaining<=0 then table.remove(s.SendQueue,i) end
 end
end
local function sendQueueState(s,now)
 pruneSendQueue(s)
 local entries={}
 for _,batch in ipairs(s.SendQueue) do
  -- Scheduled time alone does not mean a pack left the queue. A crowded
  -- lane can pause the front pack, even after part of it has launched.
  local status=batch.Blocked and "Waiting" or (batch.Remaining<batch.Count and "Sending" or "Queued")
  table.insert(entries,{Id=batch.Id,Name=batch.Name,Tier=batch.Tier,Count=batch.Count,Remaining=batch.Remaining,
   Status=status,StartsIn=math.max(0,batch.StartsAt-now),Duration=batch.Duration,
   Progress=1-batch.Remaining/batch.Count,Flags=batch.Flags})
 end
 return entries
end
-- The effect and its recharge share a server clock, independently for each button.
-- Until == 0 is an unused charge, including during the first seconds of a server.
local function boostWait(s,kind,now)
 local finish=s[kind.."Until"]
 if finish==0 then return 0 end
 return math.max(0,math.ceil(finish+C.BoostCooldown-now))
end
local function useBoost(g,s,kind,now)
 if g.Phase~="Battle" then return false,"Boosts open when round 1 starts" end
 if now<s[kind.."Until"] then return false,"This boost is already active" end
 local count=kind.."s"
 if s[count]<=0 then return false,"No boosts remaining this match" end
 local wait=boostWait(s,kind,now)
 if wait>0 then return false,"Boost ready in "..wait.."s" end
 s[count]-=1
 s[kind.."Until"]=now+C.BoostDuration
 s.ActiveActions+=1
 return true
end
-- Only batches that have actually entered this lane are visible to its defender.
-- Keep four seconds of launches, never the rival's private purchase queue.
local function recordLaunch(s,batch,now)
 local history=s.Launches
 while history[1] and now-history[1].At>=4 do table.remove(history,1) end
 table.insert(history,{At=now,Tier=batch.Tier,Flags=batch.Flags,Tight=batch.Tight})
end
local function incomingRush(me,op,now)
 local boost=math.max(0,math.ceil(op.EnemyBoostUntil-now))
 local count,boss,camo,regen,fortified,tight=0,nil,false,false,false,false
 for _,launch in ipairs(me.Launches) do
  if now-launch.At<4 then
   count+=1
   if C.Balloons[launch.Tier].Boss then boss=launch.Tier end
   camo=camo or launch.Flags.Camo; regen=regen or launch.Flags.Regen
   fortified=fortified or launch.Flags.Fortified; tight=tight or launch.Tight
  end
 end
 if count==0 then
  if boost==0 then return end
  for _,b in ipairs(me.Balloons) do
   if b.Sent and not b.Dead then return {Boost=boost} end
  end
 elseif count>=3 or boss or camo or regen or fortified or tight or boost>0 then
  return {Count=count,Boss=boss,Camo=camo,Regen=regen,Fortified=fortified,Tight=tight,Boost=boost}
 end
end
local function sendState(p)
 if not p.Parent then return end
 local payload=profileState(p)
 payload.Queued=queue[p]~=nil
 payload.MatchmakingScope=Matchmaking.Enabled and "Global" or "Local"
 if queue[p] then payload.QueueTime=math.floor(os.clock()-queue[p]) end
 local g=byPlayer[p]
 if g then
  local side=g.Sides[1].Player==p and 1 or 2
  local me,op=g.Sides[side],g.Sides[3-side]
  local towers={}; local farms=0; local farmNext=math.huge
  for _,t in pairs(me.Towers) do if C.Towers[t.Kind].Farm then farms+=1; farmNext=math.min(farmNext,math.max(0,t.Next-os.clock())) end end
  for id,t in pairs(me.Towers) do table.insert(towers,{Id=id,Kind=t.Kind,A=t.A,B=t.B,Spent=t.Spent,SellValue=C.sellValue(t.Spent),X=t.X,Z=t.Z,FlightMode=t.FlightMode,Pops=t.Pops,TargetMode=t.TargetMode or "First",Earned=t.Earned or 0,Ascension=t.Ascension or 0,Bonus=t.SacrificeBonus or 1,Sacrifice=C.Towers[t.Kind].Sacrifice and sacrificeQuote(me,t) or nil}) end
  local heroStats=activeHeroStats(me)
  local now=os.clock()
  payload.Match={TowerBoostReadyIn=boostWait(me,"TowerBoost",now),EnemyBoostReadyIn=boostWait(me,"EnemyBoost",now),
   IncomingRush=g.Phase=="Battle" and incomingRush(me,op,now) or nil,
   RushDamage=math.floor(me.RushDamage+.5),RivalRushDamage=math.floor(op.RushDamage+.5),
   OpponentTowerBoostRemaining=math.max(0,math.ceil(op.TowerBoostUntil-now)),
   SendQueue=sendQueueState(me,now),HeroPlaced=me.HeroPlaced,HeroCost=C.Heroes[me.Hero].MatchCost,HeroX=me.HeroX,HeroZ=me.HeroZ,HeroRange=C.heroStats(me.Hero,me.HeroLevel).AttackRange,Ready=me.Ready==true,OpponentReady=op.Ready==true,UserId=p.UserId,Username=p.Name,OpponentUserId=op.Player and op.Player.UserId or 0,OpponentUsername=op.Player and op.Player.Name or "SENTINEL AI",TowerBoosts=me.TowerBoosts,EnemyBoosts=me.EnemyBoosts,TowerBoostRemaining=math.max(0,math.ceil(me.TowerBoostUntil-now)),EnemyBoostRemaining=math.max(0,math.ceil(me.EnemyBoostUntil-now)),Loadout=me.Loadout,Id=g.Id,Side=side,Offset=g.Offset,Phase=g.Phase,Round=g.Round,Time=math.max(0,math.ceil(g.Timer)),Cash=math.floor(me.Cash),Eco=me.Eco,Lives=me.Lives,OpponentLives=op.Lives,Opponent=op.Name,Hero=me.Hero,Ability=math.max(0,math.ceil(me.Ability-os.clock())),Towers=towers,Pops=me.Pops,Sent=me.Sent,Ranked=g.Ranked,Result=g.Results and g.Results[p],OpponentHero=op.Hero,Map=g.MapKey,Haste=math.max(0,math.ceil(me.Haste-os.clock())),Shield=math.max(0,math.ceil(me.Shield-os.clock())),IncomeIn=g.Phase=="Build" and C.IncomeInterval or math.max(0,C.IncomeInterval-g.Income),FarmCount=farms,FarmEarned=me.FarmEarned,FarmNext=farms>0 and farmNext or 0,HeroLevel=me.HeroLevel,HeroXP=me.HeroXP,HeroXPNeeded=C.heroXPNeeded(me.HeroLevel),HeroTrainCost=C.heroTrainingCost(me.HeroLevel),RangeAura=heroStats.RangeAura,DamageAura=heroStats.DamageAura,SpeedAura=heroStats.SpeedAura,EcoPayout=math.floor(me.Eco*heroStats.EcoMultiplier),LifeCap=me.LifeCap+heroStats.MaxLivesBonus,OpponentHeroLevel=op.HeroLevel,OpponentLifeCap=op.LifeCap+activeHeroStats(op).MaxLivesBonus}
 end
 stateEvent:FireClient(p,payload)
end
Profiles.PassChanged=sendState
Profiles.ShopChanged=sendState
Profiles.CurrencyGranted=function(p,currency,amount) notify(p,"Purchase delivered: +"..amount.." "..currency) end
Profiles.CanPurchasePass=function(p)
 return p.Parent~=nil and Profiles.Status[p]=="Cloud save connected" and byPlayer[p]==nil and queue[p]==nil and not (Matchmaking.Pending and Matchmaking.Pending[p])
end
Profiles.CanPurchaseCurrency=Profiles.CanPurchasePass
local function fx(g,a,b,color,radius,style,extra)
 local payload={From=a,To=b,Color=color,Radius=radius,Offset=g.Offset,Style=style}
 if extra then for key,value in pairs(extra) do payload[key]=value end end
 for _,side in ipairs(g.Sides) do if side.Player and side.Player.Parent then root.Effect:FireClient(side.Player,payload) end end
end
local function addHeroXP(g,side,amount)
 if not side.HeroPlaced or side.HeroLevel>=20 then return end
 side.HeroXP+=amount
 while side.HeroLevel<20 and side.HeroXP>=C.heroXPNeeded(side.HeroLevel) do
  side.HeroXP-=C.heroXPNeeded(side.HeroLevel); side.HeroLevel+=1
  if side.HeroModel then V.refreshHero(side.HeroModel,side.Hero,side.HeroLevel) end
  local perk=C.HeroMilestones[side.Hero][side.HeroLevel]
  notify(side.Player,C.Heroes[side.Hero].Name.." LEVEL "..side.HeroLevel..(perk and (" • "..perk.Name) or ""))
 end
 if side.HeroLevel>=20 then side.HeroXP=0 end
end
local function planarDistance(a,b)
 local dx,dz=a.X-b.X,a.Z-b.Z
 return math.sqrt(dx*dx+dz*dz)
end
local function prefer(t,a,b,origin)
 local mode=t.TargetMode or "First"
 if mode=="Strongest" and a.Strength~=b.Strength then return a.Strength>b.Strength end
 if mode=="Close" then local center=origin or t.Pos; local da,db=planarDistance(a.Pos,center),planarDistance(b.Pos,center); if math.abs(da-db)>.001 then return da<db end end
 local pa,pb=a.Distance-(a.RouteTotal or 0),b.Distance-(b.RouteTotal or 0)
 if pa~=pb then return mode=="Last" and pa<pb or (mode~="Last" and pa>pb) end
 return a.Id<b.Id
end
local function enemyAttributes(b,side)
 b.Model:SetAttribute("HP",b.HP); b.Model:SetAttribute("MaxHP",b.MaxHP)
 b.Model:SetAttribute("RushSpeed",b.RushSpeed); b.Model:SetAttribute("Sent",b.Sent==true); b.Model:SetAttribute("Tier",b.Tier)
 b.Model:SetAttribute("Side",side); b.Model:SetAttribute("Camo",b.Camo==true); b.Model:SetAttribute("Fortified",b.Fortified==true); b.Model:SetAttribute("Regen",b.Regen==true)
 b.Model:SetAttribute("RegrowCap",b.RegrowCap); b.Model:SetAttribute("RegrowDepth",#b.RegrowPath)
 b.Model:SetAttribute("RouteKind",b.RouteKind); b.Model:SetAttribute("RouteDistance",b.Distance); b.Model:SetAttribute("RouteLength",b.RouteTotal)
end
local function makeEnemy(g,side,tier,sent,flags,distance,bornAt,routeKind)
 local d=C.Balloons[tier]; flags=C.childFlags(nil,tier,flags)
 routeKind=routeKind or (sent and d.Boss and g.Map.BossSendPath and "BossSend" or (sent and "Send" or "Natural"))
 nextEnemy+=1
 local hp=C.shellHP(tier,flags.Fortified); local height=d.Boss and 14+(d.Size or 1)*3 or 4
 return {BornAt=bornAt,Id=nextEnemy,Height=height,Tier=tier,HP=hp,MaxHP=hp,Strength=C.rbe(tier,flags,hp),Camo=flags.Camo,Regen=flags.Regen,Fortified=flags.Fortified,LastHit=-math.huge,NextRegrow=os.clock()+C.RegrowDelay,RegrowCap=not d.Boss and tier or nil,RegrowPath={},RewardLedger={},RewardKey="root",RouteKind=routeKind,RouteTotal=routeKind=="BossSend" and g.BossSendTotal or (routeKind=="Send" and (g.SendTotal or g.Total)) or g.Total,Distance=distance or 0,Pos=point(g,side,distance or 0,height,routeKind),SlowUntil=0,Dead=false,Sent=sent}
end
local function attachEnemy(g,s,b)
 if s.AliveCount>=C.LaneCapacity then return false end
 b.Model=V.balloon(g.Enemies,b.Tier,b.Pos,{Camo=b.Camo,Regen=b.Regen,Fortified=b.Fortified})
 b.Materialized=true; enemyAttributes(b,s.Side)
 table.insert(s.Balloons,b); s.AliveCount+=1
 return true
end
local function spawn(g,side,tier,sent,flags,startDistance,bornAt,rushSpeed)
 local s=g.Sides[side]
 if s.AliveCount>=C.LaneCapacity or #s.DeferredChildren>0 then return false end
 local enemy=makeEnemy(g,side,tier,sent,flags,startDistance,bornAt)
 enemy.RushSpeed=rushSpeed
 return attachEnemy(g,s,enemy)
end
local inheritedEffects={"RushSpeed","SlowUntil","PoisonUntil","PoisonDamage","PoisonTick","PoisonTower","BurnUntil","BurnDamage","BurnTick","LastHit","NextRegrow"}
local function splitChild(g,s,b,tier,index)
 local flags=C.childFlags(b.Tier,tier,{Camo=b.Camo,Regen=b.Regen,Fortified=b.Fortified})
 local child=makeEnemy(g,s.Side,tier,b.Sent,flags,math.max(0,b.Distance-(index-1)*.55),os.clock(),b.RouteKind)
 child.RewardLedger=b.RewardLedger; child.RewardKey=b.RewardKey.."."..index
 for _,key in ipairs(inheritedEffects) do child[key]=b[key] end
 if not C.Balloons[b.Tier].Boss then
  -- Regrowth restores a lost shell, with its original canonical reward key.
  -- Lead loses its fortification once that shell is broken.
  local parent={Tier=b.Tier,Key=b.RewardKey,Fortified=b.Fortified and b.Tier~=6}
  child.RegrowCap=b.RegrowCap; child.RegrowPath={parent}
  for _,ancestor in ipairs(b.RegrowPath) do table.insert(child.RegrowPath,ancestor) end
 end
 return child
end
local function damageLayers(g,s,b,damage,kind,survivors,detectCamo)
 if b.Dead then return end
 if (b.Camo and detectCamo==false) or not C.canDamage(kind,b.Tier) then table.insert(survivors,b); return end
 local hp=b.HP; b.HP-=damage; b.LastHit=os.clock(); b.NextRegrow=os.clock()+C.RegrowDelay
 if b.HP>0 then
  if b.Model then b.Model:SetAttribute("HP",b.HP) end
  table.insert(survivors,b); return
 end
 b.Dead=true
 if b.Materialized then s.AliveCount-=1; b.Materialized=false end
 if not b.RewardLedger[b.RewardKey] then
  b.RewardLedger[b.RewardKey]=true; s.Pops+=1
  addHeroXP(g,s,C.Balloons[b.Tier].Boss and math.min(50,10+math.floor(b.MaxHP/100)) or 1)
 end
 if b.Model then fx(g,b.Pos,b.Pos,C.Balloons[b.Tier].Color,1.5); b.Model:Destroy(); b.Model=nil end
 local overflow=math.max(0,damage-hp)
 for index,tier in ipairs(C.Balloons[b.Tier].Children or {}) do
  local child=splitChild(g,s,b,tier,index)
  if overflow>0 then damageLayers(g,s,child,overflow,kind,survivors,detectCamo) else table.insert(survivors,child) end
 end
end
local function hurt(g,s,b,damage,kind,detectCamo)
 if b.Dead or damage<=0 then return end
 local survivors={}; damageLayers(g,s,b,damage,kind,survivors,detectCamo)
 for _,child in ipairs(survivors) do
  if not child.Materialized then
   if not attachEnemy(g,s,child) then table.insert(s.DeferredChildren,child) end
  end
 end
end
local function regrow(g,s,b,now)
 if not b.Regen or #b.RegrowPath==0 or now<b.NextRegrow then return end
 local ancestor=table.remove(b.RegrowPath,1)
 b.Tier=ancestor.Tier; b.RewardKey=ancestor.Key; b.Fortified=ancestor.Fortified==true
 b.HP=C.shellHP(b.Tier,b.Fortified); b.MaxHP=b.HP; b.Strength=C.rbe(b.Tier,{Fortified=b.Fortified},b.MaxHP); b.Height=4; b.NextRegrow=now+C.RegrowDelay
 b.Pos=point(g,s.Side,b.Distance,b.Height,b.RouteKind)
 if b.Model then b.Model:Destroy() end
 b.Model=V.balloon(g.Enemies,b.Tier,b.Pos,{Camo=b.Camo,Regen=b.Regen,Fortified=b.Fortified}); enemyAttributes(b,s.Side)
end
local function validPlacement(g,s,x,z,kind)
 if not finite(x) or not finite(z) then return false end
 if not C.mapAllows(g.MapKey,x,z,kind) then return false end
 for _,t in pairs(s.Towers) do if (t.X-x)^2+(t.Z-z)^2<C.placementGap(kind,t.Kind)^2 then return false end end
 if s.HeroPlaced and (s.HeroX-x)^2+(s.HeroZ-z)^2<C.placementGap(kind,"Hero")^2 then return false end
 return true
end
local function place(g,side,kind,x,z)
 local s=g.Sides[side]; local d=C.Towers[kind]
 if not table.find(s.Loadout,kind) then return false,"This troop is not in your three-troop loadout" end
 if not d or not validPlacement(g,s,x,z,kind) then return false,(d and d.WaterOnly) and "This troop must be placed fully in water" or "Place on clear land, away from routes, water, cover and other troops" end
 local count=0; for _ in pairs(s.Towers) do count+=1 end
 if count>=24 then return false,"Tower limit: 24" end
 if s.Cash<d.Cost then return false,"Not enough match cash" end
 s.Cash-=d.Cost; nextTower+=1
 local t={Id=nextTower,Kind=kind,X=x,Z=z,A=0,B=0,Spent=d.Cost,Pops=0,TargetMode="First",Earned=0,Ascension=0,Sacrificed=0,SacrificeBonus=1,Next=d.Farm and os.clock()+d.Cooldown or 0,Pos=world(g,side,x,z,1)}
 t.Model=V.tower(g.Towers,kind,t.Pos,side,t.Id,s.Skins[kind])
 V.setBattleScale(t.Model,C.BattleTowerScale)
 if d.Airborne then
  t.FlightMode="Hold"
  t.FlightPosition=t.Pos
  t.FlightGoal=t.Pos
  t.FlightPose=V.skywingPose(t.Pos)
  t.Model:SetAttribute("FlightPose",t.FlightPose)
 end
 s.Towers[t.Id]=t; s.FiringOrder=nil; s.ActiveActions+=1
 return true,"Tower deployed"
end
local function placeHero(g,side,x,z)
 local s=g.Sides[side]
 if s.HeroPlaced then return false,"Your hero is already deployed" end
 if not finite(x) or not finite(z) or not C.mapAllows(g.MapKey,x,z,"Hero") then return false,"Place your hero on clear land, away from routes, water and cover" end
 for _,t in pairs(s.Towers) do if (t.X-x)^2+(t.Z-z)^2<C.placementGap("Hero",t.Kind)^2 then return false,"Leave space between your hero and troops" end end
 local cost=C.Heroes[s.Hero].MatchCost
 if s.Cash<cost then return false,"Need $"..cost.." match cash to deploy your hero" end
 s.Cash-=cost
 s.HeroPlaced=true; s.HeroX=x; s.HeroZ=z; s.HeroNext=0
 s.Ability=os.clock()+(C.Heroes[s.Hero].InitialCooldown or 0)
 s.HeroModel=V.hero(g.Towers,s.Hero,world(g,side,x,z,1))
 V.setBattleScale(s.HeroModel,C.BattleTowerScale)
 s.HeroModel:SetAttribute("Hero",s.Hero); s.HeroModel:SetAttribute("Side",side)
 s.ActiveActions+=1
 return true,"Hero deployed"
end
local function botCandidates(g,kind)
 g.BotCandidates=g.BotCandidates or {}
 if g.BotCandidates[kind] then return g.BotCandidates[kind] end
 local candidates={}
 local function add(x,z) table.insert(candidates,{x,z}) end
 for _,spot in ipairs(g.Map.BotSpots) do add(spot[1],spot[2]) end
 if kind~="Hero" and C.Towers[kind].WaterOnly then
  for _,area in ipairs(g.Map.Water or {}) do
   for _,dx in ipairs({0,-area[3]*.35,area[3]*.35}) do
    for _,dz in ipairs({0,-area[3]*.35,area[3]*.35}) do add(area[1]+dx,area[2]+dz) end
   end
  end
  for _,area in ipairs(g.Map.WaterRects or {}) do
   for _,dx in ipairs({0,-area.W*.25,area.W*.25}) do
    for _,dz in ipairs({0,-area.D*.25,area.D*.25}) do add(area.X+dx,area.Z+dz) end
   end
  end
 else
  for x=C.Arena.MinX+6,C.Arena.MaxX-6,12 do
   for z=C.Arena.MinZ+6,C.Arena.MaxZ-6,12 do add(x,z) end
  end
 end
 g.BotCandidates[kind]=candidates
 return candidates
end
local function botSamples(g,s)
 if not g.BotSamples then
  g.BotSamples={}
  local used={}
  for _,path in ipairs({g.Map.Path,g.Map.SendPath or g.Map.Path,g.Map.BossSendPath or g.Map.SendPath or g.Map.Path}) do
   if not used[path] then
    used[path]=true
    for i=1,#path-1 do
     local a,b=path[i],path[i+1]
     local steps=math.max(1,math.ceil(math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2)/12))
     for index=0,steps-1 do
      local f=(index+.5)/steps
      table.insert(g.BotSamples,{X=a[1]+(b[1]-a[1])*f,Z=a[2]+(b[2]-a[2])*f})
     end
    end
   end
  end
 end
 for _,sample in ipairs(g.BotSamples) do
  sample.Coverage=0
  for _,tower in pairs(s.Towers) do
   local stats=C.stats(tower.Kind,tower.A,tower.B,tower.Ascension,tower.SacrificeBonus)
   if not C.Towers[tower.Kind].Farm and (sample.X-tower.X)^2+(sample.Z-tower.Z)^2<=stats.Range^2
    and (C.Towers[tower.Kind].Airborne or C.lineOfSight(g.MapKey,tower.X,tower.Z,sample.X,sample.Z)) then
    sample.Coverage+=1
   end
  end
 end
 return g.BotSamples
end

local function botSite(g,s,kind,samples)
 local definition=C.Towers[kind]
 local range=kind=="Hero" and C.heroStats(s.Hero,s.HeroLevel).AttackRange or definition.Range
 local best,score=nil,-1
 for _,spot in ipairs(botCandidates(g,kind)) do
  local x,z=spot[1],spot[2]
  if validPlacement(g,s,x,z,kind) then
   local coverage=0
   for _,sample in ipairs(samples) do
    if (sample.X-x)^2+(sample.Z-z)^2<=range^2
     and ((definition and definition.Airborne) or C.lineOfSight(g.MapKey,x,z,sample.X,sample.Z)) then
     coverage+=1/(1+sample.Coverage*1.5)
    end
   end
   if coverage>score then score=coverage; best={Kind=kind,X=x,Z=z} end
  end
 end
 return best,score
end
local function placeBotOpening(g)
 local s=g.Sides[2]
 local first=botSite(g,s,"Bolt",botSamples(g,s))
 if first then place(g,2,"Bolt",first.X,first.Z) end
 local hero=botSite(g,s,"Hero",botSamples(g,s))
 if hero then placeHero(g,2,hero.X,hero.Z) end
end
local function finish(g,winner,reason,departing)
 if g.Phase=="Finished" then return end
 g.Phase="Finished"; g.Timer=0; g.Results={}
 local ratings={0,0}
 for i,s in ipairs(g.Sides) do if s.Player and Profiles.Profiles[s.Player] then ratings[i]=Profiles.Profiles[s.Player].Rating end end
 for i,s in ipairs(g.Sides) do
  local p=s.Player; local d=p and Profiles.Profiles[p]
  if d then
   local win=winner==i; local draw=winner==0
   local played=s.Sent>0 or s.HeroFired or next(s.MasteryRounds)~=nil
   local eligible=p~=departing and played and g.Round>=3 and os.clock()-g.Created>=90 and s.ActiveActions>=3
   local xp=eligible and (math.min(g.Round,20)*20+(win and 200 or 100)) or 0
   local coins=win and 120 or 50
   local gems=win and 12 or 4
   if draw then coins=80 end
   if not eligible then coins=0; gems=0 end
   local mastery,unlocked,bonus=Profiles.awardMastery(p,eligible and s.MasteryRounds or nil)
   d.XP+=xp; d.Coins+=coins; d.Gems+=gems; d.Played+=1
   local delta=0
   if g.Ranked then
    local expected=1/(1+10^((ratings[3-i]-ratings[i])/400))
    delta=math.floor(36*((draw and .5 or (win and 1 or 0))-expected)+.5)
    if win then delta=math.max(12,delta) else delta=math.min(-8,delta) end
    if draw then delta=0 end
    local updated=math.max(0,d.Rating+delta); delta=updated-d.Rating; d.Rating=updated
    if win then d.Wins+=1 elseif not draw then d.Losses+=1 end
   end
   local resultReason=p==departing and "You surrendered" or reason
   g.Results[p]={Title=draw and "DRAW" or (win and "VICTORY" or "DEFEAT"),Reason=resultReason..(eligible and "" or " • No rewards"),
    XP=xp,Coins=coins+bonus.Coins,Gems=gems+bonus.Gems,RatingDelta=delta,Ranked=g.Ranked,
    Mastery=mastery,Unlocked=unlocked,MasteryCoins=bonus.Coins,MasteryGems=bonus.Gems}
   Profiles.refresh(p); task.spawn(Profiles.save,p,false)
   sendState(p)
  end
 end
 task.delay(120,function()
  for _,s in ipairs(g.Sides) do if s.Player and byPlayer[s.Player]==g then byPlayer[s.Player]=nil; sendState(s.Player) end end
  games[g.Id]=nil; g.Model:Destroy()
 end)
end
local function beginBuild(g)
 g.Phase="Build"; g.Timer=C.BuildTime; g.Created=os.clock()
 for _,s in ipairs(g.Sides) do if s.Player then sendState(s.Player) end end
end
local function createGame(a,b,ranked)
 nextGame+=1
 local chosenMap=ranked and C.MapOrder[RunService:IsStudio() and ((nextGame-1)%#C.MapOrder+1) or math.random(1,#C.MapOrder)] or ((Profiles.Profiles[a] and Profiles.Profiles[a].Map) or "SkyGarden")
 if not C.Maps[chosenMap] then chosenMap="SkyGarden" end
 local g={Id=nextGame,Offset=nextGame*1000,Created=os.clock(),Ranked=ranked,Phase="Loadout",Round=0,Timer=C.SelectionTime,Income=0,Wave=0,SpawnClock=0,BotClock=0,Sides={newSide(a),newSide(b)}}
 g.MapKey=chosenMap; g.Map=C.Maps[chosenMap]; g.Lengths={}; g.Total=0
 for i=1,#g.Map.Path-1 do
  local a,b=g.Map.Path[i],g.Map.Path[i+1]
  local len=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2); g.Lengths[i]=len; g.Total+=len
 end
 g.SendLengths={}; g.SendTotal=0
 local sendPath=g.Map.SendPath or g.Map.Path
 for i=1,#sendPath-1 do
  local a,b=sendPath[i],sendPath[i+1]
  local len=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2); g.SendLengths[i]=len; g.SendTotal+=len
 end
 g.BossSendLengths={}; g.BossSendTotal=0
 local bossPath=g.Map.BossSendPath or sendPath
 for i=1,#bossPath-1 do
  local a,b=bossPath[i],bossPath[i+1]
  local len=math.sqrt((a[1]-b[1])^2+(a[2]-b[2])^2); g.BossSendLengths[i]=len; g.BossSendTotal+=len
 end
 g.Model=game.ServerStorage.MapTemplates[chosenMap]:Clone(); g.Model.Name="Match_"..g.Id; g.Model:PivotTo(CFrame.new(0,0,g.Offset)); g.Model.Parent=workspace
 g.Towers=Instance.new("Folder",g.Model); g.Towers.Name="Towers"
 g.Enemies=Instance.new("Folder",g.Model); g.Enemies.Name="Balloons"
 for i,s in ipairs(g.Sides) do
  s.Side=i; s.Ready=s.Player==nil
  if s.Player then byPlayer[s.Player]=g; queue[s.Player]=nil end
 end
 games[g.Id]=g
 if not b then placeBotOpening(g) end
 for _,s in ipairs(g.Sides) do if s.Player then sendState(s.Player) end end
 print("BalloonRivals: match "..g.Id.." started, ranked="..tostring(ranked))
 return g
end
local function exitMatch(p)
 local g=byPlayer[p]
 if not g then return end
 if g.Phase=="Loadout" then
  for _,s in ipairs(g.Sides) do
   if s.Player then byPlayer[s.Player]=nil; notify(s.Player,"Match cancelled before battle. No rating changed."); sendState(s.Player) end
  end
  games[g.Id]=nil; g.Model:Destroy(); return
 end
 if g.Phase~="Finished" then finish(g,g.Sides[1].Player==p and 2 or 1,"Opponent surrendered",p) end
 byPlayer[p]=nil
 sendState(p)
end
local function canMenu(p)
 local g=byPlayer[p]; return not g or g.Phase=="Finished"
end
local function buySend(g,side,quote,now)
 local s,opponent=g.Sides[side],g.Sides[3-side]
 if g.Phase~="Battle" then return false,"Sends open when round 1 starts" end
 local availability=C.quoteAvailability(quote,g.Round)
 if availability=="Retired" then return false,"This send retired in round "..quote.RetireRound..". Choose a stronger enemy." end
 if availability=="Locked" then return false,"Unlocks in round "..quote.Round end
 pruneSendQueue(s)
 if #s.SendQueue>=C.SendQueueLimit then return false,"Send queue full ("..C.SendQueueLimit.."/"..C.SendQueueLimit.."). Wait for a pack to finish." end
 if s.Cash<quote.Cost then return false,"Need $"..quote.Cost.." match cash" end
 if #opponent.Pending+opponent.AliveCount+#opponent.DeferredChildren+quote.Count>C.LaneCapacity then return false,"Rival's lane is full. Keep your cash and try again soon." end
 s.Cash-=quote.Cost; s.Eco=math.max(0,math.floor((s.Eco+quote.Eco)*10+.5)/10); s.Sent+=quote.Count; s.ActiveActions+=1
 local startsAt=math.max(now,s.SendAt)
 s.SendAt=startsAt+quote.Duration
 nextSend+=1
 local batch={Id=nextSend,RushSpeed=C.sendSpeed(g.Round),Tight=quote.Mode=="Tight",Name=quote.Name,Tier=quote.Groups[1].Tier,Count=quote.Count,Remaining=quote.Count,StartsAt=startsAt,Duration=quote.Duration,Flags=table.clone(quote.Groups[1].Flags)}
 table.insert(s.SendQueue,batch)
 for index=0,batch.Count-1 do
  table.insert(opponent.Pending,{Tier=batch.Tier,Flags=batch.Flags,At=startsAt+index*quote.Spacing,Batch=batch})
 end
 return true,quote.Name..": "..quote.Count.." enemies queued • "..string.format("%+.1f",quote.Eco).." income"
end
Matchmaking.start(Profiles,queue,notify,createGame)
remote.OnServerEvent:Connect(function(p,action,data)
 if type(action)~="string" or not Profiles.Profiles[p] then return end
 local now=os.clock(); local bucket=rate[p]
 if not bucket or now-bucket.Start>=1 then bucket={Start=now,Count=0}; rate[p]=bucket end
 bucket.Count+=1; if bucket.Count>18 then return end
 data=type(data)=="table" and data or {}
 if action=="Sync" then Profiles.refreshPass(p,false); Profiles.refreshShop(p); sendState(p); return end
 if Profiles.Status[p]=="Transferring profile" then notify(p,"Joining your arena..."); return end
 if Matchmaking.Pending and Matchmaking.Pending[p] then notify(p,"Waiting for your matched rival to arrive"); return end
 if action=="Settings" then
  local ok,message=Profiles.settings(p,data.Settings)
  if not ok then notify(p,message) end
  sendState(p)
  return
 end
 if action=="Practice" or action=="Queue" then
  if not canMenu(p) or queue[p] then return end
  if data.Map~=nil then
   if action=="Queue" then notify(p,"Ranked maps are assigned when a rival is found"); sendState(p); return end
   if type(data.Map)~="string" or not C.Maps[data.Map] then notify(p,"Choose an available solo map"); sendState(p); return end
  end
  if data.Loadout~=nil then
   if not C.validLoadout(data.Loadout) then notify(p,"Choose exactly three different troops"); sendState(p); return end
   Profiles.Profiles[p].Loadout=C.copyLoadout(data.Loadout)
  end
  if action=="Practice" and data.Map~=nil then Profiles.Profiles[p].Map=data.Map end
  byPlayer[p]=nil; queue[p]=nil; Matchmaking.cancel(p)
  if action=="Practice" then createGame(p,nil,false) else
   if Matchmaking.Enabled and Profiles.Status[p]~="Cloud save connected" then notify(p,"Rejoin to restore cloud saves before ranked play"); sendState(p); return end
   queue[p]=now; Matchmaking.add(p,Profiles.Profiles[p].Rating); notify(p,"Searching for a rival near your rating..."); sendState(p)
  end
  return
 elseif action=="CancelQueue" then queue[p]=nil; Matchmaking.cancel(p); sendState(p); return
 elseif action=="Lobby" then queue[p]=nil; Matchmaking.cancel(p); exitMatch(p); return
 elseif action=="BuyCurrency" then
  if byPlayer[p] or queue[p] then notify(p,"Return to the lobby before buying currency"); return end
  local _,message=Profiles.buyCurrency(p,data.Key); notify(p,message); sendState(p); return
 elseif action=="BuyPass" then
  if byPlayer[p] or queue[p] then notify(p,"Return to the lobby before purchasing the premium pass"); return end
  local _,message=Profiles.buyPass(p); notify(p,message); sendState(p); return
 elseif action=="Claim" or action=="Hero" or action=="Skin" or action=="TowerSkin" or action=="Map" then
  if not canMenu(p) or queue[p] then notify(p,"Finish your match or leave the queue first"); return end
  local ok,msg
  if action=="Claim" then ok,msg=Profiles.claim(p,data.Tier)
  elseif action=="Hero" and type(data.Key)=="string" then ok,msg=Profiles.hero(p,data.Key)
  elseif action=="Skin" and type(data.Key)=="string" then ok,msg=Profiles.skin(p,data.Key,data.Buy)
  elseif action=="TowerSkin" then ok,msg=Profiles.towerSkin(p,data.Kind,data.Key,data.Buy)
  elseif action=="Map" and type(data.Key)=="string" then ok,msg=Profiles.map(p,data.Key) end
  if msg then notify(p,msg) end; sendState(p); return
 end
 local g=byPlayer[p]; if not g or g.Phase=="Finished" then return end
 local side=g.Sides[1].Player==p and 1 or 2; local s=g.Sides[side]
 if action=="CancelSelection" then
  if g.Phase=="Loadout" and data.MatchId==g.Id then exitMatch(p) end
  return
 end
 if action=="LockLoadout" then
  if g.Phase~="Loadout" or data.MatchId~=g.Id or s.Ready then return end
  if not C.validLoadout(data.Loadout) then notify(p,"Choose exactly three different troops"); return end
  s.Loadout=C.copyLoadout(data.Loadout); s.Ready=true
  Profiles.Profiles[p].Loadout=C.copyLoadout(s.Loadout)
  if g.Sides[1].Ready and g.Sides[2].Ready then beginBuild(g)
  else for _,other in ipairs(g.Sides) do if other.Player then sendState(other.Player) end end end
  return
 end
 if g.Phase=="Loadout" then notify(p,"Choose your troops and lock your loadout first"); return end
 if action=="TowerBoost" or action=="EnemyBoost" then
  local ok,msg=useBoost(g,s,action,now)
  if not ok then notify(p,msg); return end
 elseif action=="PlaceHero" then
  local ok,msg=placeHero(g,side,data.X,data.Z); if not ok then notify(p,msg) end
 elseif action=="Place" then
  local ok,msg=place(g,side,data.Kind,data.X,data.Z); if not ok then notify(p,msg) end
 elseif action=="Flight" or action=="FlightPointer" then
  local t=s.Towers[data.Id]
  if not t or not t.FlightMode then return end
  if action=="FlightPointer" and (t.FlightMode~="Follow" or now<(t.NextPointer or 0)) then return end
  local mode=action=="FlightPointer" and "Follow" or data.Mode
  if not table.find(C.FlightModes,mode) then return end
  if action=="FlightPointer" or mode=="Hold" then
   local x,z=data.X,data.Z
   if not finite(x) or not finite(z)
     or x<C.Arena.MinX or x>C.Arena.MaxX or z<C.Arena.MinZ or z>C.Arena.MaxZ then return end
   t.FlightGoal=world(g,side,x,z,1)
  elseif mode=="Follow" then
   t.FlightGoal=t.FlightPosition
  end
  t.FlightMode=mode
  if action=="FlightPointer" then t.NextPointer=now+.1; return end
 elseif action=="Target" then
  local t=s.Towers[data.Id]
  if not t or not table.find(C.TargetModes,data.Mode) then return end
  t.TargetMode=data.Mode
 elseif action=="TrainHero" then
  if not s.HeroPlaced then notify(p,"Place your hero before training"); return end
  if s.HeroLevel>=20 then notify(p,"Hero is already level 20"); return end
  local cost=C.heroTrainingCost(s.HeroLevel)
  if s.Cash<cost then notify(p,"Need $"..cost.." to train your hero"); return end
  s.Cash-=cost; addHeroXP(g,s,C.heroXPNeeded(s.HeroLevel)-s.HeroXP); s.ActiveActions+=1
 elseif action=="Upgrade" then
  local t=s.Towers[data.Id]; local branch=data.Branch
  if not t or (branch~=1 and branch~=2) then return end
  local level=branch==1 and t.A or t.B
  if level>=3 or t.A+t.B>=5 then notify(p,"Upgrade path complete"); return end
  local cost=C.upgradeCost(t.Kind,branch,level)
  if s.Cash<cost then notify(p,"Need $"..cost); return end
  s.Cash-=cost; t.Spent+=cost; s.ActiveActions+=1
  if branch==1 then t.A+=1 else t.B+=1 end
  t.Model:SetAttribute("Power",t.A+t.B)
  V.refreshTower(t.Model,t.A,t.B)
  for _,part in ipairs(t.Model:GetChildren()) do if part:IsA("BasePart") and part.Name=="Torso" then part.Color=part.Color:Lerp(C.Towers[t.Kind].Color,.2) end end
  fx(g,t.Pos,t.Pos,C.Towers[t.Kind].Color,5)
 elseif action=="Sell" then
  local t=s.Towers[data.Id]; if not t then return end
  local value=C.sellValue(t.Spent)
  s.Cash+=value; t.Model:Destroy(); s.Towers[data.Id]=nil; s.FiringOrder=nil
  notify(p,"Tower sold for $"..value)
 elseif action=="Sacrifice" then
  local t=s.Towers[data.Id]
  if not t or not C.Towers[t.Kind].Sacrifice or data.Confirm~=true then return end
  local q=sacrificeQuote(s,t)
  if not q then notify(p,"This Idol has reached its final form"); return end
  if data.QuoteKey~=q.Key then notify(p,"Nearby towers changed. Review the sacrifice again."); return end
  if q.Value<q.Required then notify(p,"Need $"..(q.Required-q.Value).." more nearby tower value"); return end
  if s.Cash<q.Fee then notify(p,"Need $"..q.Fee.." match cash to ascend"); return end
  s.Cash-=q.Fee
  for _,item in ipairs(q.Consumed) do local other=s.Towers[item.Id]; other.Model:Destroy(); s.Towers[item.Id]=nil; s.FiringOrder=nil end
  t.Ascension=q.Stage; t.Sacrificed+=q.Value; t.Spent+=q.Fee+q.Value; t.SacrificeBonus=math.max(t.SacrificeBonus,q.Bonus)
  t.Model:Destroy(); t.Model=V.tower(g.Towers,t.Kind,t.Pos,side,t.Id,s.Skins[t.Kind],t.Ascension); V.setBattleScale(t.Model,C.BattleTowerScale); V.refreshTower(t.Model,t.A,t.B)
  s.ActiveActions+=1
  fx(g,t.Pos,t.Pos,C.Towers.Idol.Color,22,"Ascend")
  notify(p,q.Name.." awakened! "..q.Count.." towers sacrificed.")
 elseif action=="Send" then
  local tier=data.Tier
  if not finite(tier) or tier%1~=0 or not C.Balloons[tier] then return end
  if data.Packs~=nil and data.Packs~=1 then return end
  local quote=C.enemyQuote(tier,1,data.Modifiers,g.Round); if not quote then return end
  local ok,msg=buySend(g,side,quote,now)
  if not ok then notify(p,msg) end
 elseif action=="Ability" then
  if not s.HeroPlaced then notify(p,"Place your hero before using an ability"); return end
  if g.Phase~="Battle" or now<s.Ability then return end
  local h=C.Heroes[s.Hero]; local hs=C.heroStats(s.Hero,s.HeroLevel); s.Ability=now+hs.AbilityCooldown
  if s.Hero=="Ember" then
   for _,balloon in ipairs(table.clone(s.Balloons)) do
    if hs.Burn>0 then balloon.BurnUntil=now+5; balloon.BurnDamage=hs.Burn end
    hurt(g,s,balloon,hs.FlareDamage)
   end
  elseif s.Hero=="Glacier" then s.Freeze=now+hs.FreezeDuration; if s.HeroLevel>=20 then s.Stop=now+3 end
  elseif s.Hero=="Orbit" then
   -- Track the bonus separately. Spending eco on sends never refills this allowance.
   local bonus=math.min(hs.Eco,h.DropEcoCap-s.DropEco)
   s.Cash+=hs.Cash; s.Eco+=bonus; s.DropEco+=bonus
  elseif s.Hero=="Terra" then s.Lives=math.min(s.LifeCap+hs.MaxLivesBonus,s.Lives+hs.Heal); s.Shield=now+hs.ShieldDuration
  elseif s.Hero=="Volt" then s.Haste=now+hs.HasteDuration; if s.HeroLevel>=20 then s.Reveal=now+hs.HasteDuration end
  elseif s.Hero=="Nyx" then
   s.Gravity=now+hs.GravityDuration
   for _,balloon in ipairs(table.clone(s.Balloons)) do
    if not balloon.Dead then
     if not C.Balloons[balloon.Tier].ControlImmune then balloon.Distance=math.max(0,balloon.Distance-hs.Push); balloon.Pos=point(g,side,balloon.Distance,balloon.Height,balloon.RouteKind) end
     hurt(g,s,balloon,hs.GravityDamage+(C.Balloons[balloon.Tier].Boss and balloon.MaxHP*hs.BossPercent or 0))
    end
   end
  end
  fx(g,world(g,side,0,0,2),world(g,side,0,0,2),h.Color,30)
 end
 sendState(p)
end)
local function botUpgrade(s,tower,branch,reserve)
 local level=branch==1 and tower.A or tower.B
 if level>=3 or tower.A+tower.B>=5 then return false end
 local cost=C.upgradeCost(tower.Kind,branch,level)
 if s.Cash<cost+reserve then return false end
 s.Cash-=cost; tower.Spent+=cost
 if branch==1 then tower.A+=1 else tower.B+=1 end
 tower.Model:SetAttribute("Power",tower.A+tower.B)
 V.refreshTower(tower.Model,tower.A,tower.B)
 return true
end
-- The first push can draw a defensive response. Keep a second window for the
-- other half of the wave and start banking for expensive blimps a round early.
local rushBudgets={55,74,96,116,156,190,245,260,366,510,490,565,625,650,690,665,1140,830,1120,1750,895,1550,1440,1800,1540,2650}
local function botBudget(g,s)
 local r=g.Round
 if r<1 then return 0,0 end
 local target=rushBudgets[r] or 1900
 local primary=g.BotRushRound~=r
 local timeLeft=g.Timer
 if primary then
  -- Don't hold up basic construction indefinitely if the full push is unaffordable.
  if timeLeft<C.RoundTime-16 then target=math.min(target,math.max(0,s.Cash-100)) end
  return target,1
 end
 if r>=5 and g.BotFollowRound~=r and timeLeft>3 and (rushBudgets[r+1] or 0)<900 then
  return math.min(360,math.floor(target*.46)),2
 end
 local bank=rushBudgets[r+1] or 0
 return bank>=900 and math.max(0,bank-math.floor(s.Eco*2.5)) or 0,0
end

-- Choose the front of the rush from the opponent's deployed coverage.
-- A mixed attack forces a defense to handle resistant shells and fast children.
local sendTier={}
for tier,definition in ipairs(C.Balloons) do sendTier[definition.Name]=tier end
local function botTargets(opponent,r)
 local cold,blast,sharp,energy,attackers,radars=0,0,0,0,0,0
 for _,tower in pairs(opponent.Towers) do
  local d=C.Towers[tower.Kind]
  if not d.Farm then
   attackers+=1
   if d.DamageType=="Cold" then cold+=1
   elseif d.DamageType=="Explosive" then blast+=1
   elseif d.DamageType=="Sharp" then sharp+=1
   elseif d.DamageType=="Energy" then energy+=1 end
   if C.seesCamo(tower.Kind,tower.B,tower.Ascension) then radars+=1 end
  end
 end
 if opponent.HeroPlaced then
  attackers+=1
  if C.heroStats(opponent.Hero,opponent.HeroLevel).DetectCamo then radars+=1 end
 end
 local counter=blast>cold and sendTier.Black or sendTier.White
 if r>=9 and blast>0 and cold>0 then counter=sendTier.Zebra end
 if r>=8 and energy>cold+blast then counter=sendTier.Purple end
 if r>=10 and sharp>cold+blast and sharp>energy then counter=sendTier.Lead end
 return counter,radars<math.max(1,attackers),blast+cold>0
end

local openers={
 {sendTier.Red,sendTier.Red,sendTier.Blue},
 {sendTier.Blue,sendTier.Green,sendTier.Red,sendTier.Green},
 {sendTier.Blue,sendTier.Blue,sendTier.Yellow,sendTier.Blue},
 {sendTier.Blue,sendTier.Blue,sendTier.Yellow,sendTier.Pink,sendTier.Pink},
 {sendTier.White,sendTier.White,sendTier.Green,sendTier.Green,sendTier.Green},
 {sendTier.Black,sendTier.Black,sendTier.Black,sendTier.Black,sendTier.Green,sendTier.Green},
}
local function botAttack(g,s,opponent,window,budget,now)
 local r=g.Round
 local counter,thinRadar,splash=botTargets(opponent,r)
 local follow=window==2
 local camo=r>=C.Modifiers.Camo.Round and (thinRadar or r==C.Modifiers.Camo.Round)
 local regen=r>=C.Modifiers.Regen.Round and (follow or r==11 or r==13 or r==15)
 local t=sendTier
 local lead
 -- Spend rounds 18 and 21 on fortified shells while saving for the next blimp.
 if not follow and r~=18 and r~=21 then
  if r>=26 then lead={t.BAD,t.DDT,t.ZOMG,t.BFB,t.MOAB,t.Lead}
  elseif r>=20 then lead={t.ZOMG,t.BFB,t.MOAB}
  elseif r>=17 then lead={t.MOAB} end
 end
 local tiers
 if follow then
  if r<=6 then tiers={t.Green,t.Pink,t.Yellow}
  elseif r<=10 then tiers={t.Yellow,t.Pink,counter}
  else tiers={t.Purple,t.Zebra,t.Pink,t.Rainbow} end
 elseif r<=6 then tiers=openers[r]
 elseif r<=8 then tiers={t.Black,t.Yellow,t.Yellow,t.Yellow,t.Yellow,t.Yellow}
 elseif r==9 then tiers={t.Zebra,t.Zebra,t.Zebra,t.Zebra,t.Pink,t.Pink}
 elseif r==10 then tiers={counter,t.Black,t.Black,t.Black,t.Black,t.Pink}
 elseif r<=12 then tiers={counter,t.Zebra,t.Zebra,t.Zebra,t.Purple,t.Pink}
 elseif r<=15 then tiers={t.Rainbow,t.Rainbow,t.Zebra,t.Purple,t.Pink,t.Pink}
 else tiers={t.Ceramic,t.Rainbow,t.Purple,t.Zebra,t.Pink,t.Pink} end
 local packs,blimp=0,false
 local function purchase(tier,flags)
  if packs>=C.SendQueueLimit or #s.SendQueue>=C.SendQueueLimit then return false end
  local q=C.enemyQuote(tier,1,flags,r)
  if q.Cost>budget or C.quoteAvailability(q,r)~="Available" then return false end
  if not buySend(g,2,q,now) then return false end
  budget-=q.Cost; packs+=1
  return true
 end
 if lead then
  for _,tier in ipairs(lead) do
   if (r>=C.Modifiers.Fortified.Round and r%2==0 and purchase(tier,{Fortified=true})) or purchase(tier) then
    blimp=C.Balloons[tier].Boss; break
   end
  end
 end
 for i,tier in ipairs(tiers) do
  if packs>=C.SendQueueLimit or budget<15 then break end
  local fortify=r>=C.Modifiers.Fortified.Round and i==1 and not blimp and C.fortifiable(tier)
  local flags={Camo=camo and i==1 and not fortify,Regen=regen and (i==2 or (follow and i==1)),Fortified=fortify}
  if not purchase(tier,flags) and (flags.Camo or flags.Regen or flags.Fortified) then purchase(tier) end
 end
 if packs==0 then return end
 if follow then g.BotFollowRound=r else g.BotRushRound=r; g.BotPushedAt=now end
 -- A blast or frost defense can shred Yellows. Wait for mixed
 -- immunities before spending the first speed charge against it.
 local threshold=({splash and 10 or 7,13,17})[C.BoostCharges-s.EnemyBoosts+1]
 if threshold and r>=threshold and (blimp or packs>=3) then useBoost(g,s,"EnemyBoost",now) end
end

local function bot(g,dt,now)
 local s,opponent=g.Sides[2],g.Sides[1]
 if s.Player or (g.Phase~="Build" and g.Phase~="Battle") then return end
 g.BotClock+=dt; if g.BotClock<1.5 then return end; g.BotClock=0
 local count,attacking,detector=0,0,false
 local owned={}; local sorted={}
 for _,tower in pairs(s.Towers) do
  count+=1; owned[tower.Kind]=(owned[tower.Kind] or 0)+1; table.insert(sorted,tower)
  if not C.Towers[tower.Kind].Farm then attacking+=1; detector=detector or C.seesCamo(tower.Kind,tower.B,tower.Ascension) end
 end
 table.sort(sorted,function(a,b) return a.Id<b.Id end)
 -- Finish a mixed core before buying duplicates. Extra bases are no substitute
 -- for power and radar when the natural waves start mixing immune shells.
 local desired=g.Round<3 and 2 or (g.Round<10 and 3 or math.min(10,4+math.floor((g.Round-10)/4)))
 local reserve=attacking<desired and 150 or math.min(240,70+g.Round*10)
 local burstBudget,window=botBudget(g,s)
 local saving=burstBudget>0
 -- Radar is a deliberate paid investment before the camo unlock.
 local upgraded=false
 local radarPending=attacking>0 and g.Round>=8 and not detector
 if radarPending then
  for _,tower in ipairs(sorted) do
   if not C.Towers[tower.Kind].Farm and tower.B<2 then
    upgraded=botUpgrade(s,tower,2,40)
    radarPending=not C.seesCamo(tower.Kind,tower.B,tower.Ascension)
    if radarPending then reserve=math.max(reserve,C.upgradeCost(tower.Kind,2,tower.B)+40) end
    break
   end
  end
 end
 if not radarPending and attacking<desired and count<24 then
  local samples=botSamples(g,s)
  local best,score
  for _,kind in ipairs(s.Loadout) do
   local definition=C.Towers[kind]
   if not definition.Farm then
    local site,coverage=botSite(g,s,kind,samples)
    local value=coverage*(owned[kind] and (350/definition.Cost)/owned[kind] or 2.5)
    if site and (not score or value>score) then score=value; best=site end
   end
  end
  if best and score>0 then
   if s.Cash>=C.Towers[best.Kind].Cost then
    if place(g,2,best.Kind,best.X,best.Z) then attacking+=1 end
   else reserve=math.max(reserve,C.Towers[best.Kind].Cost+40) end
  end
 end
 if not upgraded and attacking>=desired then
  local best,priority,branch
  for _,tower in ipairs(sorted) do
   local level=tower.A+tower.B
   if not C.Towers[tower.Kind].Farm and level<5 then
    -- Make every main attacker useful first. Prioritize the inexpensive
    -- piercing line against mixed, blast-resistant and cold-resistant waves.
    local value=(level<2 and 10-level or 5-level)+(tower.Kind=="Bolt" and 2 or 0)
    if not priority or value>priority then
     best=tower; priority=value; branch=tower.A<=tower.B and 1 or 2
    end
   end
  end
  if best then
   local cost=C.upgradeCost(best.Kind,branch,branch==1 and best.A or best.B)
   if not botUpgrade(s,best,branch,reserve+burstBudget) and not saving and g.Round>=5 then
    reserve=math.max(reserve,cost)
   end
  end
 end
 if g.Phase~="Battle" then return end
 -- React only to visible lane pressure, using the same limited charges as a player.
 local pressure=0
 for _,enemy in ipairs(s.Balloons) do
  if not enemy.Dead and enemy.Distance>(enemy.RouteTotal or g.Total)*.55 then
   pressure+=math.min(120,enemy.Strength or C.rbe(enemy.Tier,nil,enemy.HP))
  end
 end
 if pressure>math.max(20,attacking*14) then
  if s.HeroPlaced and s.Hero=="Ember" and now>=s.Ability then
   local hero=C.heroStats(s.Hero,s.HeroLevel); s.Ability=now+hero.AbilityCooldown
   for _,enemy in ipairs(table.clone(s.Balloons)) do
    if hero.Burn>0 then enemy.BurnUntil=now+5; enemy.BurnDamage=hero.Burn end
    hurt(g,s,enemy,hero.FlareDamage)
   end
  else
   useBoost(g,s,"TowerBoost",now)
  end
 end
 if #s.SendQueue>=C.SendQueueLimit then return end
 local elapsed=C.RoundTime-g.Timer
 if window>0 then
  if opponent.TowerBoostUntil>now then return end
  if window==2 and (elapsed<16 or now-(g.BotPushedAt or now)<10) then return end
  if g.Round==1 and elapsed<4 then return end
  -- Early pressure can be bought while saving up for the second base.
  local available=s.Cash-(g.Round<5 and 60 or reserve)
  if available<=0 or (available<burstBudget and elapsed<(window==1 and 14 or 22)) then return end
  local budget=math.min(available,burstBudget)
  if g.Round>=17 and window==1 then budget=math.min(available,math.max(budget,available*.8)) end
  botAttack(g,s,opponent,window,budget,now)
  return
 end
 -- Grow income with cheaper packs only after reserving the next major push.
 if s.Eco<C.StartEco+g.Round*25 and s.Cash>reserve+burstBudget then
  local best,bestScore
  local budget=math.min(s.Cash-reserve-burstBudget,s.Cash*.2)
  for _,tier in ipairs(C.SendOrder) do
   local quote=C.enemyQuote(tier,1,nil,g.Round)
   if quote.Eco>0 and quote.Cost<=budget and C.quoteAvailability(quote,g.Round)=="Available" then
    local value=quote.Eco/math.max(.15,quote.Duration)
    if not bestScore or value>bestScore then best=quote; bestScore=value end
   end
  end
  if best then buySend(g,2,best,now) end
 end
end
local function canShoot(t,s,b,now)
 return not b.Dead
  and (not b.Camo or C.seesCamo(t.Kind,t.B,t.Ascension) or now<s.Reveal)
  and C.canDamage(t.Kind,b.Tier)
end

local function stepFlight(g,s,t,dt,now)
 local position=t.FlightPosition
 local goal=t.FlightGoal
 if t.FlightMode=="Pursuit" then
  local target
  for _,b in ipairs(s.Balloons) do
   if canShoot(t,s,b,now) and (not target or prefer(t,b,target,position)) then target=b end
  end
  if target then
   local x=math.clamp(target.Pos.X-C.Centers[s.Side],C.Arena.MinX,C.Arena.MaxX)
   local z=math.clamp(target.Pos.Z-g.Offset,C.Arena.MinZ,C.Arena.MaxZ)
   goal=world(g,s.Side,x,z,1)
  else
   goal=t.Pos
  end
 end
 local delta=goal-position
 local distance=delta.Magnitude
 if distance<.001 then return end
 local direction=delta*(1/distance)
 local step=math.min(distance,C.FlightSpeed*dt)
 t.FlightPosition=step==distance and goal or position+direction*step
 t.FlightPose=V.skywingPose(t.FlightPosition,direction)
 if step==distance or now>=(t.NextFlightPose or 0) then
  t.Model:SetAttribute("FlightPose",t.FlightPose)
  t.NextFlightPose=now+.12
 end
end

-- Global IDs interleave between players. Hash iteration can make identical
-- defenses fire in different orders, including which tower strips a layer.
local function firingOrder(s)
 if not s.FiringOrder or s.FiringSource~=s.Towers then
  local order={}
  for _,t in pairs(s.Towers) do table.insert(order,t) end
  table.sort(order,function(a,b) return a.Id<b.Id end)
  s.FiringOrder=order; s.FiringSource=s.Towers
 end
 return s.FiringOrder
end

local function tickGame(g,dt,now)
 if g.Phase=="Finished" then return end
 g.Timer-=dt
 if g.Phase=="Loadout" then
  if g.Timer<=0 then
   for _,s in ipairs(g.Sides) do
    if not s.Ready then
     s.Loadout=C.copyLoadout(s.Loadout); s.Ready=true
     if s.Player then notify(s.Player,"Selection time ended. Your saved troops were locked in.") end
    end
   end
   beginBuild(g)
  end
  return
 end
 bot(g,dt,now)
 if g.Phase=="Build" then
  for _,s in ipairs(g.Sides) do
   for _,t in pairs(s.Towers) do if t.FlightMode then stepFlight(g,s,t,dt,now) end end
  end
  if g.Timer<=0 then
   g.Phase="Battle"; g.Round=1; g.Timer=C.RoundTime; g.Wave=0; g.SpawnClock=0
   for _,s in ipairs(g.Sides) do for _,t in pairs(s.Towers) do
    if C.Towers[t.Kind].Farm then t.Next=now+C.stats(t.Kind,t.A,t.B,t.Ascension,t.SacrificeBonus).Cooldown end
   end end
  end
  return
 end
 g.Income+=dt
 if g.Income>=C.IncomeInterval then
  g.Income-=C.IncomeInterval
  for _,s in ipairs(g.Sides) do local h=activeHeroStats(s); s.Cash+=math.floor(s.Eco*h.EcoMultiplier) end
 end
 if g.Timer<=0 then
  if g.Round>=C.MaxRounds then
   local a,b=g.Sides[1],g.Sides[2]
   local winner=a.Lives==b.Lives and 0 or (a.Lives>b.Lives and 1 or 2)
   finish(g,winner,"Round limit reached"); return
  end
  g.Round+=1; g.Timer+=C.RoundTime; g.Wave=0; g.SpawnClock=0
  for _,s in ipairs(g.Sides) do addHeroXP(g,s,25+g.Round*20) end
 end
 g.SpawnClock+=dt
 -- Both lanes get the same clock. Absolute deadlines avoid drift on tight groups.
 if g.NaturalRound~=g.Round then
  g.NaturalRound=g.Round
  g.NaturalSchedule={}
  local at=0
  for _,group in ipairs(C.naturalWave(g.Round)) do
   for index=0,group.Count-1 do
    table.insert(g.NaturalSchedule,{At=at+index*group.Spacing,Tier=group.Tier,Flags=group.Flags})
   end
   at+=group.Count*group.Spacing
  end
 end
 while g.Wave<#g.NaturalSchedule do
  local item=g.NaturalSchedule[g.Wave+1]
  if item.At>g.SpawnClock+1e-6 then break end
  for side,s in ipairs(g.Sides) do
   -- A full lane delays its wave. Never reward congestion by dropping enemies.
   if not spawn(g,side,item.Tier,false,item.Flags) then
    table.insert(s.DeferredChildren,makeEnemy(g,side,item.Tier,false,item.Flags))
   end
  end
  g.Wave+=1
 end
 for side,s in ipairs(g.Sides) do
  local hero=activeHeroStats(s)
  while #s.DeferredChildren>0 and s.AliveCount<C.LaneCapacity do
   local child=table.remove(s.DeferredChildren,1); attachEnemy(g,s,child)
  end
  if s.Hero=="Terra" and s.HeroLevel>=10 and now<s.Shield then s.Lives=math.min(s.LifeCap+hero.MaxLivesBonus,s.Lives+2*dt) end
  local due,waiting={},{}
  for _,item in ipairs(s.Pending) do
   if now>=item.At then table.insert(due,item) else table.insert(waiting,item) end
  end
  table.sort(due,function(a,b) return a.At<b.At end)
  s.Pending=waiting
  for index,item in ipairs(due) do
   -- A splitting blimp can temporarily occupy reserved capacity. Pause the
   -- remaining schedule together so paid sends retain their FIFO density.
   if spawn(g,side,item.Tier,true,item.Flags,nil,item.At,item.Batch and item.Batch.RushSpeed) then
    if item.Batch then
     if item.Batch.Remaining==item.Batch.Count then recordLaunch(s,item.Batch,now) end
     item.Batch.Blocked=nil
     item.Batch.Remaining-=1
    end
   else
    if item.Batch then item.Batch.Blocked=true end
    local delay=math.max(.05,now-item.At+.05)
    for _,pending in ipairs(s.Pending) do pending.At+=delay end
    for pendingIndex=index,#due do local pending=due[pendingIndex]; pending.At+=delay; table.insert(s.Pending,pending) end
    local sender=g.Sides[3-side]; sender.SendAt+=delay
    for _,batch in ipairs(sender.SendQueue) do
     if batch.Remaining==batch.Count then batch.StartsAt+=delay end
    end
    break
   end
  end
  for i=#s.Balloons,1,-1 do
   local b=s.Balloons[i]
   if not b.Dead and b.BurnUntil and now<b.BurnUntil and now>=(b.BurnTick or 0) then b.BurnTick=now+.5; hurt(g,s,b,b.BurnDamage*.5) end
   if not b.Dead then regrow(g,s,b,now) end
   if not b.Dead and b.PoisonUntil and now<b.PoisonUntil and now>=(b.PoisonTick or 0) then
    b.PoisonTick=now+.5; local before=s.Pops
    hurt(g,s,b,b.PoisonDamage*.5,"Venom")
    if b.PoisonTower then b.PoisonTower.Pops+=s.Pops-before end
   end
   if b.Dead then table.remove(s.Balloons,i) else
    local boosted=b.Sent and now<g.Sides[3-side].EnemyBoostUntil
    local speed=C.Balloons[b.Tier].Speed*C.BloonSpeedMultiplier*(b.RushSpeed or 1)*(1+math.max(0,g.Round-14)*.06)*(boosted and C.BoostMultiplier or 1)
    b.Model:SetAttribute("SpeedMultiplier",boosted and C.BoostMultiplier or 1)
    if not C.Balloons[b.Tier].ControlImmune then
     if now<s.Gravity then speed*=.5 end
     if not C.Balloons[b.Tier].FreezeImmune then
      if now<s.Stop then speed=0 elseif now<s.Freeze then speed*=.25 elseif now<b.SlowUntil then speed*=.5 end
     end
    end
    local movementDt=b.BornAt and math.min(dt,math.max(0,now-b.BornAt)) or dt
    b.Distance+=speed*movementDt
    if b.Distance>=(b.RouteTotal or g.Total) then
     local priorLives=s.Lives
     s.Lives=math.max(0,s.Lives-math.max(1,math.ceil(C.rbe(b.Tier,{Camo=b.Camo,Regen=b.Regen,Fortified=b.Fortified},b.HP)*hero.LeakFactor*(now<s.Shield and hero.ShieldFactor or 1))))
     if b.Sent then g.Sides[3-side].RushDamage+=priorLives-s.Lives end
     b.Model:Destroy(); b.Dead=true; b.Materialized=false; s.AliveCount-=1; table.remove(s.Balloons,i)
    else b.Pos=point(g,side,b.Distance,b.Height,b.RouteKind); b.Model:SetAttribute("RouteDistance",b.Distance); if C.Balloons[b.Tier].Boss then local ahead=point(g,side,math.min((b.RouteTotal or g.Total)-.01,b.Distance+1),b.Height,b.RouteKind); b.Model:PivotTo((ahead-b.Pos).Magnitude>.01 and CFrame.lookAt(b.Pos,ahead) or CFrame.new(b.Pos)) else b.Model:PivotTo(CFrame.new(b.Pos)) end end
   end
  end
  for _,t in ipairs(firingOrder(s)) do
   if t.FlightMode then stepFlight(g,s,t,dt,now) end
   if now>=t.Next then
    local def=C.Towers[t.Kind]; local stats=C.stats(t.Kind,t.A,t.B,t.Ascension,t.SacrificeBonus)
    stats.Range+=hero.RangeAura; stats.Damage*=hero.DamageAura
    local origin=t.FlightPosition or t.Pos
    local function hittable(b)
     return canShoot(t,s,b,now)
      and (def.Airborne or C.lineOfSight(g.MapKey,t.X,t.Z,b.Pos.X-C.Centers[side],b.Pos.Z-g.Offset))
    end
    if def.Farm then
     local earned=math.floor(stats.Farm*hero.FarmAura); s.Cash+=earned; t.Earned+=earned; s.FarmEarned+=earned; t.Next=now+stats.Cooldown
     markTowerUse(s,t.Kind,g.Round)
     fx(g,t.Pos,t.Pos,def.Color,3,"Farm")
    else
     local target; local candidates={}; local attackSet=table.clone(s.Balloons)
     for _,b in ipairs(attackSet) do
      local distance=planarDistance(b.Pos,origin)
      if hittable(b) and distance<=stats.Range then table.insert(candidates,b); if not target or prefer(t,b,target,origin) then target=b end end
     end
     if target then
      markTowerUse(s,t.Kind,g.Round)
      local flight=t.FlightPose
      if not flight then
       t.Model:PivotTo(CFrame.lookAt(t.Pos+Vector3.new(0,2.5,0),Vector3.new(target.Pos.X,t.Pos.Y+2.5,target.Pos.Z)))
      end
      t.Next=now+stats.Cooldown/(hero.SpeedAura*(now<s.Haste and hero.HasteMultiplier or 1)*(now<s.TowerBoostUntil and C.BoostMultiplier or 1))
      local before=s.Pops
      fx(g,flight and (flight*CFrame.new(V.skywingMuzzleOffset(t.Model))).Position or V.muzzlePosition(t.Model),target.Pos,def.Color,def.Radial and stats.Range or (def.Splash>0 and stats.Splash or 0),t.Kind,{Power=t.A,Speed=t.B,Ascension=t.Ascension})
      if def.Chain then
       local touched={}; local previous=target
       for jump=1,stats.Pierce do
        if not previous then break end
        touched[previous]=true
        hurt(g,s,previous,stats.Damage*(.85^(jump-1)),t.Kind,C.seesCamo(t.Kind,t.B,t.Ascension) or now<s.Reveal)
        local closest,nearest=nil,12+t.A*2
        for _,b in ipairs(attackSet) do
         local distance=planarDistance(b.Pos,previous.Pos)
         if hittable(b) and not touched[b] and distance<nearest then closest=b; nearest=distance end
        end
        if closest then fx(g,previous.Pos,closest.Pos,def.Color,0,"Tesla") end
        previous=closest
       end
      elseif def.Splash>0 or def.Radial then
       local position=def.Radial and t.Pos or target.Pos
       local radius=def.Radial and stats.Range or stats.Splash
       table.sort(candidates,function(a,b) return prefer(t,a,b) end)
       local hits=0
       for _,b in ipairs(candidates) do
        if hittable(b) and planarDistance(b.Pos,position)<=radius and hits<stats.Pierce then
         if t.Kind=="Chill" then b.SlowUntil=now+2+t.A*.35 end
         if def.Poison then
          b.PoisonDamage=math.max((b.PoisonUntil or 0)>now and (b.PoisonDamage or 0) or 0,stats.Poison)
          b.PoisonUntil=now+4; b.PoisonTower=t
         end
         hurt(g,s,b,stats.Damage,t.Kind,C.seesCamo(t.Kind,t.B,t.Ascension) or now<s.Reveal); hits+=1
        end
       end
      else
       local origin=flight and Vector3.new(flight.Position.X,target.Pos.Y,flight.Position.Z) or t.Pos+Vector3.new(0,3,0)
       local direction=Vector3.new(target.Pos.X-origin.X,0,target.Pos.Z-origin.Z); local length=math.max(.01,direction.Magnitude); direction*=1/length
       local victims={target}
       for _,b in ipairs(candidates) do
        if b~=target then
         local delta=Vector3.new(b.Pos.X-origin.X,0,b.Pos.Z-origin.Z); local projection=delta.X*direction.X+delta.Z*direction.Z
         local distance=(delta-direction*projection).Magnitude
         if projection>=0 and projection<=stats.Range and distance<=2.1+t.A*.2 then table.insert(victims,b) end
        end
       end
       for i,b in ipairs(victims) do if i>stats.Pierce then break end; hurt(g,s,b,stats.Damage,t.Kind,C.seesCamo(t.Kind,t.B,t.Ascension) or now<s.Reveal) end
      end
      t.Pops+=s.Pops-before
     end
    end
   end
  end
  if s.HeroPlaced and now>=s.HeroNext then
   local heroPos=world(g,side,s.HeroX,s.HeroZ,5); local target
   for _,b in ipairs(s.Balloons) do
    if not b.Dead and (not b.Camo or hero.DetectCamo or now<s.Reveal) and planarDistance(b.Pos,heroPos)<=hero.AttackRange and C.canDamage(s.Hero=="Glacier" and "Chill" or nil,b.Tier) and C.lineOfSight(g.MapKey,s.HeroX,s.HeroZ,b.Pos.X-C.Centers[side],b.Pos.Z-g.Offset) and (not target or b.Distance-(b.RouteTotal or 0)>target.Distance-(target.RouteTotal or 0)) then target=b end
   end
   if target then
    s.HeroFired=true
    if s.HeroModel then s.HeroModel:PivotTo(CFrame.lookAt(world(g,side,s.HeroX,s.HeroZ,3.5),Vector3.new(target.Pos.X,3.5,target.Pos.Z))) end
    s.HeroNext=now+hero.AttackCooldown
    fx(g,heroPos,target.Pos,C.Heroes[s.Hero].Color,0,"Hero")
    if s.Hero=="Glacier" and not C.Balloons[target.Tier].FreezeImmune then target.SlowUntil=now+1.2 end
    hurt(g,s,target,hero.AttackDamage,s.Hero=="Glacier" and "Chill" or nil,hero.DetectCamo or now<s.Reveal)
   end
  end
 end
 for _,s in ipairs(g.Sides) do
  -- AI queues have no client snapshots to prune them.
  pruneSendQueue(s)
 end
 local a,b=g.Sides[1],g.Sides[2]
 if a.Lives<=0 or b.Lives<=0 then finish(g,a.Lives<=0 and (b.Lives<=0 and 0 or 2) or 1,"A defense was breached") end
end
local accumulator,syncClock,queueClock=0,0,0
RunService.Heartbeat:Connect(function(dt)
 accumulator+=dt; syncClock+=dt; queueClock+=dt
 if accumulator>=.05 then
  local step=math.min(accumulator,.2); accumulator=0; local now=os.clock()
  for _,g in pairs(games) do tickGame(g,step,now) end
 end
 if syncClock>=.35 then syncClock=0; for _,p in ipairs(Players:GetPlayers()) do if Profiles.Profiles[p] then sendState(p) end end end
 if queueClock>=1 and not Matchmaking.Enabled then
  queueClock=0
  local waiting={}
  for p,at in pairs(queue) do if p.Parent and Profiles.Profiles[p] and not byPlayer[p] then table.insert(waiting,{Player=p,At=at,Rating=Profiles.Profiles[p].Rating}) else queue[p]=nil end end
  table.sort(waiting,function(a,b) return a.At<b.At end)
  local used={}
  for i,a in ipairs(waiting) do
   if not used[a.Player] then
    local best,bestDiff
    for j=i+1,#waiting do
     local b=waiting[j]; local diff=math.abs(a.Rating-b.Rating)
     local window=150+(os.clock()-a.At)*15
     if not used[b.Player] and diff<=window and (not bestDiff or diff<bestDiff) then best=b; bestDiff=diff end
    end
    if best then used[a.Player]=true; used[best.Player]=true; createGame(a.Player,best.Player,true) end
   end
  end
 end
end)
local function added(p)
 Profiles.load(p)
 if not p.Parent then return end
 Matchmaking.arrive(p)
 p.CharacterAdded:Connect(function(char)
  task.wait(.1)
  local hum=char:FindFirstChildOfClass("Humanoid"); if hum then hum.WalkSpeed=0; hum.JumpPower=0; hum.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None end
  for _,v in ipairs(char:GetDescendants()) do if v:IsA("BasePart") then v.Transparency=1; v.CanCollide=false end end
 end)
 sendState(p)
end
Players.PlayerAdded:Connect(added)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(added,p) end
Players.PlayerRemoving:Connect(function(p)
 queue[p]=nil; Matchmaking.cancel(p); exitMatch(p)
 Profiles.save(p,true); Profiles.clearPass(p); Profiles.clearShop(p); Profiles.Profiles[p]=nil; Profiles.Status[p]=nil; Profiles.TransferPending[p]=nil; rate[p]=nil
end)
print("BalloonRivals server ready")

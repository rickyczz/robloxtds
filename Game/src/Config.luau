-- Gameplay and progression rules. Cosmetic asset loading lives in Visuals.
local C = {}
C.Version = "2.20.0"
C.Season = "SKYBOUND / 01"
C.StartCash = 850
C.StartEco = 100
C.StartLives = 100
C.SelectionTime = 30
C.BuildTime = 15
C.RoundTime = 28
C.MaxRounds = 40
C.LaneCapacity = 220
C.SendQueueLimit = 6 -- Includes the currently sending purchase.
C.IncomeInterval = 6
C.BloonSpeedMultiplier = 1.2
-- Lock the pace at purchase. Natural waves use the normal movement curve.
function C.sendSpeed(round)
 if round<3 then return 1 end
 if round<=5 then return 1.20 end
 if round<=10 then return 1.45 end
 return 1.50
end
C.BattleTowerScale = 1.35
function C.placementRadius(kind)
 return (kind=="Hero" and 3.45 or 2.7)*C.BattleTowerScale
end
function C.placementGap(first,second)
 return C.placementRadius(first)+C.placementRadius(second)
end
C.PassXP = 160
C.PassTiers = 20
C.PassGamePassId = 0 -- Configure a published Roblox game pass before purchases open.
C.PassPriceRobux = 100 -- Planned price; configured passes display the live Roblox price.
C.CurrencyPackOrder={"CoinsPocket","CoinsCrate","CoinsVault","GemsPouch","GemsCrate","GemsVault"}
C.CurrencyPacks={
 CoinsPocket={Name="Coin Pocket",Currency="Coins",Amount=500,PriceRobux=29,ProductId=0},
 CoinsCrate={Name="Coin Crate",Currency="Coins",Amount=2000,PriceRobux=99,ProductId=0},
 CoinsVault={Name="Coin Vault",Currency="Coins",Amount=7500,PriceRobux=249,ProductId=0},
 GemsPouch={Name="Gem Pouch",Currency="Gems",Amount=50,PriceRobux=29,ProductId=0},
 GemsCrate={Name="Gem Crate",Currency="Gems",Amount=200,PriceRobux=99,ProductId=0},
 GemsVault={Name="Gem Vault",Currency="Gems",Amount=750,PriceRobux=249,ProductId=0},
}
C.CrossServerMatchmaking = true -- Automatically uses local pairing in Studio.
C.Maps = require(game.ReplicatedStorage.BalloonRivals.Maps)
C.Arena=C.Maps.SkyGarden.Arena -- Shared dimensions for existing and future arenas.
C.Centers=C.Arena.Centers
C.MapOrder = {"SkyGarden","Sakura","Fjord","Ruins","Volcano","Docks","Mines","Sands","Basalt","Glade","Dino","Wall",
 "ReefRelay","Stormbreak","NeonSwitchyard","RooftopRally","Emberworks","Moonwell"}
C.Path = C.Maps.SkyGarden.Path -- Compatibility default; live matches use their map's path.
C.Towers = {
 Bolt = {Name="Bolt Ranger", Cost=250, Range=23, Damage=1, Cooldown=.65, Color=Color3.fromRGB(255,193,69), Description="Fast single-target darts", Splash=0},
 Boom = {Name="Boom Cannon", Cost=450, Range=27, Damage=3, Cooldown=1.6, Color=Color3.fromRGB(255,115,96), Description="Explosive splash damage", Splash=9},
 Chill = {Name="Cryo Cannon", Cost=350, Range=20, Damage=1, Cooldown=1.2, Color=Color3.fromRGB(96,221,255), Description="Slows groups of balloons", Splash=7},
 Sniper = {Name="Falcon Sniper",Short="Falcon",Cost=600,Range=48,Damage=9,Cooldown=2.5,Color=Color3.fromRGB(113,181,157),Description="Long-range precision against tough targets",Splash=0},
 Tesla = {Name="Tesla Spire",Short="Tesla",Cost=550,Range=23,Damage=2.4,Cooldown=1.1,Color=Color3.fromRGB(177,147,255),Description="Lightning chains through up to four nearby targets",Splash=0,Chain=4},
 Venom = {Name="Venom Lab",Short="Venom",Cost=400,Range=22,Damage=.7,Cooldown=1.2,Color=Color3.fromRGB(158,220,96),Description="Poisons groups for damage over four seconds",Splash=5,Poison=1.4},
 Blaster = {Name="Pulse Blaster",Short="Pulse",Cost=500,Range=16,Damage=2.2,Cooldown=1.15,Color=Color3.fromRGB(251,155,191),Description="A radial shockwave hits every balloon in range",Splash=0,Radial=true},
 Farm = {Name="Sunflower Farm",Short="Farm",Cost=600,Range=0,Damage=0,Cooldown=8,Color=Color3.fromRGB(255,207,95),Description="Generates $45 every eight seconds; grow crops and automate harvesting",Splash=0,Farm=45},
 Idol = {Name="Sunspire Idol",Short="Idol",Cost=1200,Range=25,Damage=3.5,Cooldown=1.2,Color=Color3.fromRGB(255,181,73),Description="Sacrifices nearby towers to ascend into a devastating solar avatar",Splash=5,Sacrifice=true},
 Tide = {Name="Tide Captain",Short="Tide",Cost=500,Range=30,Damage=2.2,Cooldown=.9,Color=Color3.fromRGB(107,186,223),Description="Water-only captain with piercing deck guns",Splash=0,WaterOnly=true},
 Skywing = {Name="Skywing Gunship",Short="Skywing",Cost=725,Range=29,Damage=2.4,Cooldown=.88,Color=Color3.fromRGB(88,215,188),Description="Follows your pointer, holds a spot, or pursues bloons. Fires over cover.",Splash=0,Airborne=true,DamageType="Sharp"},
}
C.TowerOrder = {"Bolt","Boom","Chill","Sniper","Tesla","Venom","Blaster","Farm","Idol","Tide","Skywing"}
-- Permanent collection. These definitions never feed into C.stats or match cash.
C.MasteryPerRound=10
C.MasteryPerLevel=100
C.MasteryRewards={
 {Skin="Surge"},
 {Currency="Coins",Amount=40},
 {Currency="Gems",Amount=6},
 {Currency="Coins",Amount=80},
 {Skin="Eclipse"},
}
C.MasteryMax=C.MasteryPerLevel*#C.MasteryRewards
function C.masteryLevel(xp)
 return math.floor(math.clamp(xp or 0,0,C.MasteryMax)/C.MasteryPerLevel)
end
C.TowerSkinOrder={"Classic","Surge","Eclipse","Arctic","Prism","Neon","Sunset"}
C.TowerSkins={
 Classic={Name="Classic",Color=Color3.fromRGB(235,243,255),Global=true,Price=0},
 Neon={Name="Neon",Color=Color3.fromRGB(120,255,198),Global=true,Currency="Coins",Price=400},
 Sunset={Name="Sunset",Color=Color3.fromRGB(255,139,207),Global=true,Currency="Coins",Price=600},
 Surge={Name="Surge",Color=Color3.fromRGB(176,255,57)},
 Eclipse={Name="Eclipse",Color=Color3.fromRGB(167,100,255)},
 Arctic={Name="Arctic",Color=Color3.fromRGB(160,233,255),Currency="Coins",Price=300},
 Prism={Name="Prism",Color=Color3.fromRGB(255,83,186),Currency="Gems",Price=30},
}
for level,reward in ipairs(C.MasteryRewards) do
 if reward.Skin then C.TowerSkins[reward.Skin].XP=level*C.MasteryPerLevel end
end
local towerSkinTitles={
 Bolt={Surge="Live Wire",Eclipse="Night Runner",Arctic="Snow Scout",Prism="Neon Trail"},
 Boom={Surge="Thunderhead",Eclipse="Dark Matter",Arctic="Avalanche",Prism="Starburst"},
 Chill={Surge="Flash Freeze",Eclipse="Lunar Frost",Arctic="Polar Vortex",Prism="Aurora Ice"},
 Sniper={Surge="Hot Lap",Eclipse="Night Watch",Arctic="Snow Leopard",Prism="Horizon Lens"},
 Tesla={Surge="Hypercoil",Eclipse="Blackout",Arctic="Ice Storm",Prism="Plasma Arc"},
 Venom={Surge="Acid Rain",Eclipse="Nightshade",Arctic="Permafrost",Prism="Bubblegum"},
 Blaster={Surge="Bass Drop",Eclipse="Aftershock",Arctic="Glacier Beat",Prism="Disco Pulse"},
 Farm={Surge="Power Plant",Eclipse="Moon Garden",Arctic="Winter Bloom",Prism="Candy Orchard"},
 Idol={Surge="Solar Wind",Eclipse="Midnight Sun",Arctic="Frozen Crown",Prism="Opal Dawn"},
 Tide={Surge="Riptide",Eclipse="Ghost Ship",Arctic="Icebreaker",Prism="Coral Cruise"},
 Skywing={Surge="Mach One",Eclipse="Red Eye",Arctic="Whiteout",Prism="Cloud Dancer"},
}
function C.skinName(kind,key)
 local titles=towerSkinTitles[kind]
 return (titles and titles[key]) or (C.TowerSkins[key] and C.TowerSkins[key].Name) or "Classic"
end
function C.ownsTowerSkin(data,kind,key)
 local skin=C.TowerSkins[key]
 if not skin or not C.Towers[kind] then return false end
 if key=="Classic" then return true end
 if not data then return false end
 if skin.Global then return data.OwnedSkins~=nil and data.OwnedSkins[key]==true end
 if skin.XP then return ((data.Mastery and data.Mastery[kind]) or 0)>=skin.XP end
 local owned=data.OwnedTowerSkins and data.OwnedTowerSkins[kind]
 return owned~=nil and owned[key]==true
end
function C.skinFor(data,kind)
 local key=data and data.EquippedSkins and data.EquippedSkins[kind]
 if key and C.ownsTowerSkin(data,kind,key) then return key end
 local global=data and data.Skin
 if global and C.TowerSkins[global] and C.TowerSkins[global].Global and C.ownsTowerSkin(data,kind,global) then return global end
 return "Classic"
end
C.DefaultLoadout = {"Bolt","Boom","Chill"}
C.BoostCharges=3
C.BoostDuration=10
C.BoostCooldown=20 -- Recharge begins after the active interval ends.
C.BoostMultiplier=1.5
function C.validLoadout(value)
 if type(value)~="table" then return false end
 local count,seen=0,{}
 for index,key in pairs(value) do
  if type(index)~="number" or index%1~=0 or index<1 or index>3 or type(key)~="string" or not table.find(C.TowerOrder,key) or seen[key] then return false end
  seen[key]=true; count+=1
 end
 return count==3
end
function C.copyLoadout(value)
 if C.validLoadout(value) then return {value[1],value[2],value[3]} end
 -- Existing four-troop profiles keep their first three selections after migration.
 if type(value)=="table" then
  local seen,count,valid={},0,true
  for index,key in pairs(value) do
   if type(index)~="number" or index%1~=0 or index<1 or index>4 or type(key)~="string" or not table.find(C.TowerOrder,key) or seen[key] then valid=false end
   if type(key)=="string" then seen[key]=true end; count+=1
  end
  if valid and count==4 then return {value[1],value[2],value[3]} end
 end
 return {C.DefaultLoadout[1],C.DefaultLoadout[2],C.DefaultLoadout[3]}
end
C.TargetModes={"First","Last","Strongest","Close"}
C.FlightModes={"Follow","Hold","Pursuit"}
C.FlightSpeed=33
local pierce={Bolt=3,Boom=20,Chill=6,Sniper=4,Tesla=4,Venom=6,Blaster=12,Farm=0,Idol=20,Tide=5,Skywing=4}
for kind,value in pairs(pierce) do C.Towers[kind].Pierce=value end
C.Towers.Boom.DamageType="Explosive"
C.Towers.Chill.DamageType="Cold"
C.Towers.Sniper.DetectCamo=true; C.Towers.Tesla.DetectCamo=true
for key,t in pairs(C.Towers) do t.Role=t.Farm and "Economy" or ((key=="Chill" or key=="Venom" or key=="Tesla") and "Control" or "Damage") end
C.SacrificeRadius=18
C.Ascensions={
 {Name="DAWN AVATAR",Fee=1800,Required=750,Damage=3,Range=5,Splash=2,Speed=1.2},
 {Name="CELESTIAL AVATAR",Fee=4200,Required=2000,Damage=10,Range=12,Splash=5,Speed=1.6},
 {Name="SOLAR SOVEREIGN",Fee=9000,Required=5000,Damage=30,Range=20,Splash=8,Speed=2.1},
}
C.UpgradeNames = {{"Sharpened","Overcharged","Annihilator"},{"Quickfire","Rapidfire","Hyperspeed"}}
C.UpgradePaths={
 Bolt={{"Steel Darts","Spike Launcher","Siege Crusher"},{"Quick Loader","Radar Rig","Hyperdrive"}},
 Boom={{"Heavy Bore","Shell Rack","Siege Guns"},{"Fast Reload","Radar Scope","Auto Loader"}},
 Chill={{"Frost Barrel","Glacier Armor","Cryo Core"},{"Quick Chill","Radar Array","Blizzard"}},
 Sniper={{"Long Rail","Laser Sight","Rail Cannon"},{"Quick Mag","Recon Scope","Rapid Rail"}},
 Tesla={{"Wide Coils","Arc Forks","Storm Core"},{"Capacitors","Radar Coil","Overcharge"}},
 Venom={{"Extra Vials","Twin Spray","Bio Reactor"},{"Fast Pumps","Radar Probe","Auto Pump"}},
 Blaster={{"Pulse Ring","Wave Pods","Nova Core"},{"Quick Pulse","Radar Dome","Hyper Pulse"}},
 Farm={{"Crop Beds","Sun Garden","Gold Blooms"},{"Sprinklers","Harvest Drone","Auto Collector"}},
 Idol={{"Sun Blades","Solar Halo","Radiant Crown"},{"Energy Feed","Oracle Radar","Solar Engine"}},
 Tide={{"Deck Guns","Harpoons","Dreadnought"},{"Quick Crew","Radar Mast","Storm Sails"}},
 Skywing={{"Twin Gun Pods","Armor Plating","Heavy Batteries"},{"Boost Jets","Flight Radar","Afterburners"}},
}
function C.upgradeName(kind,branch,level) return C.UpgradePaths[kind][branch][level] end
C.Balloons = {
 {Name="Red",RetireRound=12,HP=1,Speed=8,Cost=30,Eco=3,Count=5,Round=1,Color=Color3.fromRGB(248,83,105)},
 {Name="Blue",RetireRound=14,HP=1,Speed=10,Cost=45,Eco=4,Count=5,Round=2,Color=Color3.fromRGB(63,156,255)},
 {Name="Green",RetireRound=16,HP=1,Speed=11,Cost=65,Eco=5,Count=5,Round=4,Color=Color3.fromRGB(77,226,156)},
 {Name="Yellow",RetireRound=18,HP=1,Speed=14,Cost=95,Eco=6,Count=5,Round=6,Color=Color3.fromRGB(255,210,74)},
 {Name="Purple",RetireRound=22,HP=1,Speed=15,Cost=140,Eco=8,Count=5,Round=9,Color=Color3.fromRGB(241,118,255)},
 {Name="Lead",HP=1,Speed=9,Cost=220,Eco=10,Count=4,Round=12,Color=Color3.fromRGB(137,154,184)},
 {Name="Ceramic",HP=10,Speed=7,Cost=650,Eco=0,Count=1,Round=16,Color=Color3.fromRGB(174,113,73)},
 {Name="White",RetireRound=24,HP=1,Speed=13,Cost=160,Eco=7,Count=5,Round=10,Color=Color3.fromRGB(245,245,231),FreezeImmune=true,Hint="Immune to ice damage and slows"},
 {Name="Black",RetireRound=24,HP=1,Speed=13,Cost=160,Eco=7,Count=5,Round=10,Color=Color3.fromRGB(47,52,67),BlastImmune=true,Hint="Immune to explosive damage"},
 {Name="MOAB",HP=200,Speed=6,Cost=900,Eco=0,Count=1,Round=16,Color=Color3.fromRGB(79,153,219),Boss=true,Size=1,Children={7,7,7,7},Hint="Armored blimp; splits into four Ceramics"},
 {Name="BFB",HP=650,Speed=4.8,Cost=2200,Eco=0,Count=1,Round=19,Color=Color3.fromRGB(213,84,95),Boss=true,Size=1.3,Children={10,10,10,10},Hint="Heavy blimp; splits into four MOABs"},
 {Name="ZOMG",HP=2400,Speed=3.2,Cost=6500,Eco=0,Count=1,Round=23,Color=Color3.fromRGB(112,161,88),Boss=true,Size=1.7,Children={11,11,11,11},Hint="Massive blimp; splits into four BFBs"},
 {Name="BAD",HP=10000,Speed=2.5,Cost=16000,Eco=0,Count=1,Round=26,Color=Color3.fromRGB(151,104,183),Boss=true,Size=2.1,ControlImmune=true,Children={12,12,17,17,17},Hint="Immune to slows and knockback; splits on defeat"},
 {Name="Pink",HP=1,Speed=14,Color=Color3.fromRGB(255,137,196)},
 {Name="Zebra",HP=1,Speed=14,Color=Color3.fromRGB(238,238,230),FreezeImmune=true,BlastImmune=true,Hint="Resists ice and explosive attacks"},
 {Name="Rainbow",HP=1,Speed=14,Color=Color3.fromRGB(255,169,71)},
 {Name="DDT",HP=400,Speed=22,Color=Color3.fromRGB(56,64,70),Boss=true,Size=.85,InnateCamo=true,LeadImmune=true,BlastImmune=true,Children={7,7,7,7},Hint="Fast camouflaged armored blimp; resists sharp and explosive attacks"},
}
-- Each enemy has an outer shell. Damage continues into these inner layers.
local layers={[2]={1},[3]={2},[4]={3},[14]={4},[5]={14,14},[8]={14,14},[9]={14,14},[6]={9,9},[15]={9,8},[16]={15,15},[7]={16,16},[10]={7,7,7,7},[11]={10,10,10,10},[12]={11,11,11,11},[17]={7,7,7,7},[13]={12,12,17,17,17}}
for tier,d in ipairs(C.Balloons) do
 if not d.Boss then d.HP=tier==7 and 10 or 1 end
 d.Children=layers[tier]
 local names={}
 for _,child in ipairs(d.Children or {}) do table.insert(names,C.Balloons[child].Name) end
 d.Layers=#names>0 and ("Inside: "..table.concat(names,", ")) or "Final layer; no enemies inside."
 if tier==17 then d.Layers="Inside: 4 Camo Regen Ceramics" end
end
C.Balloons[10].Hint="Armored blimp; splits into four Ceramics"
C.RegrowDelay=2.6
function C.fortifiable(tier) return tier==6 or tier==7 or C.Balloons[tier].Boss==true end
function C.shellHP(tier,fortified)
 if tier==6 and fortified then return 4 end
 return C.Balloons[tier].HP*((fortified and C.fortifiable(tier)) and 2 or 1)
end
function C.childFlags(parentTier,tier,flags)
 local d=C.Balloons[tier]; flags=flags or {}
 return {Camo=flags.Camo==true or d.InnateCamo==true or parentTier==17,Regen=not d.Boss and (flags.Regen==true or parentTier==17),Fortified=flags.Fortified==true and C.fortifiable(tier)}
end
function C.rbe(tier,flags,hp)
 flags=flags or {}; local total=hp or C.shellHP(tier,flags.Fortified)
 for _,child in ipairs(C.Balloons[tier].Children or {}) do total+=C.rbe(child,C.childFlags(tier,child,flags)) end
 return total
end
C.SendOrder={1,2,3,4,14,8,9,5,15,6,16,7,10,11,12,17,13}
-- Store KeyCode names so preferences remain serializable across devices and saves.
C.ControlActions={
 {Id="Troop1",Name="Troop slot 1",Group="Defense",Default="One"},
 {Id="Troop2",Name="Troop slot 2",Group="Defense",Default="Two"},
 {Id="Troop3",Name="Troop slot 3",Group="Defense",Default="Three"},
 {Id="Hero",Name="Place hero",Group="Defense",Default="H"},
 {Id="Ability",Name="Hero ability",Group="Defense",Default="Space"},
 {Id="TowerBoost",Name="Tower Boost",Group="Boosts",Default="Z"},
 {Id="BloonBoost",Name="Bloon Boost",Group="Boosts",Default="X"},
}
local sendKeys={"Q","W","E","R","T","Y","U","I","O","P","A","S","D","F","G","J","K"}
for index,tier in ipairs(C.SendOrder) do
 table.insert(C.ControlActions,{Id="Send"..tier,Name="Send "..C.Balloons[tier].Name,Group="Bloon sends",Default=sendKeys[index]})
end
C.BindableKeys={}
for code=65,90 do C.BindableKeys[string.char(code)]=true end
for _,key in ipairs({"One","Two","Three","Four","Five","Six","Seven","Eight","Nine","Zero",
 "Space","LeftShift","RightShift","LeftControl","RightControl","LeftAlt","RightAlt"}) do
 C.BindableKeys[key]=true
end
local controlIds={}
for _,action in ipairs(C.ControlActions) do controlIds[action.Id]=true end

local function settingsVolume(value)
 return type(value)=="number" and value==value and value>=0 and value<=1
end

function C.validSettings(value)
 if type(value)~="table" or not settingsVolume(value.Volume)
   or type(value.Effects)~="boolean" or type(value.Keybinds)~="table" then return false end
 for key in pairs(value) do
  if key~="Volume" and key~="Effects" and key~="Keybinds" then return false end
 end
 local assigned={}
 for id,key in pairs(value.Keybinds) do
  if not controlIds[id] or type(key)~="string" then return false end
  if key~="" then
   if not C.BindableKeys[key] or assigned[key] then return false end
   assigned[key]=true
  end
 end
 for _,action in ipairs(C.ControlActions) do
  if value.Keybinds[action.Id]==nil then return false end
 end
 return true
end

function C.copySettings(value)
 local source=type(value)=="table" and value or {}
 local result={Volume=settingsVolume(source.Volume) and source.Volume or 1,Effects=true,Keybinds={}}
 if type(source.Effects)=="boolean" then result.Effects=source.Effects end
 local bindings=type(source.Keybinds)=="table" and source.Keybinds or {}
 local assigned={}
 for _,action in ipairs(C.ControlActions) do
  local key=bindings[action.Id]
  if type(key)~="string" or (key~="" and not C.BindableKeys[key]) then key=action.Default end
  if assigned[key] then key="" end
  result.Keybinds[action.Id]=key
  if key~="" then assigned[key]=true end
 end
 return result
end

-- Send schedule: researched Battles 2 table with official 4.10–4.12 balance corrections.
C.SendVariants={
 [1]={{From=1,Until=11,Mode="Grouped",Count=8,Cost=20,Eco=1,Spacing=0.1}},
 [2]={{From=1,Until=2,Mode="Spaced",Count=5,Cost=15,Eco=0.8,Spacing=0.3},{From=3,Until=12,Mode="Grouped",Count=6,Cost=24,Eco=1.1,Spacing=0.1}},
 [3]={{From=2,Until=4,Mode="Spaced",Count=5,Cost=18,Eco=0.9,Spacing=0.23},{From=5,Until=16,Mode="Grouped",Count=5,Cost=35,Eco=1.4,Spacing=0.08}},
 [4]={{From=3,Until=6,Mode="Spaced",Count=5,Cost=24,Eco=1.2,Spacing=0.23},{From=7,Until=19,Mode="Grouped",Count=4,Cost=40,Eco=1.6,Spacing=0.06}},
 [14]={{From=4,Until=8,Mode="Spaced",Count=3,Cost=28,Eco=1.4,Spacing=0.3},{From=9,Until=50,Mode="Grouped",Count=4,Cost=60,Eco=2.3,Spacing=0.05}},
 [8]={{From=5,Until=9,Mode="Spaced",Count=3,Cost=30,Eco=1.5,Spacing=0.28},{From=10,Until=21,Mode="Grouped",Count=5,Cost=75,Eco=2.5,Spacing=0.07}},
 [9]={{From=6,Until=9,Mode="Spaced",Count=3,Cost=33,Eco=1.6,Spacing=0.25},{From=10,Until=25,Mode="Grouped",Count=5,Cost=85,Eco=2.9,Spacing=0.08}},
 [5]={{From=8,Until=10,Mode="Spaced",Count=4,Cost=70,Eco=3.3,Spacing=0.3},{From=11,Until=50,Mode="Grouped",Count=5,Cost=115,Eco=2.9,Spacing=0.035}},
 [15]={{From=9,Until=10,Mode="Spaced",Count=2,Cost=60,Eco=2.7,Spacing=0.3},{From=11,Until=29,Mode="Grouped",Count=3,Cost=120,Eco=3.5,Spacing=0.08}},
 [6]={{From=10,Until=11,Mode="Spaced",Count=2,Cost=60,Eco=2.8,Spacing=1},{From=12,Until=22,Mode="Grouped",Count=4,Cost=150,Eco=4.5,Spacing=0.15},{From=23,Until=50,Mode="Tight",Count=60,Cost=1200,Eco=7,Spacing=0.025}},
 [16]={{From=12,Until=12,Mode="Spaced",Count=1,Cost=70,Eco=2.8,Spacing=0.35},{From=13,Until=50,Mode="Grouped",Count=4,Cost=250,Eco=6,Spacing=0.1}},
 [7]={{From=13,Until=15,Mode="Spaced",Count=1,Cost=150,Eco=5,Spacing=0.65},{From=16,Until=23,Mode="Grouped",Count=2,Cost=350,Eco=5,Spacing=0.121},{From=24,Until=50,Mode="Tight",Count=30,Cost=3200,Eco=0,Spacing=0.04}},
 [10]={{From=17,Until=18,Mode="Spaced",Count=1,Cost=1000,Eco=0,Spacing=3},{From=19,Until=24,Mode="Grouped",Count=1,Cost=900,Eco=0,Spacing=0.5},{From=25,Until=50,Mode="Tight",Count=15,Cost=4500,Eco=-50,Spacing=0.067}},
 [11]={{From=20,Until=21,Mode="Spaced",Count=1,Cost=1600,Eco=-25,Spacing=3.5},{From=22,Until=26,Mode="Grouped",Count=1,Cost=1300,Eco=-25,Spacing=0.6},{From=27,Until=50,Mode="Tight",Count=10,Cost=10000,Eco=-150,Spacing=0.12}},
 [12]={{From=22,Until=23,Mode="Spaced",Count=1,Cost=5000,Eco=-100,Spacing=6},{From=24,Until=25,Mode="Grouped",Count=1,Cost=4500,Eco=-100,Spacing=1},{From=26,Until=29,Mode="Grouped",Count=1,Cost=4000,Eco=-100,Spacing=1},{From=30,Until=50,Mode="Tight",Count=4,Cost=12000,Eco=-400,Spacing=0.3}},
 [17]={{From=26,Until=27,Mode="Spaced",Count=1,Cost=2500,Eco=-150,Spacing=1.4},{From=28,Until=50,Mode="Grouped",Count=3,Cost=6250,Eco=-200,Spacing=0.2}},
 [13]={{From=30,Until=31,Mode="Spaced",Count=1,Cost=15000,Eco=-400,Spacing=7},{From=32,Until=50,Mode="Grouped",Count=1,Cost=15000,Eco=-400,Spacing=1}},
}
C.SpacedSendMultiplier=1.5
for _,variants in pairs(C.SendVariants) do for _,variant in ipairs(variants) do
 if variant.Mode=="Spaced" then variant.Spacing*=C.SpacedSendMultiplier end
end end
for tier,variants in pairs(C.SendVariants) do
 local d=C.Balloons[tier]; local first,last=variants[1],variants[#variants]
 d.Round=first.From; d.RetireRound=last.Until<50 and last.Until+1 or nil
 d.Cost=first.Cost; d.Count=first.Count; d.Eco=first.Eco
end
C.Balloons[6].LeadImmune=true; C.Balloons[5].EnergyImmune=true
C.Towers.Bolt.DamageType="Sharp"; C.Towers.Sniper.DamageType="Sharp"; C.Towers.Tide.DamageType="Sharp"
C.Towers.Tesla.DamageType="Energy"; C.Towers.Blaster.DamageType="Energy"
C.ModifierOrder={"Camo","Fortified","Regen"}
C.Modifiers={Camo={Cost=1.75,Round=12,Description="Requires camo detection; ordinary balloons only"},Fortified={Cost=2,Round=18,Description="Tougher shells: Lead 4 hits; Ceramic and blimps double health"},Regen={Cost=1.6,Round=8,Description="Ordinary balloons regrow one lost layer every 2.6 seconds without damage"}}
function C.modifiers(value)
 if value==nil then return {} end
 if type(value)~="table" then return nil end
 for key,flag in pairs(value) do if not C.Modifiers[key] or type(flag)~="boolean" then return nil end end
 return {Camo=value.Camo==true,Fortified=value.Fortified==true,Regen=value.Regen==true}
end
function C.sendVariant(tier,round)
 local list=C.SendVariants[tier]; if not list or (round~=nil and (type(round)~="number" or round~=round or math.abs(round)>1e6)) then return nil end
 round=round or list[1].From
 for _,variant in ipairs(list) do if round<=variant.Until then return variant end end
 return list[#list]
end
function C.enemyQuote(tier,packs,flags,round)
 local d=C.Balloons[tier]; local v=C.sendVariant(tier,round); if not d or not v then return nil end
 if packs~=1 then return nil end -- Every queue entry is exactly one purchase.
 flags=C.modifiers(flags); if not flags then return nil end
 local applied={Camo=not d.Boss and flags.Camo or d.InnateCamo==true,Regen=not d.Boss and flags.Regen or false,Fortified=(tier==6 or tier==7 or d.Boss==true) and flags.Fortified or false}
 local multiplier,unlock=1,v.From
 for _,key in ipairs(C.ModifierOrder) do
  local charged=applied[key] and not (key=="Camo" and d.InnateCamo)
  if charged then multiplier*=C.Modifiers[key].Cost; unlock=math.max(unlock,C.Modifiers[key].Round) end
 end
 local eco=v.Eco; if eco<0 and applied.Fortified then eco*=2 end
 return {Name=d.Name,Mode=v.Mode,Spacing=v.Spacing,Duration=v.Spacing*v.Count,Cost=math.ceil(v.Cost*multiplier-1e-8),Eco=eco,Count=v.Count,Round=unlock,RetireRound=d.RetireRound,VariantFrom=v.From,VariantUntil=v.Until,Groups={{Tier=tier,Count=v.Count,Flags=applied,Spacing=v.Spacing}}}
end
-- Retirement affects new purchases only; existing enemies and split children remain.
function C.quoteAvailability(quote,round)
 if not quote then return "Locked" end
 if quote.RetireRound and round>=quote.RetireRound then return "Retired" end
 if round<quote.Round then return "Locked" end
 return "Available"
end
function C.sendAvailability(tier,round,flags)
 return C.quoteAvailability(C.enemyQuote(tier,1,flags,round),round)
end
function C.seesCamo(kind,speedLevel,ascension) return not C.Towers[kind].Farm and (C.Towers[kind].DetectCamo or speedLevel>=2 or (ascension or 0)>=1) end
function C.canDamage(kind,tier)
 local d=C.Balloons[tier]; local t=kind and C.Towers[kind]
 return not t or not ((t.DamageType=="Cold" and d.FreezeImmune) or (t.DamageType=="Explosive" and d.BlastImmune) or (t.DamageType=="Sharp" and d.LeadImmune) or (t.DamageType=="Energy" and d.EnergyImmune))
end
-- Covers tower attacks alone. Hero abilities can still save a weak loadout.
-- Keep this advice optional and derive it from the same immunities used in battle.
function C.towerCoverage(loadout)
 local covers={Lead=false,Purple=false,Zebra=false,DDT=false,Camo=false}
 for _,key in ipairs(loadout) do
  if C.Towers[key].Farm then continue end
  covers.Camo=covers.Camo or C.seesCamo(key,0,0)
  for _,tier in ipairs({6,5,15,17}) do
   local name=C.Balloons[tier].Name
   if C.canDamage(key,tier) then covers[name]=true end
  end
 end
 return covers
end
C.Heroes = {
 Ember={Name="EMBER",Subtitle="Solar engineer",Cost=0,Color=Color3.fromRGB(255,171,71),Ability="SOLAR FLARE",Description="Deals 18 damage to every balloon in your arena.",Cooldown=35},
 Glacier={Name="GLACIER",Subtitle="Frost guardian",Cost=100,Color=Color3.fromRGB(107,221,255),Ability="DEEP FREEZE",Description="Slows all incoming balloons by 75% for 8 seconds.",Cooldown=35},
 Orbit={Name="ORBIT",Subtitle="Cosmic tactician",Cost=150,Color=Color3.fromRGB(191,154,255),Ability="SUPPLY DROP",Description="Earn $100 and +2 eco per drop at level 1. First drop after 20s. Drops add up to 12 eco per match.",Cooldown=40,InitialCooldown=20,DropEcoCap=12},
 Terra={Name="TERRA",Subtitle="Forest warden",Cost=125,Color=Color3.fromRGB(121,197,140),Ability="LIVING SHIELD",Description="Restore 18 lives and halve leak damage for 8 seconds.",Cooldown=42},
 Volt={Name="VOLT",Subtitle="Storm racer",Cost=175,Color=Color3.fromRGB(255,213,89),Ability="OVERDRIVE",Description="All your attacking towers fire 70% faster for 10 seconds.",Cooldown=38},
 Nyx={Name="NYX",Subtitle="Moonlight oracle",Cost=200,Color=Color3.fromRGB(161,165,239),Ability="GRAVITY WELL",Description="Push every balloon back 24 studs and deal 8 damage.",Cooldown=40},
}
C.HeroOrder={"Ember","Glacier","Orbit","Terra","Volt","Nyx"}
local heroDeployCosts={Ember=400,Glacier=500,Orbit=550,Terra=450,Volt=500,Nyx=600}
for key,cost in pairs(heroDeployCosts) do C.Heroes[key].MatchCost=cost end
C.HeroMilestones={
 Ember={[3]={Name="Afterburn",Description="Solar Flare leaves a burning effect."},[7]={Name="Fire Captain",Description="All attacking troops gain 10% damage."},[10]={Name="Supernova",Description="Stronger flare and shorter ability cooldown."},[20]={Name="Phoenix Crown",Description="Massive flare, stronger burn and a 20% damage aura."}},
 Glacier={[3]={Name="Long Winter",Description="Deep Freeze lasts longer."},[7]={Name="Ice Scout",Description="Glacier's own attacks detect camo."},[10]={Name="Polar Reach",Description="All troops gain 3 range."},[20]={Name="Absolute Zero",Description="Freezable enemies briefly stop before the slowing effect."}},
 Orbit={[3]={Name="Supply Expert",Description="Supply drops give extra cash and +3 eco until the cap."},[7]={Name="Harvest Link",Description="Farms produce 8% extra cash."},[10]={Name="Compound Interest",Description="Eco payouts gain a 5% bonus."},[20]={Name="Orbital Economy",Description="$180 drops, 15% farm bonus and 10% eco payout bonus."}},
 Terra={[3]={Name="Deep Roots",Description="Stronger healing and a longer shield."},[7]={Name="Living Fortress",Description="Maximum lives increase by 20."},[10]={Name="Renewal",Description="Shield also restores lives over its duration."},[20]={Name="World Guardian",Description="Permanent leak reduction and a stronger active shield."}},
 Volt={[3]={Name="Long Charge",Description="Overdrive lasts longer."},[7]={Name="Quick Hands",Description="All attacking troops gain 10% firing speed."},[10]={Name="Double Current",Description="Overdrive grants 2.2x firing speed."},[20]={Name="Thunder King",Description="3x Overdrive and temporary camo detection for all troops."}},
 Nyx={[3]={Name="Moon Sight",Description="Longer pushback and camo detection for Nyx."},[7]={Name="Gravity Field",Description="Targets slow after Gravity Well; all troops gain range."},[10]={Name="Crushing Gravity",Description="Gravity Well also damages a percentage of blimp health."},[20]={Name="Singularity",Description="Much stronger blimp damage and a larger range aura."}},
}
function C.heroXPNeeded(level) return 80+level*level*4 end
function C.heroTrainingCost(level) return math.floor(100+level^1.65*35) end
function C.heroStats(key,level)
 level=math.clamp(level or 1,1,20)
 local base={Ember={1.4,1.4,32},Glacier={1,1.8,30},Orbit={1,1.6,32},Terra={1.4,1.5,29},Volt={.8,.9,29},Nyx={2,2,36}}
 local v=base[key]
 return {Level=level,AttackDamage=v[1]*(1+(level-1)*.1),AttackCooldown=v[2],AttackRange=v[3],DetectCamo=level>=7 or (key=="Nyx" and level>=3),
  AbilityCooldown=C.Heroes[key].Cooldown*(level>=10 and .85 or 1),FlareDamage=18*(1+(level-1)*.12)*(level>=10 and 1.5 or 1)*(level>=20 and 1.5 or 1),Burn=level>=3 and (level>=20 and 12 or 3) or 0,
  FreezeDuration=8+(level>=3 and level*.2 or 0),DamageAura=key=="Ember" and (level>=20 and 1.2 or (level>=7 and 1.1 or 1)) or 1,
  RangeAura=(key=="Glacier" and level>=10) and 3 or ((key=="Nyx" and level>=7) and (level>=20 and 5 or 2) or 0),
  Cash=level>=20 and 180 or 100+(level-1)*4,Eco=level>=3 and 3 or 2,FarmAura=key=="Orbit" and (level>=20 and 1.15 or (level>=7 and 1.08 or 1)) or 1,
  EcoMultiplier=key=="Orbit" and (level>=20 and 1.10 or (level>=10 and 1.05 or 1)) or 1,
  Heal=18+(level-1),ShieldDuration=8+(level>=3 and 2 or 0),MaxLivesBonus=key=="Terra" and level>=7 and 20 or 0,
  ShieldFactor=level>=20 and .25 or .5,LeakFactor=key=="Terra" and level>=20 and .75 or 1,
  HasteDuration=10+(level>=3 and 2 or 0)+(level>=20 and 3 or 0),HasteMultiplier=level>=20 and 3 or (level>=10 and 2.2 or 1.7),SpeedAura=key=="Volt" and level>=7 and 1.1 or 1,
  Push=24+(level>=3 and 6 or 0)+(level>=10 and 6 or 0),GravityDamage=8*(1+(level-1)*.1),BossPercent=level>=20 and .1 or (level>=10 and .03 or 0),GravityDuration=level>=7 and 4 or 0}
end
function C.sellValue(spent) return math.floor(spent*70/100) end
C.Ranks={
 {Name="SEED",Min=0,Color=Color3.fromRGB(137,176,151)},
 {Name="BRONZE",Min=150,Color=Color3.fromRGB(202,148,100)},
 {Name="SILVER",Min=350,Color=Color3.fromRGB(189,204,222)},
 {Name="GOLD",Min=650,Color=Color3.fromRGB(255,207,91)},
 {Name="PLATINUM",Min=1000,Color=Color3.fromRGB(102,225,211)},
 {Name="DIAMOND",Min=1450,Color=Color3.fromRGB(110,176,255)},
 {Name="SKY MASTER",Min=2000,Color=Color3.fromRGB(214,146,255)},
}
function C.rank(rating)
 local index=1
 for i,r in ipairs(C.Ranks) do if rating>=r.Min then index=i end end
 return C.Ranks[index],C.Ranks[index+1]
end
function C.reward(tier)
 if tier==20 then return {Kind="Hero",Amount=1,Label="ORBIT HERO"} end
 if tier%5==0 then return {Kind="Gems",Amount=35,Label="35 GEMS"} end
 local n=60+tier*10
 return {Kind="Coins",Amount=n,Label=tostring(n).." COINS"}
end
function C.upgradeCost(kind,branch,level)
 return math.floor(C.Towers[kind].Cost*(.65+level*.7)*(branch==1 and 1.1 or 1))
end
function C.stats(kind,a,b,ascension,bonus)
 local t=C.Towers[kind]
 local stage=C.Ascensions[ascension or 0]
 return {Range=t.Farm and 0 or t.Range+a*2+(stage and stage.Range or 0),Damage=t.Damage*(1+a*.85)*(stage and stage.Damage or 1)*(bonus or 1),Cooldown=t.Cooldown/((1+b*.45)*(stage and stage.Speed or 1)),Pierce=(t.Pierce or 1)+a*2,Splash=t.Splash+a*1.2+(stage and stage.Splash or 0),Poison=(t.Poison or 0)*(1+a*.5),Farm=(t.Farm or 0)*(1+a*.65)}
end
function C.distanceToPath(x,z,mapKey)
 local map=C.Maps[mapKey] or C.Maps.SkyGarden
 local best=math.huge
 for _,path in ipairs({map.Path,map.SendPath or map.Path,map.BossSendPath or map.Path}) do
 for i=1,#path-1 do
  local a,b=path[i],path[i+1]
  local dx,dz=b[1]-a[1],b[2]-a[2]
  local t=math.clamp(((x-a[1])*dx+(z-a[2])*dz)/(dx*dx+dz*dz),0,1)
  best=math.min(best,math.sqrt((x-a[1]-t*dx)^2+(z-a[2]-t*dz)^2))
 end
 end
 return best
end
function C.mapAllows(mapKey,x,z,kind)
 local radius=C.placementRadius(kind)
 local def=kind and C.Towers[kind]
 if x<C.Arena.MinX or x>C.Arena.MaxX or z<C.Arena.MinZ or z>C.Arena.MaxZ or C.distanceToPath(x,z,mapKey)<3.6+radius then return false end
 local map=C.Maps[mapKey] or C.Maps.SkyGarden
 local water=false
 for _,area in ipairs(map.Water or {}) do
  local dist=math.sqrt((x-area[1])^2+(z-area[2])^2)
  if def and def.WaterOnly then if dist<=area[3]-radius then water=true end
  elseif dist<area[3]+radius then return false end
 end
 for _,area in ipairs(map.WaterRects or {}) do
  local dx,dz=math.abs(x-area.X),math.abs(z-area.Z)
  if def and def.WaterOnly then
   if dx<=area.W/2-radius and dz<=area.D/2-radius then water=true end
  elseif dx<area.W/2+radius and dz<area.D/2+radius then return false end
 end
 if def and def.WaterOnly and not water then return false end
 for _,ob in ipairs(map.Obstacles or {}) do if math.abs(x-ob.X)<ob.W/2+radius and math.abs(z-ob.Z)<ob.D/2+radius then return false end end
 for _,ob in ipairs((C.Maps[mapKey] or C.Maps.SkyGarden).Blocked) do if (x-ob[1])^2+(z-ob[2])^2<(ob[3]+radius)^2 then return false end end
 return true
end
function C.lineOfSight(mapKey,x1,z1,x2,z2)
 local map=C.Maps[mapKey] or C.Maps.SkyGarden
 for _,ob in ipairs(map.Obstacles or {}) do
  if ob.NoLOS then continue end
  local lo,hi=0,1; local blocked=true
  for _,axis in ipairs({{x1,x2-x1,ob.X-ob.W/2,ob.X+ob.W/2},{z1,z2-z1,ob.Z-ob.D/2,ob.Z+ob.D/2}}) do
   local origin,dir,min,max=table.unpack(axis)
   if math.abs(dir)<.00001 then if origin<min or origin>max then blocked=false; break end
   else local a,b=(min-origin)/dir,(max-origin)/dir; if a>b then a,b=b,a end; lo=math.max(lo,a); hi=math.min(hi,b); if lo>hi then blocked=false; break end end
  end
  if blocked and hi>=0 and lo<=1 then return false end
 end
 return true
end
-- Ordered natural groups run across roughly twenty-one seconds of each round.
-- Mixes introduce a counter before combining it with denser or concealed layers.
local naturalWaves={
 {{1,24,.85}},
 {{1,12,.45},{2,24,.62}},
 {{2,24,.44},{3,14,.70}},
 {{2,16,.32},{3,30,.50}},
 {{3,24,.40},{4,24,.45}},
 {{4,28,.35},{14,20,.55}},
 {{4,24,.25},{14,24,.35},{8,8,.80}},
 {{14,32,.30},{8,12,.48},{9,12,.48}},
 {{5,16,.25},{9,16,.35},{15,14,.80}},
 {{6,12,.55},{14,24,.20},{15,14,.70}},
 {{6,14,.40},{15,18,.40},{16,8,1.10}},
 {{14,16,.30,{Camo=true}},{6,12,.40},{15,16,.35},{16,12,.55}},
 {{8,18,.25},{9,18,.25},{16,18,.50},{15,8,.40,{Camo=true}}},
 {{16,12,.55,{Regen=true}},{8,18,.25},{9,18,.25},{7,6,1.00}},
 {{6,8,.55,{Camo=true}},{5,24,.20},{16,20,.35},{7,8,.70}},
 {{15,20,.25,{Regen=true}},{14,16,.20,{Camo=true}},{7,14,.55},{6,12,.45}},
 {{10,1,3.00},{16,24,.30},{7,12,.65},{9,10,.35,{Camo=true}}},
 {{10,2,2.00},{16,12,.40,{Camo=true,Regen=true}},{6,12,.45,{Fortified=true}},{7,8,.90,{Fortified=true}}},
 {{10,3,1.50},{6,14,.40,{Fortified=true}},{16,20,.30,{Regen=true}},{7,10,.55}},
 {{11,1,3.00},{10,3,.80},{7,14,.60,{Fortified=true}},{16,20,.38}},
 {{11,1,3.00},{10,4,1.00},{7,14,.65,{Fortified=true}},{16,14,.40,{Camo=true,Regen=true}}},
 {{11,2,2.00},{10,4,1.00},{7,16,.55,{Fortified=true}},{16,12,.40,{Camo=true,Regen=true}}},
 {{11,2,2.00},{10,6,.70},{7,18,.50,{Fortified=true}},{15,16,.25,{Camo=true,Regen=true}}},
 {{12,1,4.00},{11,2,2.00},{7,16,.60,{Fortified=true}},{16,12,.30,{Camo=true,Regen=true}}},
 {{12,1,4.00},{11,1,3.00,{Fortified=true}},{10,4,.80},{7,20,.55,{Fortified=true}}},
 {{12,1,4.00},{11,2,2.00},{17,2,1.50},{7,14,.70,{Fortified=true}}},
 {{12,2,3.00},{11,2,2.00,{Fortified=true}},{17,3,1.00},{7,16,.50,{Fortified=true}}},
 {{12,2,2.00},{11,3,1.50,{Fortified=true}},{17,4,.70},{7,18,.55,{Fortified=true}}},
 {{12,1,4.00,{Fortified=true}},{11,4,1.20},{17,6,.60},{7,16,.55,{Fortified=true}}},
 {{13,1,5.00},{12,2,2.00},{17,6,.60},{7,16,.55,{Fortified=true}}},
}
function C.naturalWave(round)
 round=math.clamp(math.floor(round),1,C.MaxRounds)
 local source=naturalWaves[round]
 local normalization=1
 if not source then
  local late=round-30
  source={{13,1+math.floor(late/3),1.40,round>=34 and {Fortified=true} or nil},
   {12,2+math.floor(late/3),.80,round>=33 and {Fortified=true} or nil},
   {17,6+late*2,.20},{7,16+late*2,.20,{Fortified=true,Camo=true,Regen=true}}}
  local duration=0
  for _,group in ipairs(source) do duration+=group[2]*group[3] end
  normalization=21.6/duration
 end
 local groups={}
 for _,group in ipairs(source) do
  table.insert(groups,{Tier=group[1],Count=group[2],Spacing=group[3]*normalization,
   Flags=group[4] and table.clone(group[4]) or {}})
 end
 return groups
end
return C

local C=require(game.ReplicatedStorage.BalloonRivals.Config)
local V={}
function V.part(parent,name,size,pos,color,shape)
 local p=Instance.new("Part"); p.Name=name; p.Size=size; p.Position=pos
 p.Color=color; p.Anchored=true; p.CanCollide=false; p.CanTouch=false
 p.TopSurface=Enum.SurfaceType.Smooth; p.BottomSurface=Enum.SurfaceType.Smooth
 if shape then p.Shape=shape end
 p.Parent=parent; return p
end
local navy=Color3.fromRGB(27,28,61)
local cream=Color3.fromRGB(246,250,255)
local function disc(parent,name,pos,radius,height,color)
 local p=V.part(parent,name,Vector3.new(height,radius*2,radius*2),pos,color,Enum.PartType.Cylinder)
 p.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2); return p
end
function V.ring(parent,name,pos,radius,color)
 for i=1,12 do
  local a=i*math.pi/6
  local p=V.part(parent,name,Vector3.new(.28,.18,radius*.48),pos+Vector3.new(math.cos(a)*radius,0,math.sin(a)*radius),color)
  p.CFrame*=CFrame.Angles(0,-a,0); p.Material=Enum.Material.Neon
 end
end
-- Cylindrical hardware faces forward (-Z), matching the avatar's weapon direction.
local iceWhite=Color3.fromRGB(230,247,249)
local steel=Color3.fromRGB(118,150,167)
local function tube(parent,name,pos,length,radius,color)
 local p=V.part(parent,name,Vector3.new(length,radius*2,radius*2),pos,color,Enum.PartType.Cylinder)
 p.CFrame=CFrame.new(pos)*CFrame.Angles(0,math.pi/2,0); return p
end
local function spikedBall(parent,pos,radius,color)
 local body=V.part(parent,"SpikeBallCore",Vector3.one*radius*2,pos,color or navy,Enum.PartType.Ball); body.Material=Enum.Material.Metal
 for axis=1,3 do for _,direction in ipairs({-1,1}) do
  local offset=axis==1 and Vector3.new(direction,0,0) or (axis==2 and Vector3.new(0,direction,0) or Vector3.new(0,0,direction))
  local size=axis==1 and Vector3.new(radius*.72,radius*.27,radius*.27) or (axis==2 and Vector3.new(radius*.27,radius*.72,radius*.27) or Vector3.new(radius*.27,radius*.27,radius*.72))
  V.part(parent,"SpikeBase",size,pos+offset*radius*.97,steel).Material=Enum.Material.Metal
  V.part(parent,"SpikeTip",size*.45,pos+offset*radius*1.45,cream).Material=Enum.Material.Metal
 end end
 for _,sign in ipairs({-1,1}) do
  local p=V.part(parent,"DiagonalSpike",Vector3.new(radius*.27,radius*.27,radius*.82),pos+Vector3.new(sign*radius*.85,0,-radius*.85),cream)
  p.CFrame*=CFrame.Angles(0,sign*math.pi/4,0); p.Material=Enum.Material.Metal
 end
 return body
end
local function ballLauncher(parent,pos,power,color)
 local barrelRadius=power>=3 and 1.42 or 1.2
 local length=power>=3 and 5.2 or 4.45
 local y=3.55
 V.part(parent,"LauncherCradle",Vector3.new(3.6,.6,3.4),pos+Vector3.new(0,2.45,-1.35),steel)
 tube(parent,"LauncherBarrel",pos+Vector3.new(0,y,-2.05),length,barrelRadius,navy).Material=Enum.Material.Metal
 local front=-2.05-length/2
 tube(parent,"LauncherBreech",pos+Vector3.new(0,y,.2),.65,barrelRadius*1.16,steel)
 tube(parent,"LauncherMuzzle",pos+Vector3.new(0,y,front+.2),.72,barrelRadius*1.18,color)
 tube(parent,"LauncherBore",pos+Vector3.new(0,y,front-.19),.14,barrelRadius*.8,Color3.fromRGB(13,23,31))
 for _,sign in ipairs({-1,1}) do
  V.part(parent,"LauncherBrace",Vector3.new(.42,.5,length-.7),pos+Vector3.new(sign*barrelRadius,y-.7,-2),cream)
  local wheel=disc(parent,"LauncherHandwheel",pos+Vector3.new(sign*1.8,3.2,-.3),.65,.25,color)
  wheel.CFrame=CFrame.new(wheel.Position)*CFrame.Angles(0,math.pi/2,0)
 end
 V.part(parent,"BallHopper",Vector3.new(2.7,.45,2.7),pos+Vector3.new(2.1,4.4,.7),steel)
 spikedBall(parent,pos+Vector3.new(2.1,5.25,.7),power>=3 and .92 or .72,navy)
 if power>=3 then
  V.part(parent,"LauncherShield",Vector3.new(4.6,1.2,.45),pos+Vector3.new(0,2.3,-3.7),color)
  for _,sign in ipairs({-1,1}) do V.part(parent,"ShieldRivet",Vector3.new(.28,.28,.16),pos+Vector3.new(sign*1.8,2.4,-3.99),cream,Enum.PartType.Ball) end
  tube(parent,"LauncherReinforcement",pos+Vector3.new(0,y,-1.5),.45,barrelRadius*1.15,steel)
 end
end

local function shotOrigin(parent,pos)
 local p=V.part(parent,"ShotOrigin",Vector3.new(.12,.12,.12),pos,navy)
 p.Transparency=1; p.CanQuery=false; return p
end
-- Only Roblox-published rigid hats. See AVATARS.md for the Marketplace links.
-- Generate one disposable R6 mannequin per role, on the server, outside the
-- simulation. Clients reuse the same sanitized meshes for all preview frames.
local headwear={
 Bolt=116073839, Boom=21719257, Chill=99855766, Sniper=14132946,
 Tesla=93000816, Venom=262391075, Blaster=64038980, Farm=116778296,
 Idol=2620474204, Tide=1098283, Skywing=7703182,
 Ember=74891102, Glacier=111776284, Orbit=1081366, Volt=119085213,
 Terra=116074709, Nyx=156485763,
}
local wardrobe=game.ReplicatedStorage.BalloonRivals
local runService=game:GetService("RunService")
local avatarRuntime=runService.IsServer~=nil
local function resizePart(part,factor)
 part.Size*=factor
 -- File meshes are sized in studs, unlike the built-in R6 Head mesh.
 if part.Name=="CatalogHat" then
  local mesh=part:FindFirstChildOfClass("SpecialMesh")
  if mesh and mesh.MeshType==Enum.MeshType.FileMesh then
   mesh.Scale*=factor
   mesh.Offset*=factor
  end
 end
end

local function publishHat(folder,key)
 local description=Instance.new("HumanoidDescription")
 description.HatAccessory=tostring(headwear[key])
 local players=game:GetService("Players")
 local ok,rig=pcall(function()
  return players:CreateHumanoidModelFromDescriptionAsync(description,Enum.HumanoidRigType.R6,Enum.AssetTypeVerification.Always)
 end)
 description:Destroy()
 if not ok or not rig then return end
 local head=rig:FindFirstChild("Head")
 local accessory=rig:FindFirstChildOfClass("Accessory")
 local handle=accessory and accessory:FindFirstChild("Handle")
 if head and handle and (handle:IsA("MeshPart") or handle:FindFirstChildOfClass("SpecialMesh")) then
  local weld=handle:FindFirstChild("AccessoryWeld")
  local relative=head.CFrame:ToObjectSpace(handle.CFrame)
  if weld and weld.Part0==handle and weld.Part1==head then
   relative=weld.C1*weld.C0:Inverse()
  elseif weld and weld.Part1==handle and weld.Part0==head then
   relative=weld.C0*weld.C1:Inverse()
  end
  -- Keep only an anchored decorative handle. Never parent the character or
  -- accessory into the DataModel, and never import scripts or physics joints.
  for _,child in ipairs(handle:GetChildren()) do
   if child:IsA("SpecialMesh") or child:IsA("SurfaceAppearance") then
    child:ClearAllChildren()
   else
    child:Destroy()
   end
  end
  handle.Name=key
  handle.Anchored=true; handle.CanCollide=false; handle.CanTouch=false; handle.CanQuery=false
  handle.CFrame=relative
  handle:SetAttribute("HatId",headwear[key])
  handle.Parent=folder
 end
 rig:Destroy()
end
if avatarRuntime and runService:IsServer() and not wardrobe:FindFirstChild("RosterHats") then
 local cache=Instance.new("Folder")
 cache.Name="RosterHats"; cache.Parent=wardrobe
 local order={"Idol","Chill","Boom","Bolt","Ember","Skywing","Glacier","Orbit","Volt","Terra","Nyx","Sniper","Tesla","Venom","Blaster","Farm","Tide"}
 -- Two background workers avoid a burst of seventeen simultaneous requests.
 for first=1,2 do
  task.defer(function()
   for index=first,#order,2 do
    local key=order[index]
    local ok=pcall(publishHat,cache,key)
    if not ok or not cache:FindFirstChild(key) then
     cache:SetAttribute(key.."Unavailable",true)
    end
    task.wait(.12)
   end
  end)
 end
end
local defaultHats={
 Bolt="RangerHelmet RangerCrest HelmetPeak RangerEarGuard RangerBadge",
 Boom="BombardierHelmet BombardierBrim BombardierBadge HearingProtector EarDisc",
 Chill="ParkaHood ParkaCrown ParkaLining",
 Sniper="ScoutHoodRim ScoutHood ScoutBill BillInset FalconFin",
 Tesla="InsulatedHood HoodCrown HoodStripe ShockBrow InsulatorEar InsulatorPad",
 Venom="LabHood LabHelmet HelmetStripe",
 Blaster="HeadphoneBand BandCushion HeadphoneHinge HeadphonePad HeadphoneShell HeadphoneShine",
 Farm="HatBrimShadow StrawBrim StrawHatBand StrawHatCrown HatTop",
 Idol="CrownBand CrownEdge CrownPoint",
 Tide="Tricorn TricornCrown TricornFlap HatBand HatCrest",
 Skywing="FlightHelmet FlightStripe",
 Ember="EmberHairBack EmberHairCap EmberFlameSweep EmberFlameTip EmberHairShine",
 Glacier="GlacierHelmetBack GlacierHelmetDome GlacierHelmetBrim GlacierHelmetCrest GlacierEarCover GlacierEarInlay",
 Orbit="OrbitalHelmetRear OrbitalHelmetShell HelmetCrownGlint VisorBrowSeal VisorRim HelmetCheekGuard HelmetComms CommsGlow",
 Volt="RacerShellRear RacerShell RaceStripe RacerPeak RacerPeakAccent RacerEarpiece RacerEarpieceCap RacerEarInset",
 Terra="RangerBrim RangerCap CapTop CapBand CapLeaf CapLeafClasp",
 Nyx="HoodBack HoodCap HoodPanel HoodBrow HoodSeam",
}
local function dressAvatar(model,key)
 model:SetAttribute("CatalogHatId",headwear[key])
 local head=model:FindFirstChild("Head")
 if not avatarRuntime or not head then return end
 local function equip(template)
  if not head.Parent or not template or model:FindFirstChild("CatalogHat") then return end
  -- A cache Part can replicate one frame before its mesh. Never swap the
  -- complete procedural hat for a bare handle while its child is in transit.
  if not template:IsA("MeshPart") and not template:FindFirstChildOfClass("SpecialMesh") then
   task.defer(function()
    for _=1,40 do
     if not head.Parent or not template.Parent then return end
     if template:FindFirstChildOfClass("SpecialMesh") then equip(template); return end
     task.wait(.05)
    end
   end)
   return
  end
  local hat=template:Clone()
  hat.Name="CatalogHat"
  local factor=head.Size.Y
  resizePart(hat,factor)
  local relative=template.CFrame
  hat.CFrame=head.CFrame*CFrame.new(relative.Position*factor)*relative.Rotation
  hat.Transparency=math.max(hat.Transparency or 0,head.Transparency or 0)
  hat.Parent=model
  -- Remove only the substitute hat. Keep goggles, face gear and role props.
  local names=" "..defaultHats[key].." "
  for _,part in ipairs(model:GetChildren()) do
   if part:IsA("BasePart") and string.find(names," "..part.Name.." ",1,true) then part:Destroy() end
  end
 end
 local cache=wardrobe:FindFirstChild("RosterHats")
 local ready=cache and cache:FindFirstChild(key)
 if ready then equip(ready)
 elseif not (cache and cache:GetAttribute(key.."Unavailable")) then
  task.defer(function()
   local folder=cache or wardrobe:WaitForChild("RosterHats",20)
   if folder and head.Parent then equip(folder:WaitForChild(key,45)) end
  end)
 end
end

local function scaleGeometry(container,origin,factor,pivot)
 for _,part in ipairs(container:GetDescendants()) do
  if part:IsA("BasePart") and part~=pivot then
   resizePart(part,factor)
   part.CFrame=CFrame.new(origin+(part.Position-origin)*factor)*part.CFrame.Rotation
  end
 end
end
-- World recruits are enlarged explicitly. Gallery and lobby callers keep native size.
-- The invisible aim root stays fixed so yaw, ground contact and attack ranges agree.
function V.setBattleScale(model,factor)
 factor=math.clamp(factor or 1,1,2)
 local previous=model:GetAttribute("BattleScale") or 1
 if factor~=previous then
  local origin=model.PrimaryPart.Position-Vector3.new(0,2.5,0)
  scaleGeometry(model,origin,factor/previous,model.PrimaryPart)
 end
 model:SetAttribute("BattleScale",factor)
 return model
end
function V.muzzlePosition(model)
 local upgraded=model:FindFirstChild("UpgradeVisuals")
 if upgraded then for _,part in ipairs(upgraded:GetDescendants()) do if part.Name=="ShotOrigin" and part:IsA("BasePart") then return part.Position end end end
 local aircraft=model:FindFirstChild("Aircraft")
 local base=(aircraft and aircraft:FindFirstChild("ShotOrigin")) or model:FindFirstChild("ShotOrigin")
 return base and base.Position or (model.PrimaryPart and model.PrimaryPart.Position) or Vector3.zero
end
-- Ground troops and pilots share the same facial proportions.
local recruitSkin={
 Bolt=Color3.fromRGB(242,184,127), Boom=Color3.fromRGB(168,103,73),
 Chill=Color3.fromRGB(244,203,167), Sniper=Color3.fromRGB(126,80,58),
 Tesla=Color3.fromRGB(210,147,109), Venom=Color3.fromRGB(222,164,116),
 Blaster=Color3.fromRGB(154,92,67), Farm=Color3.fromRGB(240,179,121),
 Idol=Color3.fromRGB(213,148,85), Tide=Color3.fromRGB(232,170,119),
}
local skinTrim={
 Neon=Color3.fromRGB(120,255,198),
 Sunset=Color3.fromRGB(255,139,207),
}
local rgb=Color3.fromRGB
local outfits={
 Surge={Body=rgb(29,77,75),Ink=rgb(16,29,45),Highlight=rgb(244,255,220),Accent=rgb(255,204,46)},
 Eclipse={Body=rgb(61,34,111),Ink=rgb(20,13,49),Highlight=rgb(222,203,255),Accent=rgb(255,136,76)},
 Arctic={Body=rgb(228,249,255),Ink=rgb(17,54,107),Highlight=rgb(245,253,255),Accent=rgb(37,144,253)},
 Prism={Body=rgb(127,61,239),Ink=rgb(43,22,83),Highlight=rgb(255,225,103),Accent=rgb(46,241,255)},
}
local function towerPaint(kind,skin)
 local theme=outfits[skin]
 if theme then
  local paint=table.clone(theme)
  paint.Trim=C.TowerSkins[skin].Color
  paint.Skin=skin; paint.Theme=true
  return paint
 end
 local accent=C.Towers[kind].Color
 local trim=skinTrim[skin] or accent
 local body=accent
 if kind=="Farm" then body=Color3.fromRGB(99,179,104) end
 return {
  Trim=trim,
  Body=body:Lerp(trim,.23):Lerp(navy,.07),
  Highlight=trim:Lerp(cream,.67),
  Accent=accent,
  Ink=navy,
 }
end
local function towerParts(model,origin)
 return function(name,x,y,z,width,height,depth,color,shape)
  return V.part(model,name,Vector3.new(width,height,depth),origin+Vector3.new(x,y,z),color,shape)
 end
end
-- A compact six-piece Roblox silhouette. The rounded Roblox mesh and built-in
-- face are bundled with Studio. A cylinder plus painted expression supports
-- geometry-only exporters that do not implement engine meshes or decals.
local function avatarHead(model,center,skin,scale)
 if avatarRuntime then
  local head=V.part(model,"Head",Vector3.new(2,1,1)*scale,center,skin)
  local mesh=Instance.new("SpecialMesh")
  mesh.MeshType=Enum.MeshType.Head; mesh.Scale=Vector3.one*1.25; mesh.Parent=head
  local face=Instance.new("Decal")
  face.Name="face"; face.Face=Enum.NormalId.Front
  face.Texture="rbxasset://textures/face.png"; face.Parent=head
 else
  local p=towerParts(model,center)
  local ink=Color3.fromRGB(23,20,34)
  disc(model,"Head",center,scale*.63,scale*.92,skin)
  for _,sign in ipairs({-1,1}) do
   disc(model,"HeadCurve",center+Vector3.new(0,sign*.46*scale,0),scale*.58,.09*scale,skin)
   p("Eye",sign*.206*scale,.088*scale,-.59*scale,.11*scale,.186*scale,.09*scale,ink,Enum.PartType.Ball)
   local corner=p("SmileCorner",sign*.157*scale,-.148*scale,-.650*scale,.13*scale,.041*scale,.046*scale,ink)
   corner.CFrame*=CFrame.Angles(0,sign*-.24,sign*.55)
  end
  p("Smile",0,-.175*scale,-.690*scale,.236*scale,.044*scale,.043*scale,ink)
 end
end
local function recruit(model,pos,skin,paint)
 local p=towerParts(model,pos)
 local root=p("Root",0,2.5,0,.2,.2,.2,navy)
 root.Transparency=1; root.CanQuery=false
 local role=model:GetAttribute("Kind") or model:GetAttribute("Hero")
 local hero=model:GetAttribute("Hero")~=nil
 local ink=paint.Ink
 local cloth=paint.Body
 local trim=paint.Trim
 local white=Color3.fromRGB(251,252,255)
 local pants=cloth:Lerp(ink,.75)
 p("Torso",0,3.57,0,2.26,2.04,1.56,cloth)
 p("Collar",0,4.49,-.01,1.52,.23,1.59,trim)
 p("Harness",0,2.62,0,2.31,.31,1.59,ink)
 p("Buckle",0,2.62,-.83,.42,.22,.10,trim)
 p("JacketZip",0,3.58,-.795,.095,1.55,.054,ink)
 local forward=({Bolt=.10,Boom=.13,Chill=.13,Sniper=.12,Venom=.1,Blaster=.08,Tide=.12})[role] or 0
 for _,side in ipairs({-1,1}) do
  local limb=side<0 and "Right " or "Left "
  local stride=side*(hero and .15 or .085)
  p(limb.."Leg",side*.56,1.88,stride,1.1,1.45,1.23,pants)
  p("KneePatch",side*.56,1.85,stride-.64,.78,.34,.07,cloth:Lerp(ink,.42))
  p("Boot",side*.56,1.22,stride-.093,1.12,.54,1.48,ink)
  p("Sole",side*.56,.97,stride-.093,1.15,.18,1.50,paint.Highlight)
  p("SneakerTab",side*.56,1.23,stride-.861,.53,.12,.06,trim)
  local x=side*1.71
  local arm=p(limb.."Arm",x,3.67,-.06,1.11,1.78,1.34,cloth)
  arm.CFrame*=CFrame.Angles(forward,0,0)
  p("Shoulder",x,4.30,0,1.14,.48,1.39,trim)
  p("SleeveStripe",x,4.001,-.03,1.135,.108,1.39,paint.Highlight)
  p("Cuff",x,2.94,-.05-forward,1.16,.31,1.39,ink)
  p("Hand",x,2.53,-.065-forward*1.3,1.03,.56,1.17,skin)
  local notch=p("JacketYoke",side*.64,4.14,-.817,.99,.22,.13,paint.Highlight)
  notch.CFrame*=CFrame.Angles(0,0,side*.32)
 end
 avatarHead(model,pos+Vector3.new(0,5.48,.01),skin,1.67)
 if hero then
  -- The hero sash and asymmetric captain's braid are visible from either side.
  local sash=p("CaptainSash",-.60,3.40,-.87,.27,1.84,.12,trim)
  sash.CFrame*=CFrame.Angles(0,0,-.37)
  for _,y in ipairs({3.31,3.57}) do
   local braid=p("CaptainBraid",-1.71,y,-.78,.82,.14,.075,Color3.fromRGB(255,225,102))
   braid.CFrame*=CFrame.Angles(0,0,.28)
  end
 end
 return root
end

local towerKits={}
local towerPower={}

local function coverRecruitParts(model,names)
 for _,name in ipairs(names) do
  for _,part in ipairs(model:GetChildren()) do
   if part.Name==name and part:IsA("BasePart") then
    part.Transparency=1
    part.CanQuery=false
   end
  end
 end
end

local function toyBarrel(m, pos, paint, name, x, y, front, length, radius)
 tube(m, name.."Barrel", pos+Vector3.new(x,y,front+length/2), length, radius, paint.Body)
 tube(m, name.."Breech", pos+Vector3.new(x,y,front+length-.15), .6, radius*1.16, paint.Ink)
 tube(m, name.."Band", pos+Vector3.new(x,y,front+.64), .36, radius*1.07, paint.Highlight)
 tube(m, name.."Ring", pos+Vector3.new(x,y,front+.03), .4, radius*1.18, paint.Trim)
 tube(m, name.."Bore", pos+Vector3.new(x,y,front-.181), .028, radius*.73, paint.Ink)
end

towerKits.Bolt=function(m,pos,paint)
 local p=towerParts(m,pos)
 p("RangerHelmet",0,6.60,.07,2.65,1.30,2.48,paint.Trim,Enum.PartType.Ball)
 p("RangerCrest",0,6.63,-1.176,.51,.31,.22,paint.Highlight)
 p("HelmetPeak",0,6.34,-1.12,2.72,.22,.91,paint.Ink)
 for _,x in ipairs({-1.27,1.27}) do
  p("RangerEarGuard",x,5.69,.07,.34,1.38,1.33,paint.Ink,Enum.PartType.Ball)
  p("RangerBadge",x*1.12,5.72,-.19,.19,.72,.72,paint.Highlight,Enum.PartType.Ball)
 end
 for _,x in ipairs({-1.31,1.31}) do
  tube(m,"DartBarrel",pos+Vector3.new(x,3.43,-2.04),2.48,.46,paint.Trim)
  tube(m,"DartBarrel",pos+Vector3.new(x,3.43,-1.18),.55,.53,paint.Highlight)
  tube(m,"Muzzle",pos+Vector3.new(x,3.43,-3.27),.52,.56,paint.Ink)
  tube(m,"Muzzle",pos+Vector3.new(x,3.43,-3.55),.075,.29,paint.Highlight)
 end
 p("Magazine",0,3.48,1.24,2.16,1.39,.86,paint.Ink)
 for _,x in ipairs({-.57,.57}) do
  p("Magazine",x,3.48,1.70,.84,.91,.18,paint.Trim)
 end
 return Vector3.new(1.31,3.43,-3.64)
end

towerPower.Bolt=function(m,folder,pos,paint,a)
 for _,part in ipairs(m:GetChildren()) do
  if part.Name=="DartBarrel" or part.Name=="Muzzle" or part.Name=="Magazine" then
   part.Transparency=a>=2 and 1 or 0
   part.CanQuery=a<2
  end
 end
 if a==0 then return nil end
 local p=towerParts(folder,pos)
 if a==1 then
  for _,x in ipairs({-1.31,1.31}) do
   tube(folder,"SteelMuzzle",pos+Vector3.new(x,3.43,-3.70),.55,.59,paint.Highlight)
   tube(folder,"DartBore",pos+Vector3.new(x,3.43,-3.985),.04,.34,paint.Ink)
   p("DartCharge",x,4.02,-2.26,.59,.36,1.38,paint.Accent)
  end
  return Vector3.new(1.31,3.43,-4.06)
 end
 ballLauncher(folder,pos,a,paint.Trim)
 local barrel=folder:FindFirstChild("LauncherBarrel")
 barrel.Color=paint.Body
 barrel.Material=Enum.Material.SmoothPlastic
 local collarZ=a==3 and -3.18 or -2.90
 tube(folder,"RangerLauncherCollar",pos+Vector3.new(0,3.55,collarZ),.34,a==3 and 1.49 or 1.27,paint.Highlight)
 if a==3 then
  p("LauncherCrest",0,6.98,-.06,.9,.46,1.93,paint.Trim,Enum.PartType.Ball)
 end
 local length=a==3 and 5.2 or 4.45
 return Vector3.new(0,3.55,-2.05-length/2-.35)
end

towerKits.Boom=function(m,pos,paint)
 local p=towerParts(m,pos)
 p("BombardierHelmet",0,6.47,.08,2.75,1.56,2.55,paint.Trim,Enum.PartType.Ball)
 p("BombardierBrim",0,6.26,-.12,2.96,.26,2.66,paint.Ink,Enum.PartType.Ball)
 p("BombardierBadge",0,6.63,-1.171,.65,.35,.22,paint.Highlight)
 p("BombardierChinGuard",0,4.72,-.63,2.17,.38,1.58,paint.Body,Enum.PartType.Ball)
 for _,x in ipairs({-1.28,1.28}) do
  p("HearingProtector",x,5.73,.1,.51,1.19,1.24,paint.Ink,Enum.PartType.Ball)
  p("EarDisc",x*1.15,5.75,.09,.18,.67,.68,paint.Accent,Enum.PartType.Ball)
 end
 toyBarrel(m,pos,paint,"Mortar",0,3.44,-3.65,3.29,1.09)
 p("MortarCradle",0,2.40,-1.67,2.92,.54,2.39,paint.Ink)
 for _,x in ipairs({-1.41,1.41}) do
  p("MortarWheel",x,3.01,-1.17,.54,1.02,1.03,paint.Trim,Enum.PartType.Ball)
 end
 p("AmmoChest",0,3.0,1.22,2.23,1.47,1.14,paint.Trim)
 p("AmmoChestLid",0,3.78,1.23,2.36,.23,1.26,paint.Highlight)
 return Vector3.new(0,3.44,-3.89)
end

towerPower.Boom=function(_,folder,pos,paint,a)
 if a==0 then return nil end
 local p=towerParts(folder,pos)
 tube(folder,"HeavyMuzzle",pos+Vector3.new(0,3.44,-4.03),.65,1.37,paint.Trim)
 tube(folder,"HeavyMuzzleLip",pos+Vector3.new(0,3.44,-4.39),.18,1.47,paint.Highlight)
 tube(folder,"HeavyMuzzleBore",pos+Vector3.new(0,3.44,-4.49),.04,.93,paint.Ink)
 if a>=2 then
  p("ShellRack",0,3.23,1.83,2.58,.29,1.38,paint.Ink)
  for _,x in ipairs({-.8,0,.8}) do
   p("SpareShell",x,3.86,1.90,.60,1.42,.60,paint.Body,Enum.PartType.Ball)
   p("ShellCap",x,4.30,1.90,.61,.53,.61,paint.Highlight,Enum.PartType.Ball)
  end
 end
 if a>=3 then
  for _,x in ipairs({-2.33,2.33}) do
   toyBarrel(folder,pos,paint,"SiegeGun",x,3.1,-3.34,2.37,.62)
   p("SiegeBrace",x*.77,2.32,-1.55,.74,.53,1.72,paint.Ink)
  end
  p("BombardierBanner",0,6.6,1.46,1.77,1.27,.25,paint.Accent)
  p("BombardierBannerPole",0,5.25,1.58,.18,3.65,.18,paint.Highlight)
 end
 return Vector3.new(0,3.44,-4.57)
end

local function toyCryoCannon(m,pos,paint,power)
 local p=towerParts(m,pos)
 local x,y=1.22,3.47
 local front=-3.48-power*.33
 local radius=.8+power*.13
 local length=-front-.50
 toyBarrel(m,pos,paint,"Frost",x,y,front,length,radius)
 tube(m,"FrostEmitter",pos+Vector3.new(x,y,front-.223),.044,radius*.36,paint.Accent)
 for _,sign in ipairs({-1,1}) do
  local fin=p("FrostIceFin",x+sign*(radius*.73),y+.72+power*.10,front+.99,.29,.96+power*.21,1.18,paint.Highlight)
  fin.CFrame*=CFrame.Angles(0,0,-sign*.33)
 end
 local canisterHeight=2.36+power*.34
 local canisterX,canisterY,canisterZ=-1.45,3.77,1.10
 local tank=p("FrostCanister",canisterX,canisterY,canisterZ,canisterHeight,1.14,1.14,paint.Trim,Enum.PartType.Cylinder)
 tank.CFrame*=CFrame.Angles(0,0,math.pi/2)
 for _,sign in ipairs({-1,1}) do
  disc(m,"FrostCanisterCap",pos+Vector3.new(canisterX,canisterY+sign*canisterHeight/2,canisterZ),.65,.30,paint.Ink)
 end
 p("FrostGauge",canisterX,canisterY,.503,.53,1.35,.09,paint.Highlight)
 p("FrostHose",-.48,3.27,1.30,1.91,.31,.32,paint.Ink)
 if power>=1 then
  p("FrostTopRail",x,y+radius+.12,front+1.53,1.19,.22,1.45,paint.Ink)
  for i=0,power+1 do
   p("FrostCoolingVent",x,y+radius+.26,front+.94+i*.29,1.13,.19,.13,paint.Accent)
  end
 end
 if power>=2 then
  tube(m,"FrostPressureBrace",pos+Vector3.new(x,y,front+.96),.27,radius*1.17,paint.Trim)
  for _,side in ipairs({-1,1}) do
   local blade=p("FrostGlacierBlade",x+side*(radius+.17),y+.88,front+1.10,.45,1.92,1.26,paint.Accent)
   blade.CFrame*=CFrame.Angles(0,0,-side*.31)
  end
 end
 if power==3 then
  p("FrostBackplate",0,4.6,1.34,2.41,2.33,.60,paint.Highlight)
  for _,side in ipairs({-1,1}) do
   local fin=p("FrostIceBlade",side*1.91,4.73,1.17,.61,2.05,.86,paint.Accent)
   fin.CFrame*=CFrame.Angles(0,0,-side*.31)
  end
 end
 return Vector3.new(x,y,front-.32)
end

towerKits.Chill=function(m,pos,paint)
 coverRecruitParts(m,{"Eye","EyeGlint"})
 local p=towerParts(m,pos)
 p("ParkaHood",0,5.92,.47,2.86,2.31,2.63,paint.Trim,Enum.PartType.Ball)
 p("ParkaCrown",0,6.63,.12,2.72,.66,2.35,paint.Highlight,Enum.PartType.Ball)
 for _,x in ipairs({-1.20,1.20}) do
  p("ParkaLining",x,5.84,-.54,.65,1.81,1.39,paint.Highlight,Enum.PartType.Ball)
 end
 p("ParkaCollar",0,4.63,-.21,2.74,.58,2.04,paint.Highlight,Enum.PartType.Ball)
 p("SnowGoggles",0,5.88,-1.11,2.21,.76,.37,paint.Ink,Enum.PartType.Ball)
 for _,x in ipairs({-.51,.51}) do
  p("GoggleLens",x,5.9,-1.30,.77,.43,.13,paint.Accent,Enum.PartType.Ball)
  p("GoggleGlint",x-.15,5.98,-1.38,.19,.075,.033,paint.Highlight)
 end
 return toyCryoCannon(m,pos,paint,0)
end

towerPower.Chill=function(m,folder,pos,paint,a)
 for _,part in ipairs(m:GetChildren()) do
  if part:IsA("BasePart") and part.Name:sub(1,5)=="Frost" then
   part.Transparency=a>0 and 1 or 0
   part.CanQuery=a==0
  end
 end
 if a==0 then return nil end
 return toyCryoCannon(folder,pos,paint,a)
end

-- Falcon's scout cap, optical sight and long rail give the rifle a clear profile.
towerKits.Sniper=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("ScoutHoodRim",0,6.36,.14,2.68,.60,2.30,paint.Ink)
 p("ScoutHood",0,6.61,.19,2.48,.66,2.16,paint.Body)
 p("ScoutBill",.03,6.26,-1.25,2.62,.20,.99,paint.Trim)
 p("BillInset",.03,6.24,-1.76,1.88,.11,.16,paint.Highlight)
 local crest=p("FalconFin",-.91,6.99,.39,.42,1.04,1.62,paint.Trim)
 crest.CFrame*=CFrame.Angles(-.38,0,-.34)
 p("SightHousing",.47,5.74,-1.15,1.08,.63,.26,paint.Ink)
 p("MonocularLens",.50,5.75,-1.31,.80,.40,.13,paint.Highlight)
 p("MonocularGlint",.34,5.83,-1.393,.25,.09,.035,cream)
 p("ScoutPack",0,3.72,1.31,2.05,1.61,.89,paint.Ink)
 p("ScoutPackShell",0,3.77,1.62,1.80,1.36,.46,paint.Body)
 p("RollCase",0,4.65,1.50,2.19,.49,.64,paint.Trim)
 p("RifleReceiver",.94,3.40,-1.70,1.08,.88,2.12,paint.Ink)
 p("RifleSideplate",.94,3.45,-2.11,1.14,.59,1.31,paint.Body)
 p("RifleGrip",.93,2.86,-1.32,.45,.54,.48,paint.Ink)
 p("PrecisionRail",.94,3.45,-3.52,.56,.55,3.32,paint.Highlight)
 p("RailRidge",.94,3.75,-3.53,.29,.13,2.94,paint.Trim)
 tube(model,"Suppressor",pos+Vector3.new(.94,3.45,-5.02),1.32,.42,paint.Ink)
 tube(model,"SuppressorCollar",pos+Vector3.new(.94,3.45,-5.61),.27,.46,paint.Trim)
 tube(model,"RifleBore",pos+Vector3.new(.94,3.45,-5.76),.08,.24,paint.Ink)
 p("ScopeStand",.94,4.02,-1.58,.43,.42,.78,paint.Ink)
 tube(model,"Scope",pos+Vector3.new(.94,4.31,-1.76),1.25,.31,paint.Ink)
 tube(model,"ScopeLens",pos+Vector3.new(.94,4.31,-2.42),.12,.25,paint.Trim)
 return Vector3.new(.94,3.45,-5.86)
end

towerPower.Sniper=function(_,folder,pos,paint,level)
 if level==0 then return nil end
 local p=towerParts(folder,pos)
 tube(folder,"LongRailExtension",pos+Vector3.new(.94,3.45,-5.80),1.43,.34,paint.Highlight)
 tube(folder,"LongRailCollar",pos+Vector3.new(.94,3.45,-6.46),.25,.47,paint.Trim)
 tube(folder,"LongRailBore",pos+Vector3.new(.94,3.45,-6.61),.09,.25,paint.Ink)
 p("RailBrace",.94,3.08,-4.62,.94,.34,2.47,paint.Body)
 if level>=2 then
  p("LaserMount",1.48,3.94,-3.46,.48,.47,1.78,paint.Ink)
  p("LaserSight",1.49,4.02,-3.57,.36,.33,1.55,paint.Trim)
  p("SightLens",1.49,4.02,-4.38,.22,.22,.13,paint.Highlight,Enum.PartType.Ball).Material=Enum.Material.Neon
  p("ScoutShoulderPlate",1.82,3.99,-.14,.57,.91,1.12,paint.Highlight)
 end
 if level>=3 then
  for _,x in ipairs({.40,1.48}) do
   p("RailCannonRunner",x,3.49,-4.57,.35,.66,4.14,paint.Ink)
   p("RailCannonStrip",x,3.84,-4.59,.31,.16,3.65,paint.Trim).Material=Enum.Material.Neon
  end
  tube(folder,"RailCannonCollar",pos+Vector3.new(.94,3.45,-6.78),.50,.68,paint.Trim)
  tube(folder,"RailCannonBore",pos+Vector3.new(.94,3.45,-7.06),.12,.39,paint.Ink)
  return Vector3.new(.94,3.45,-7.15)
 end
 return Vector3.new(.94,3.45,-6.69)
end

-- A stacked, translucent-looking coil reads above the electrician's padded hood.
towerKits.Tesla=function(model,pos,paint)
 local p=towerParts(model,pos)
 local gold=Color3.fromRGB(255,209,89)
 p("InsulatedHood",0,6.42,.19,2.50,.84,2.21,paint.Ink)
 p("HoodCrown",0,6.66,.16,2.28,.68,2.16,paint.Trim)
 p("HoodStripe",0,6.77,-.03,.52,.43,2.06,paint.Highlight)
 p("ShockBrow",0,6.11,-1.15,2.34,.32,.38,paint.Highlight)
 for _,side in ipairs({-1,1}) do
  p("InsulatorEar",side*1.18,5.62,.14,.48,1.05,1.02,paint.Ink)
  p("InsulatorPad",side*1.43,5.64,.14,.26,.80,.78,paint.Trim)
 end
 p("PowerPack",0,3.98,1.21,2.11,2.15,1.13,paint.Ink)
 p("PowerPackShell",0,4.10,1.67,1.84,1.83,.50,paint.Body)
 p("CoilMast",0,6.03,1.29,.61,2.88,.61,paint.Highlight)
 for _,y in ipairs({6.26,6.66,7.06}) do
  disc(model,"CoilInsulator",pos+Vector3.new(0,y,1.29),.75,.26,paint.Ink)
  disc(model,"CoilRim",pos+Vector3.new(0,y+.12,1.29),.79,.14,paint.Trim)
 end
 p("PlasmaOrb",0,7.70,1.29,1.23,1.23,1.23,paint.Trim,Enum.PartType.Ball).Material=Enum.Material.Neon
 p("OrbGlint",-.24,7.91,.76,.36,.36,.19,paint.Highlight,Enum.PartType.Ball)
 p("ChargeMeter",0,3.58,-1.03,1.24,.65,.25,paint.Ink)
 for index=1,3 do p("MeterBar",(index-2)*.30,3.58,-1.19,.16,.33,.11,gold) end
 return Vector3.new(0,7.70,.63)
end

towerPower.Tesla=function(_,folder,pos,paint,level)
 if level==0 then return nil end
 local p=towerParts(folder,pos)
 disc(folder,"WideCoil",pos+Vector3.new(0,7.27,1.29),1.15,.26,paint.Ink)
 disc(folder,"WideCoilRim",pos+Vector3.new(0,7.43,1.29),1.20,.15,paint.Trim)
 for _,x in ipairs({-.95,.95}) do p("CoilTerminal",x,7.48,1.28,.25,.29,.28,paint.Highlight) end
 if level>=2 then
  for _,side in ipairs({-1,1}) do
   local x=side*1.77
   p("ArcForkBase",x,4.65,.65,.84,.65,.82,paint.Ink)
   local fork=p("ArcFork",x,6.05,.77,.39,2.72,.47,paint.Highlight)
   fork.CFrame*=CFrame.Angles(0,0,-side*.16)
   local tip=side*1.99
   disc(folder,"ArcSocket",pos+Vector3.new(tip,7.35,.77),.43,.28,paint.Ink)
   p("ArcOrb",tip,7.75,.77,.74,.84,.74,paint.Trim,Enum.PartType.Ball).Material=Enum.Material.Neon
  end
 end
 if level>=3 then
  disc(folder,"StormCoreStand",pos+Vector3.new(0,8.12,1.29),.58,.31,paint.Highlight)
  p("StormCore",0,8.85,1.29,1.93,1.82,1.93,paint.Trim,Enum.PartType.Ball).Material=Enum.Material.Neon
  local halo=disc(folder,"StormHalo",pos+Vector3.new(0,8.78,1.29),1.10,.17,paint.Highlight)
  halo.CFrame*=CFrame.Angles(.15,-.23,0)
  p("StormGlint",-.35,9.15,.49,.49,.40,.23,cream,Enum.PartType.Ball)
  return Vector3.new(0,8.87,.29)
 end
 return nil
end

local function toxinVial(model,pos,paint,x,y,z,radius,height)
 local p=towerParts(model,pos)
 disc(model,"VialBottom",pos+Vector3.new(x,y-height*.5,z),radius*1.08,.26,paint.Ink)
 p("VialCore",x,y,z,radius*2,height,radius*2,paint.Trim,Enum.PartType.Ball)
 disc(model,"VialLid",pos+Vector3.new(x,y+height*.5,z),radius*1.12,.31,paint.Ink)
 disc(model,"VialCap",pos+Vector3.new(x,y+height*.5+.18,z),radius*.82,.15,paint.Highlight)
 p("VialShine",x-radius*.27,y+.15,z-radius*.91,radius*.34,height*.52,.13,paint.Highlight,Enum.PartType.Ball)
 p("VialBubble",x+radius*.31,y-.22,z-radius*.91,.17,.17,.10,cream,Enum.PartType.Ball)
end

-- Venom is a candy-colored lab tech with giant capped vials and a compact sprayer.
towerKits.Venom=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("LabHood",0,6.43,.14,2.54,.73,2.27,paint.Ink)
 p("LabHelmet",0,6.62,.20,2.39,.75,2.24,paint.Highlight)
 p("HelmetStripe",0,6.89,.11,.66,.28,1.75,paint.Trim)
 p("GoggleBridge",0,5.74,-1.16,2.42,.57,.23,paint.Ink)
 for _,x in ipairs({-.52,.52}) do
  p("LabGoggle",x,5.73,-1.31,.91,.56,.18,paint.Ink)
  p("GoggleLens",x,5.75,-1.42,.65,.36,.11,paint.Trim)
  p("GoggleShine",x-.13,5.83,-1.486,.25,.08,.04,cream)
 end
 p("Respirator",0,5.02,-1.10,1.33,.63,.41,paint.Highlight)
 tube(model,"Filter",pos+Vector3.new(0,5.04,-1.39),.26,.22,paint.Ink)
 p("TankHarness",0,3.62,1.23,2.35,2.09,1.02,paint.Ink)
 for _,x in ipairs({-1.45,1.45}) do toxinVial(model,pos,paint,x,4.1,1.23,.59,2.40) end
 p("SprayerPump",.68,3.42,-1.62,1.34,1.09,1.65,paint.Ink)
 p("PumpShell",.68,3.57,-1.62,1.24,.87,1.48,paint.Body)
 tube(model,"Sprayer",pos+Vector3.new(.68,3.45,-2.44),1.34,.42,paint.Highlight)
 tube(model,"SprayNozzle",pos+Vector3.new(.68,3.45,-3.07),.34,.57,paint.Trim)
 tube(model,"SprayBore",pos+Vector3.new(.68,3.45,-3.26),.10,.31,paint.Ink)
 return Vector3.new(.68,3.45,-3.37)
end

towerPower.Venom=function(_,folder,pos,paint,level)
 if level==0 then return nil end
 local p=towerParts(folder,pos)
 for _,x in ipairs({-2.14,2.14}) do toxinVial(folder,pos,paint,x,3.44,.61,.43,1.57) end
 if level>=2 then
  p("TwinPumpShell",0,3.40,-1.92,2.73,.86,.95,paint.Body)
  for _,x in ipairs({-.82,.82}) do
   tube(folder,"TwinSprayer",pos+Vector3.new(x,3.43,-2.84),1.81,.35,paint.Highlight)
   tube(folder,"TwinNozzle",pos+Vector3.new(x,3.43,-3.77),.35,.49,paint.Trim)
   tube(folder,"TwinBore",pos+Vector3.new(x,3.43,-3.99),.10,.26,paint.Ink)
  end
 end
 if level>=3 then
  p("ReactorFrame",0,6.33,1.70,1.91,2.39,1.79,paint.Ink)
  p("BioReactor",0,6.69,1.73,1.68,2.14,1.57,paint.Trim,Enum.PartType.Ball).Material=Enum.Material.Neon
  disc(folder,"ReactorCage",pos+Vector3.new(0,6.61,1.72),.90,.23,paint.Highlight)
  disc(folder,"ReactorCap",pos+Vector3.new(0,7.72,1.71),.68,.36,paint.Ink)
  disc(folder,"ReactorLight",pos+Vector3.new(0,7.97,1.71),.44,.19,paint.Highlight)
 end
 return level>=2 and Vector3.new(.82,3.43,-4.10) or nil
end

local function pulseSpeaker(model,pos,paint,x,y,z,radius)
 tube(model,"SpeakerCabinet",pos+Vector3.new(x,y,z),.83,radius,paint.Ink)
 tube(model,"SpeakerRim",pos+Vector3.new(x,y,z-.42),.25,radius*.91,paint.Trim)
 tube(model,"SpeakerCone",pos+Vector3.new(x,y,z-.57),.13,radius*.68,paint.Ink)
 tube(model,"SpeakerCap",pos+Vector3.new(x,y,z-.65),.10,radius*.32,paint.Highlight)
end

-- Pulse wears big studio headphones and carries a candy-pink speaker console.
towerKits.Blaster=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("HeadphoneBand",0,6.73,.08,2.49,.35,1.43,paint.Ink)
 p("BandCushion",0,6.92,.08,1.99,.22,1.34,paint.Trim)
 for _,side in ipairs({-1,1}) do
  p("HeadphoneHinge",side*1.17,6.21,.06,.28,1.05,.79,paint.Ink)
  p("HeadphonePad",side*1.28,5.67,.07,.48,1.19,1.18,paint.Ink,Enum.PartType.Ball)
  p("HeadphoneShell",side*1.56,5.69,.07,.42,1.04,1.02,paint.Trim,Enum.PartType.Ball)
  p("HeadphoneShine",side*1.62,5.91,-.28,.25,.25,.15,paint.Highlight,Enum.PartType.Ball)
 end
 p("MixerPack",0,3.55,1.16,2.25,1.65,.88,paint.Ink)
 p("MixerCabinet",0,3.45,-1.45,3.75,1.89,1.32,paint.Ink)
 p("MixerShell",0,3.55,-1.84,3.57,1.73,.65,paint.Body)
 for _,x in ipairs({-1.08,1.08}) do pulseSpeaker(model,pos,paint,x,3.51,-2.10,.80) end
 p("PulseMeter",0,3.58,-2.27,.44,1.24,.24,paint.Ink)
 for index=1,4 do p("PulseLevel",0,3.09+index*.20,-2.42,.23,.12,.09,paint.Highlight) end
 return Vector3.new(0,3.55,-2.84)
end

towerPower.Blaster=function(_,folder,pos,paint,level)
 if level==0 then return nil end
 local p=towerParts(folder,pos)
 disc(folder,"PulseRingRim",pos+Vector3.new(0,1.02,0),2.84,.24,paint.Ink)
 disc(folder,"PulseRing",pos+Vector3.new(0,1.17,0),2.75,.15,paint.Trim)
 for _,x in ipairs({-1.87,1.87}) do
  p("RingEmitter",x,1.33,-1.64,.72,.27,.55,paint.Highlight)
 end
 if level>=2 then
  for _,x in ipairs({-2.42,2.42}) do
   p("WavePodMount",x,4.08,.01,.53,1.17,.91,paint.Ink)
   pulseSpeaker(folder,pos,paint,x,4.49,-.43,.71)
  end
 end
 if level>=3 then
  p("NovaMount",0,3.51,-2.57,1.36,1.34,.88,paint.Ink)
  tube(folder,"NovaHalo",pos+Vector3.new(0,3.53,-2.99),.29,1.04,paint.Highlight)
  tube(folder,"NovaCore",pos+Vector3.new(0,3.53,-3.18),.27,.84,paint.Trim).Material=Enum.Material.Neon
  p("NovaGlint",-.22,3.77,-3.35,.52,.26,.13,cream,Enum.PartType.Ball)
  return Vector3.new(0,3.53,-3.46)
 end
 return nil
end

-- Farm, Idol, and Tide are distinguished by their props and platforms.
local harvestGold=Color3.fromRGB(255,202,61)
local straw=Color3.fromRGB(255,225,148)
local leafGreen=Color3.fromRGB(100,185,100)
local terraCotta=Color3.fromRGB(211,119,75)
local soil=Color3.fromRGB(120,73,54)
local petalDark=Color3.fromRGB(200,131,39)
local sunHoney=Color3.fromRGB(248,156,52)
local sunCream=Color3.fromRGB(255,241,177)
local seaBlue=Color3.fromRGB(76,155,211)
local seaFoam=Color3.fromRGB(160,237,218)
local harborGold=Color3.fromRGB(254,211,102)

local function sunflower(model,pos,x,y,z,size,petalColor)
 local p=towerParts(model,pos)
 p("FlowerStem",x,y-size*.75,z,size*.14,size*1.47,size*.15,leafGreen)
 for _,side in ipairs({-1,1}) do
  local leaf=p("FlowerLeaf",x+side*size*.24,y-size*.65,z,size*.58,size*.25,size*.22,leafGreen,Enum.PartType.Ball)
  leaf.CFrame*=CFrame.Angles(0,0,side*.40)
 end
 for i=1,8 do
  local angle=i*math.pi/4
  local petal=p("Petal",x+math.sin(angle)*size*.43,y+math.cos(angle)*size*.43,z,size*.31,size*.49,size*.20,petalColor,Enum.PartType.Ball)
  petal.CFrame*=CFrame.Angles(0,0,-angle)
 end
 tube(model,"FlowerRim",pos+Vector3.new(x,y,z-.08),.19,size*.35,petalDark)
 tube(model,"FlowerHeart",pos+Vector3.new(x,y,z-.19),.18,size*.26,soil)
 for _,dx in ipairs({-.1,.1}) do
  p("FlowerSeed",x+dx*size,y+size*.08,z-.29,size*.065,size*.07,.025,straw)
 end
 p("FlowerSeed",x,y-size*.09,z-.29,size*.07,size*.065,.025,straw)
end

local function planter(model,pos,name,x,z,width,depth)
 local p=towerParts(model,pos)
 p(name,x,1.16,z,width,.60,depth,terraCotta)
 p("PlanterLip",x,1.49,z,width+.12,.18,depth+.12,straw)
 p("PlanterSoil",x,1.60,z,width-.13,.09,depth-.10,soil)
end

towerKits.Farm=function(m,pos,paint)
 local p=towerParts(m,pos)
 disc(m,"HatBrimShadow",pos+Vector3.new(0,6.52,0),1.53,.18,navy)
 disc(m,"StrawBrim",pos+Vector3.new(0,6.65,0),1.67,.21,straw)
 disc(m,"StrawHatBand",pos+Vector3.new(0,6.82,.06),1.16,.25,paint.Trim)
 disc(m,"StrawHatCrown",pos+Vector3.new(0,7.02,.06),1.08,.37,straw)
 disc(m,"HatTop",pos+Vector3.new(0,7.22,.06),.91,.08,paint.Highlight)
 p("SeedApron",0,3.33,-1.04,1.64,1.67,.20,straw)
 for _,x in ipairs({-.52,.52}) do
  p("ApronStrap",x,4.17,-1.02,.20,.53,.20,straw)
  p("ApronButton",x,3.91,-1.17,.21,.21,.13,paint.Ink,Enum.PartType.Ball)
 end
 p("ApronPocket",0,3.06,-1.17,1.13,.49,.12,terraCotta)
 planter(m,pos,"SunflowerPot",2.07,-.29,.91,.99)
 sunflower(m,pos,2.07,4.34,-.34,1.65,harvestGold)
 p("ProduceCrate",-1.24,1.37,-1.67,1.58,.87,1.03,soil)
 p("CrateSlat",-1.24,1.27,-2.23,1.58,.22,.15,straw)
 p("CrateSlat",-1.24,1.66,-2.23,1.58,.22,.15,straw)
 for _,x in ipairs({-1.68,-.85}) do
  disc(m,"HarvestCoin",pos+Vector3.new(x,1.90,-1.71),.32,.16,harvestGold)
  disc(m,"CoinStamp",pos+Vector3.new(x,1.99,-1.71),.17,.055,sunCream)
 end
end

towerPower.Farm=function(_,folder,pos,paint,a)
 if a>=1 then
  planter(folder,pos,"CropBed",-1.49,1.54,1.27,.99)
  sunflower(folder,pos,-1.49,3.16,1.47,1.03,harvestGold)
 end
 if a>=2 then
  planter(folder,pos,"CropBed",1.19,1.73,1.34,1.05)
  sunflower(folder,pos,1.19,3.70,1.64,1.10,paint.Highlight)
  sunflower(folder,pos,-.61,3.17,1.87,.78,paint.Trim)
 end
 if a>=3 then
  local p=towerParts(folder,pos)
  sunflower(folder,pos,-2.10,5.23,.82,1.63,sunCream)
  tube(folder,"GoldenBloomSeal",pos+Vector3.new(-2.1,5.23,.52),.12,.20,harvestGold).Material=Enum.Material.Neon
  p("HarvestTrellis",-1.73,3.44,1.48,.21,3.74,.20,straw)
  p("TrellisCrossbar",-1.43,4.19,1.48,1.00,.22,.22,straw)
 end
end

local function sunDisc(model,pos,height,radius,depth,stage,paint)
 local p=towerParts(model,pos)
 local center=pos+Vector3.new(0,height,depth)
 tube(model,stage>=1 and "AscendantHalo" or "SunMedallion",center,.41,radius,paint.Ink)
 tube(model,"HaloRim",center+Vector3.new(0,0,-.18),.21,radius*.96,sunHoney)
 tube(model,"HaloBand",center+Vector3.new(0,0,-.30),.10,radius*.82,sunCream)
 tube(model,"HaloFace",center+Vector3.new(0,0,-.37),.10,radius*.73,paint.Trim)
 local rayCount=stage==3 and 12 or 8
 for i=1,rayCount do
  local angle=(i-1)*math.pi*2/rayCount
  local rayLength=.62+stage*.17
  local offset=radius+rayLength*.34
  local x=math.sin(angle)*offset
  local y=height+math.cos(angle)*offset
  local ray=p("SunRay",x,y,depth,stage==3 and .46 or .37,rayLength,.37,sunHoney)
  ray.CFrame*=CFrame.Angles(0,0,-angle)
  local inlay=p("RayInlay",x,y,depth-.205,.20,rayLength*.72,.10,sunCream)
  inlay.CFrame*=CFrame.Angles(0,0,-angle)
  if stage==3 then inlay.Material=Enum.Material.Neon end
 end
end

towerKits.Idol=function(m,pos,paint,stage)
 local p=towerParts(m,pos)
 disc(m,"Sanctum",pos+Vector3.new(0,.83,0),2.52,.24,sunCream)
 disc(m,"SanctumInlay",pos+Vector3.new(0,.97,0),1.96,.11,sunHoney)
 for _,x in ipairs({-1.52,1.52}) do
  p("AltarColumn",x,1.20,1.47,.51,.73,.56,paint.Highlight)
  p("AltarCap",x,1.61,1.47,.73,.17,.71,sunHoney)
 end
 local haloHeight=6.14+stage*.28
 sunDisc(m,pos,haloHeight,2.08+stage*.35,1.82+stage*.07,stage,paint)
 p("CrownBand",0,6.60,-.12,2.49,.31,2.16,sunHoney)
 p("CrownEdge",0,6.71,-1.25,2.39,.15,.13,sunCream)
 for _,x in ipairs({-.70,0,.70}) do
  local crown=p("CrownPoint",x,6.94+(x==0 and .18 or 0),-1.18,.41,.55,.37,paint.Trim)
  crown.CFrame*=CFrame.Angles(0,0,x*.28)
 end
 p("SunMantle",0,4.13,-.30,2.79,.53,2.08,sunCream)
 tube(m,"Altar",pos+Vector3.new(0,3.43,-1.17),.36,.80,paint.Ink)
 tube(m,"SolarBezel",pos+Vector3.new(0,3.43,-1.38),.18,.70,sunHoney)
 local coreSize=stage>=2 and .96 or .77
 local heart=p("SolarHeart",0,3.43,-1.57,coreSize,coreSize,.41,sunCream,Enum.PartType.Ball)
 heart.Material=Enum.Material.Neon
 if stage>=1 then
  for _,side in ipairs({-1,1}) do
   p("SolarGauntlet",side*1.72,2.63,-.06,1.26,1.01,1.29,sunHoney)
   p("GauntletCuff",side*1.72,3.15,-.05,1.39,.19,1.37,sunCream)
   local mantle=p("SolarWing",side*2.66,4.33,1.10,1.15,2.74,.50,paint.Trim)
   mantle.CFrame*=CFrame.Angles(0,0,-side*.55)
  end
 end
 if stage>=2 then
  coverRecruitParts(m,{"TorsoSeam","Torso","Collar","Harness","Buckle",
   "Right Arm","Left Arm","Shoulder","Cuff","Hand","Eye","EyeGlint","SleeveStripe","JacketYoke","JacketZip"})
  p("AvatarTorso",0,3.35,.03,3.17,2.04,2.06,sunHoney)
  for _,side in ipairs({-1,1}) do
   p("AvatarArm",side*1.82,3.39,.22,1.35,1.45,1.48,sunCream)
   local feather=p("WingPanel",side*3.36,5.53,1.16,.89,3.15,.50,sunCream)
   feather.CFrame*=CFrame.Angles(0,0,-side*.61)
   local seam=p("WingEdge",side*3.36,5.53,.84,.27,2.75,.18,sunHoney)
   seam.CFrame*=CFrame.Angles(0,0,-side*.61)
  end
  p("SunVisor",0,5.77,-1.16,2.30,.57,.22,paint.Ink)
  p("VisorLight",0,5.80,-1.32,1.81,.14,.08,sunCream).Material=Enum.Material.Neon
 end
 if stage>=3 then
  tube(m,"SovereignHalo",pos+Vector3.new(0,7.04,2.50),.19,3.18,sunCream)
  for _,side in ipairs({-1,1}) do
   local wing=p("RadiantWing",side*4.01,6.76,1.41,1.12,3.70,.56,sunHoney)
   wing.CFrame*=CFrame.Angles(0,0,-side*.51)
   local wingFace=p("RadiantWingFace",side*4.01,6.76,1.04,.68,3.35,.24,sunCream)
   wingFace.CFrame*=CFrame.Angles(0,0,-side*.51)
   wingFace.Material=Enum.Material.Neon
   p("SunShoulder",side*2.04,4.32,-.13,1.42,.66,1.47,paint.Trim)
  end
 end
 return Vector3.new(0,3.43,-1.84)
end

towerPower.Idol=function(_,folder,pos,paint,a)
 local p=towerParts(folder,pos)
 if a>=1 then
  for _,side in ipairs({-1,1}) do
   local blade=p("SunBlade",side*2.29,3.45,-.67,.59,2.01,.33,sunHoney)
   blade.CFrame*=CFrame.Angles(0,0,-side*.35)
   local edge=p("SunBladeEdge",side*2.29,3.52,-.87,.29,1.68,.12,sunCream)
   edge.CFrame*=CFrame.Angles(0,0,-side*.35)
  end
 end
 if a>=2 then
  V.ring(folder,"SolarPowerHalo",pos+Vector3.new(0,1.18,0),2.49,sunCream)
  for _,side in ipairs({-1,1}) do
   p("HaloAnchor",side*2.25,1.58,.21,.64,.62,.64,paint.Trim,Enum.PartType.Ball)
  end
 end
 if a>=3 then
  local jewel=p("RadiantCrown",0,7.40,-.86,.88,.88,.39,paint.Trim)
  jewel.CFrame*=CFrame.Angles(0,0,math.pi/4)
  local gleam=p("CrownFlare",0,7.40,-1.10,.51,.51,.11,sunCream)
  gleam.CFrame*=CFrame.Angles(0,0,math.pi/4)
  gleam.Material=Enum.Material.Neon
 end
end

local function deckGun(model,pos,name,x,y,z,length,radius,paint)
 local at=pos+Vector3.new(x,y,z)
 local front=z-length*.50
 tube(model,name,at,length,radius,paint.Ink)
 tube(model,name.."Housing",at+Vector3.new(0,0,.38),length*.63,radius*1.12,paint.Trim)
 tube(model,name.."Rim",pos+Vector3.new(x,y,front+.08),.40,radius*1.16,iceWhite)
 tube(model,name.."Bore",pos+Vector3.new(x,y,front-.146),.075,radius*.72,paint.Ink)
 return Vector3.new(x,y,front-.24)
end

towerKits.Tide=function(m,pos,paint)
 local p=towerParts(m,pos)
 for _,name in ipairs({"Footing","Trim","Deck"}) do
  local part=m:FindFirstChild(name)
  if part then
   part.Transparency=1
   part.CanQuery=false
  end
 end
 p("Hull",0,.39,.30,4.87,.76,5.05,navy)
 p("HullStripe",0,.65,.22,4.99,.24,5.31,paint.Trim)
 p("TrawlerDeck",0,.86,.20,4.52,.23,4.93,straw)
 p("Bow",0,.49,-2.39,2.07,.57,1.72,navy)
 p("BowDeck",0,.77,-2.39,2.04,.18,1.56,straw)
 p("SternRail",0,1.13,2.73,4.80,.33,.24,seaBlue)
 for _,side in ipairs({-1,1}) do
  local bow=p("BowRail",side*1.65,.79,-2.47,.31,.30,2.07,paint.Trim)
  bow.CFrame*=CFrame.Angles(0,side*.66,0)
  p("Gunwale",side*2.41,.90,.30,.32,.31,4.78,iceWhite)
  for _,z in ipairs({-.93,1.20}) do
   p("HullPorthole",side*2.48,.46,z,.10,.59,.59,iceWhite,Enum.PartType.Cylinder)
   p("PortholeGlass",side*2.544,.46,z,.045,.37,.37,seaFoam,Enum.PartType.Cylinder)
  end
 end
 disc(m,"Tricorn",pos+Vector3.new(0,6.67,0),1.60,.31,navy)
 p("TricornCrown",0,6.91,.02,2.24,.58,1.83,paint.Body)
 for _,side in ipairs({-1,1}) do
  local brim=p("TricornFlap",side*1.13,6.79,-.40,.51,.66,1.62,navy)
  brim.CFrame*=CFrame.Angles(0,side*.23,side*.39)
 end
 p("HatBand",0,6.79,-1.27,1.94,.21,.18,harborGold)
 p("HatCrest",0,6.99,-1.19,.39,.39,.22,iceWhite,Enum.PartType.Ball)
 for _,side in ipairs({-1,1}) do
  local collar=p("SailorLapel",side*.50,4.05,-1.02,.39,.93,.21,iceWhite)
  collar.CFrame*=CFrame.Angles(0,0,-side*.24)
 end
 p("Scarf",0,4.17,-1.14,.41,.42,.27,harborGold)
 p("DeckGunMount",.93,2.51,-1.80,1.09,.77,1.23,seaBlue)
 tube(m,"HelmWheel",pos+Vector3.new(-1.32,3.27,-1.49),.26,.64,navy)
 tube(m,"HelmRim",pos+Vector3.new(-1.32,3.27,-1.64),.12,.55,harborGold)
 tube(m,"HelmInset",pos+Vector3.new(-1.32,3.27,-1.72),.10,.43,navy)
 for i=0,3 do
  local spoke=p("HelmSpoke",-1.32,3.27,-1.79,.13,.95,.09,straw)
  spoke.CFrame*=CFrame.Angles(0,0,i*math.pi/4)
 end
 return deckGun(m,pos,"DeckGun",.93,3.31,-2.35,3.10,.55,paint)
end

towerPower.Tide=function(_,folder,pos,paint,a)
 local p=towerParts(folder,pos)
 if a>=1 then
  for _,side in ipairs({-1,1}) do
   p("DeckCannonMount",side*1.96,1.77,-1.65,.90,1.23,1.44,seaBlue)
   deckGun(folder,pos,"DeckCannon",side*1.96,2.65,-2.13,2.88,.42,paint)
  end
 end
 if a>=2 then
  p("HarpoonCarriage",0,3.62,-2.02,1.39,.46,2.46,paint.Ink)
  p("Harpoon",0,3.93,-2.73,.44,.48,4.20,iceWhite)
  for _,side in ipairs({-1,1}) do
   local barb=p("HarpoonBarb",side*.28,3.93,-4.62,.19,.28,.75,harborGold)
   barb.CFrame*=CFrame.Angles(0,-side*.67,0)
  end
 end
 if a>=3 then
  p("DreadnoughtMast",.74,5.13,1.95,.28,6.43,.32,navy)
  p("MastCrossbeam",1.26,7.68,1.95,2.63,.20,.26,harborGold)
  p("BattleSail",1.39,6.83,1.98,2.33,1.75,.19,paint.Trim)
  p("SailEdge",1.39,6.05,1.87,2.22,.23,.13,iceWhite)
  p("SailStripe",1.39,7.19,1.86,2.22,.23,.13,iceWhite)
  local crest=p("SailCrest",1.39,6.70,1.85,.52,.52,.12,harborGold)
  crest.CFrame*=CFrame.Angles(0,0,math.pi/4)
  for _,side in ipairs({-1,1}) do
   p("HullArmor",side*2.52,.70,-.20,.24,.36,3.90,seaBlue)
  end
 end
 if a>=2 then return Vector3.new(0,3.93,-5.02) end
end

-- Alternate silhouettes use sockets on each role's own equipment. Attach these
-- to the moving Aircraft for Skywing and to the anchored body on every other role.
local function dressKit(m,pos,kind,paint)
 local theme=paint.Theme
 if not theme then return end
 local skin=paint.Skin
 local folder=Instance.new("Folder")
 folder.Name="Outfit_"..skin; folder.Parent=m
 local p=towerParts(folder,pos)
 local glow=paint.Trim
 local accent=paint.Accent
 local white=paint.Highlight
 local ink=paint.Ink
 local function blade(name,x,y,z,w,h,d,angle,color,lit)
  local part=p(name,x,y,z,w,h,d,color)
  part.CFrame*=CFrame.Angles(0,0,angle)
  part.Material=lit and Enum.Material.Neon or Enum.Material.SmoothPlastic
  return part
 end
 local function insignia(x,y,z,side,s)
  if skin=="Surge" then
   for i=-1,1,2 do
    blade("LiveWire",x-side*i*.115*s,y+i*.26*s,z,.23*s,.7*s,.19*s,-side*.51,glow,true)
   end
   blade("LiveLink",x,y,z-.028*s,.58*s,.19*s,.18*s,0,glow,true)
  elseif skin=="Eclipse" then
   local ring=pos+Vector3.new(x,y,z)
   tube(folder,"Penumbra",ring,.22*s,.59*s,glow).Material=Enum.Material.Neon
   tube(folder,"Umbra",ring+Vector3.new(-side*.095*s,.093*s,-.103*s),.17*s,.51*s,ink)
   blade("NightStar",x+side*.26*s,y+.40*s,z-.23*s,.18*s,.18*s,.11*s,.785,white,true)
  elseif skin=="Arctic" then
   for i=0,2 do
    blade("SnowCrystal",x,y,z,.148*s,1.13*s,.20*s,i*math.pi/3,white,false)
   end
   blade("CrystalNucleus",x,y,z-.10*s,.35*s,.35*s,.19*s,.785,accent,true)
  else
   blade("PrismEdge",x,y,z,.81*s,.81*s,.21*s,.785,accent,false)
   blade("PrismFacet",x,y,z-.125*s,.59*s,.59*s,.18*s,.785,glow,true)
   blade("GemSpark",x-.15*s,y+.15*s,z-.23*s,.17*s,.17*s,.11*s,.785,white,true)
  end
 end
 local function wing(x,y,z,side,s)
  if skin=="Surge" then
   blade("OverdriveFin",x,y,z,.53*s,1.59*s,.5*s,-side*.54,ink,false)
   blade("PowerRail",x,y,z-.27*s,.29*s,1.40*s,.12*s,-side*.54,glow,true)
   blade("TrailingFin",x+side*.37*s,y-.27*s,z+.12*s,.27*s,1.13*s,.31*s,-side*.73,accent,false)
  elseif skin=="Eclipse" then
   blade("NightHorn",x,y,z,.59*s,1.46*s,.64*s,-side*.43,ink,false)
   blade("HornTip",x+.21*s*side,y+.82*s,z,.33*s,.71*s,.37*s,side*.30,glow,false)
   blade("LunarBand",x+.17*s*side,y+.37*s,z,.63*s,.19*s,.71*s,-side*.43,accent,true)
  elseif skin=="Arctic" then
   for i=0,1 do
    local col=i==0 and accent or glow
    local fin=blade("IceShard",x+i*side*.38*s,y-i*.24*s,z-i*.19*s,.43*s,(1.8-.46*i)*s,.42*s,-side*(.27+i*.42),col,false)
    fin.CFrame*=CFrame.Angles(0,.71,0)
   end
   blade("SnowCap",x-side*.14*s,y-.42*s,z,.86*s,.39*s,.77*s,-side*.27,white,false)
  else
   for i=-1,1 do
    local col=i<0 and white or (i==0 and glow or accent)
    blade("Spectrum",x+side*.33*i*s,y-math.abs(i)*.18*s,z+i*.09*s,.29*s,(1.62-.3*math.abs(i))*s,.41*s,-side*(.47+.27*i),col,i==0)
   end
  end
 end
 for _,side in ipairs({-1,1}) do
  if kind=="Bolt" then
   wing(side*2.13,4.83,.31,side,1.13)
   insignia(side*1.69,3.52,-.88,side,.65)
  elseif kind=="Boom" then
   wing(side*1.85,4.41,1.20,side,1.57)
   tube(folder,"EnginePort",pos+Vector3.new(side*1.64,3.28,-1.53),.39,.61,ink)
   insignia(side*1.64,3.28,-1.79,side,.91)
  elseif kind=="Chill" then
   wing(side*2.28,4.47,.63,side,1.10)
   if side<0 then
    p("CryoBuckler",-1.72,3.32,-.92,1.46,1.52,.41,ink)
    insignia(-1.72,3.32,-1.22,side,1.02)
   end
  elseif kind=="Sniper" then
   wing(side*1.98,4.38,.90,side,1.14)
   if side<0 then
    blade("ScoutScarf",-1.56,3.12,-.88,1.12,2.3,.13,-.15,ink,false)
    insignia(-1.56,3.22,-1,side,.82)
   end
  elseif kind=="Tesla" then
   wing(side*2.17,5.29,.22,side,1.38)
   insignia(side*1.72,3.55,-.86,side,.83)
  elseif kind=="Venom" then
   wing(side*1.77,5.62,1.25,side,1.04)
   if side<0 then
    disc(folder,"ElixirFlask",pos+Vector3.new(-1.63,3.36,-1.16),.53,1.28,ink)
    disc(folder,"ElixirSeal",pos+Vector3.new(-1.63,4.03,-1.16),.43,.22,accent)
    insignia(-1.63,3.34,-1.7,side,.75)
   end
  elseif kind=="Blaster" then
   wing(side*2.11,4.90,1.04,side,1.45)
   insignia(side*1.08,3.51,-2.84,side,.85)
  elseif kind=="Farm" then
   if side<0 then
    wing(-2.04,4.36,.22,side,1.31)
    insignia(-1.29,1.47,-2.36,side,.81)
   else
    insignia(2.07,4.34,-.72,side,.96)
   end
  elseif kind=="Idol" then
   wing(side*2.24,4.53,-.18,side,1.59)
   if side<0 then insignia(0,3.43,-1.88,side,1.14) end
  elseif kind=="Tide" then
   wing(side*2.03,1.64,2.31,side,1.66)
   insignia(side*.49,.65,-3.31,side,.64)
  elseif kind=="Skywing" then
   wing(side*1.14,.66,3.28,side,.82)
   insignia(side*2.17,.18,-.53,side,.77)
   blade("Winglet",side*1.12,.10,-.11,.27,.17,2.5,0,glow,true)
  end
 end
 -- Trim key secondary props so the same collection reads across the roster.
 local tint={Petal=glow,FlowerRim=accent,SeedApron=ink,ProduceCrate=paint.Body,SunMantle=white,
   HaloBand=accent,SunRay=glow,HaloRim=ink,Hull=ink,Bow=ink,TrawlerDeck=paint.Body,
   SailorLapel=white,Scarf=accent,Canopy=accent,CoilMast=white}
 for _,piece in ipairs(m:GetChildren()) do
  if tint[piece.Name] and piece:IsA("BasePart") then piece.Color=tint[piece.Name] end
 end
end

local function buildSkywing(model,pos,paint,power,speed)
 local old=model:FindFirstChild("Aircraft")
 if old then old:Destroy() end
 local aircraft=Instance.new("Model")
 aircraft.Name="Aircraft"
 local center=pos+Vector3.new(0,6.1,0)
 local p=towerParts(aircraft,center)
 local root=p("FlightRoot",0,0,0,.2,.2,.2,paint.Ink)
 root.Transparency=1
 aircraft.PrimaryPart=root
 p("Fuselage",0,0,.3,1.92,1.25,4.0,paint.Body,Enum.PartType.Ball)
 p("Belly",0,-.32,.22,1.65,.66,3.22,paint.Ink,Enum.PartType.Ball)
 p("CockpitSeat",0,.46,.08,1.29,1.38,.44,paint.Ink)
 p("PilotJacket",0,.71,-.46,1.03,.84,.71,paint.Body)
 avatarHead(aircraft,center+Vector3.new(0,1.55,-.5),Color3.fromRGB(206,140,94),.91)
 p("FlightHelmet",0,2.03,-.47,1.42,.62,1.35,paint.Trim,Enum.PartType.Ball)
 p("FlightStripe",0,2.23,-.47,.22,.21,1.05,paint.Highlight,Enum.PartType.Ball)
 p("Canopy",0,.56,-1.34,1.51,.61,.58,Color3.fromRGB(82,215,255),Enum.PartType.Ball)
 p("CanopyBrace",0,.83,-1.31,1.29,.12,.16,paint.Ink)
 dressAvatar(aircraft,"Skywing")
 p("TailBoom",0,.04,2.4,.65,.49,2.17,paint.Trim)
 p("TailWing",0,.19,3.36,2.67,.18,.66,paint.Highlight)
 p("TailFin",0,.47,3.2,.22,1.01,.66,paint.Trim)
 p("WingSpar",0,0,.43,5.2,.32,1.37,paint.Highlight)
 for _,sign in ipairs({-1,1}) do
  local x=sign*2.18
  p("RotorHousing",x,.16,.43,1.45,.76,1.7,paint.Trim,Enum.PartType.Ball)
  disc(aircraft,"RotorDuct",center+Vector3.new(x,.53,.43),.87,.24,paint.Ink)
  disc(aircraft,"RotorHub",center+Vector3.new(x,.71,.43),.22,.2,paint.Highlight)
  for blade=0,2 do
   local part=p("RotorBlade",x,.71,.43,1.48,.08,.16,paint.Highlight)
   part.CFrame*=CFrame.Angles(0,blade*math.pi/3,0)
  end
  p("WingLamp",x+sign*.78,.15,.43,.20,.23,.28,sign==1 and Color3.fromRGB(100,255,166) or Color3.fromRGB(255,103,95)).Material=Enum.Material.Neon
  if power>=1 then p("GunPod",sign*1.15,-.28,-.22,.54,.54,1.95,paint.Ink) end
  if power>=2 then
   p("ArmorPlate",sign*.76,-.14,.28,.29,.61,2.1,paint.Highlight)
   p("GunTip",sign*1.15,-.28,-1.23,.33,.34,.2,paint.Trim)
  end
  if power>=3 then p("HeavyBattery",x,-.34,-.28,.8,.61,1.8,paint.Trim) end
  if speed>=1 then p("Thruster",sign*.62,-.19,1.75,.47,.46,.66,paint.Accent).Material=Enum.Material.Neon end
  if speed>=3 then p("Booster",sign*1.24,.06,1.31,.47,.56,1.06,paint.Accent).Material=Enum.Material.Neon end
 end
 if speed>=2 then
  p("RadarStem",0,.68,1.23,.18,.47,.18,paint.Ink)
  p("RadarDish",0,.92,1.23,.94,.26,.48,paint.Accent)
 end
 dressKit(aircraft,center,"Skywing",paint)
 shotOrigin(aircraft,center+V.SkywingMuzzle)
 for _,part in ipairs(aircraft:GetDescendants()) do
  if part:IsA("BasePart") then part.CanQuery=false end
 end
 local scale=model:GetAttribute("BattleScale") or 1
 if scale~=1 then scaleGeometry(aircraft,pos,scale) end
 aircraft.Parent=model
end

V.SkywingMuzzle=Vector3.new(0,-.37,-2.05)
function V.skywingMuzzleOffset(model)
 return V.SkywingMuzzle*((model and model:GetAttribute("BattleScale")) or 1)
end
function V.skywingPose(position,direction)
 local altitude=position+Vector3.new(0,15,0)
 if direction then return CFrame.lookAt(altitude,altitude+direction) end
 return CFrame.new(altitude)
end

towerKits.Skywing=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("LaunchStripe",0,.9,0,.32,.065,3.22,paint.Trim)
 for _,side in ipairs({-1,1}) do
  p("PadLamp",side*1.52,.93,0,.28,.17,.96,paint.Accent).Material=Enum.Material.Neon
 end
 buildSkywing(model,pos,paint,0,0)
end

function V.tower(parent,kind,pos,side,id,skin,ascension)
 local m=Instance.new("Model")
 m.Name=kind.."_"..id
 m:SetAttribute("TowerId",id)
 m:SetAttribute("Side",side)
 m:SetAttribute("Kind",kind)
 m:SetAttribute("Skin",skin or "Classic")
 local paint=towerPaint(kind,skin)
 disc(m,"Footing",pos+Vector3.new(0,.25,0),2.70,.50,paint.Ink)
 disc(m,"Trim",pos+Vector3.new(0,.55,0),2.63,.20,paint.Trim)
 disc(m,"Deck",pos+Vector3.new(0,.76,0),2.46,.24,paint.Highlight)
 local root
 if C.Towers[kind].Airborne then
  root=V.part(m,"Root",Vector3.new(.2,.2,.2),pos+Vector3.new(0,2.5,0),paint.Ink)
  root.Transparency=1
  root.CanQuery=false
 else
  root=recruit(m,pos,recruitSkin[kind],paint)
 end
 local muzzle=towerKits[kind](m,pos,paint,ascension or 0)
 if muzzle then shotOrigin(m,pos+muzzle) end
 if kind=="Idol" then m:SetAttribute("Ascension",ascension or 0) end
 m.PrimaryPart=root
 if not C.Towers[kind].Airborne then
  dressKit(m,pos,kind,paint)
  dressAvatar(m,kind)
 end
 m.Parent=parent
 return m
end

local function speedKit(folder,pos,kind,paint,level)
 if level==0 then return end
 local p=towerParts(folder,pos)
 local aqua=Color3.fromRGB(128,238,203)
 local darkAqua=Color3.fromRGB(46,109,104)
 if kind=="Farm" then
  for _,x in ipairs({-2.08,2.08}) do
   disc(folder,"SprinklerStand",pos+Vector3.new(x,1.17,.20),.41,.32,darkAqua)
   p("Sprinkler",x,1.69,.20,.28,.84,.28,cream)
   p("SprinklerNozzle",x,2.13,.20,.79,.22,.40,aqua)
  end
  if level>=2 then
   p("HarvestDrone",2.23,5.4,1.25,1.58,.62,1.33,paint.Ink)
   p("DroneShell",2.23,5.61,1.25,1.52,.41,1.25,cream)
   for _,x in ipairs({1.47,2.99}) do
    disc(folder,"RotorGuard",pos+Vector3.new(x,5.81,1.25),.56,.18,darkAqua)
    p("DroneRotor",x,5.94,1.25,.94,.12,.23,aqua)
   end
   p("DroneCollector",2.23,5.0,1.25,.69,.26,.60,paint.Trim)
  end
  if level>=3 then
   p("CollectorCabinet",0,2.12,1.61,2.18,1.70,.88,darkAqua)
   p("CollectorDisplay",0,2.42,2.07,1.31,.62,.11,aqua)
   disc(folder,"CollectorBeacon",pos+Vector3.new(0,3.09,1.61),.41,.25,paint.Trim)
  end
  return
 end
 for _,x in ipairs({-1.96,1.96}) do
  p("ReloadVent",x,2.31,1.08,.58,1.18,1.13,paint.Ink)
  p("VentShell",x,2.44,1.25,.60,.86,.88,darkAqua)
  for row=0,2 do p("VentStripe",x,2.18+row*.25,1.71,.37,.11,.11,aqua) end
 end
 if level>=2 then
  local x=-1.33
  p("RadarPack",x,3.86,1.17,.93,1.16,.82,paint.Ink)
  p("RadarMast",x,5.57,1.44,.30,2.79,.30,cream)
  local dish=p("RadarDish",x,6.91,1.44,1.96,.46,1.77,darkAqua,Enum.PartType.Ball)
  dish.CFrame*=CFrame.Angles(-.28,0,.30)
  local lens=p("RadarLens",x,7.05,1.40,1.62,.31,1.42,aqua,Enum.PartType.Ball)
  lens.CFrame*=CFrame.Angles(-.28,0,.30)
  p("RadarBeacon",x,7.26,1.39,.31,.35,.31,cream,Enum.PartType.Ball)
 end
 if level>=3 then
  for _,x in ipairs({-1.96,1.96}) do
   disc(folder,"HyperSocket",pos+Vector3.new(x,2.97,1.3),.52,.26,paint.Ink)
   p("HyperCapacitor",x,3.51,1.30,.69,1.06,.68,aqua,Enum.PartType.Ball).Material=Enum.Material.Neon
   disc(folder,"CapacitorCap",pos+Vector3.new(x,3.94,1.30),.35,.21,cream)
  end
 end
end

function V.refreshTower(model,power,speed)
 for _,name in ipairs({"UpgradePips","UpgradeVisuals"}) do
  local old=model:FindFirstChild(name)
  if old then old:Destroy() end
 end
 local gear=Instance.new("Folder")
 gear.Name="UpgradeVisuals"
 gear.Parent=model
 local pos=model.PrimaryPart.Position-Vector3.new(0,2.5,0)
 local kind=model:GetAttribute("Kind")
 local paint=towerPaint(kind,model:GetAttribute("Skin"))
 for index=1,power+speed do
  local angle=(index-3)*.27
  local at=pos+Vector3.new(math.sin(angle)*2.09,.92,-math.cos(angle)*2.09)
  disc(gear,"UpgradeStar",at,.17,.15,index<=power and Color3.fromRGB(255,183,64) or Color3.fromRGB(116,245,204))
 end
 if C.Towers[kind].Airborne then
  buildSkywing(model,pos,paint,power,speed)
 else
  local muzzle=towerPower[kind](model,gear,pos,paint,power)
  speedKit(gear,pos,kind,paint,speed)
  if muzzle then shotOrigin(gear,pos+muzzle) end
 end
 local rotation=model.PrimaryPart.CFrame.Rotation
 local scale=model:GetAttribute("BattleScale") or 1
 for _,part in ipairs(gear:GetDescendants()) do
  if part:IsA("BasePart") then
   part.Size*=scale
   part.CFrame=CFrame.new(pos)*rotation*CFrame.new((part.Position-pos)*scale)*part.CFrame.Rotation
  end
 end
 model:SetAttribute("PowerLevel",power)
 model:SetAttribute("SpeedLevel",speed)
end
local heroSuit={
 Ember={Skin=Color3.fromRGB(230,163,104),Body=Color3.fromRGB(214,93,58)},
 Glacier={Skin=Color3.fromRGB(229,188,154),Body=Color3.fromRGB(76,160,215)},
 Orbit={Skin=Color3.fromRGB(150,99,75),Body=Color3.fromRGB(133,106,210)},
 Terra={Skin=Color3.fromRGB(164,111,78),Body=Color3.fromRGB(69,148,91)},
 Volt={Skin=Color3.fromRGB(241,188,135),Body=Color3.fromRGB(228,173,46)},
 Nyx={Skin=Color3.fromRGB(191,137,105),Body=Color3.fromRGB(81,76,147)},
}
local function heroPaint(key)
 local color=C.Heroes[key].Color
 return {
  Trim=color,
  Accent=color,
  Body=heroSuit[key].Body,
  Highlight=color:Lerp(cream,.71),
  Ink=navy,
 }
end

local heroKits={}
local heroGear={}

local emberRed=Color3.fromRGB(207,65,48)
local emberGold=Color3.fromRGB(255,211,97)
local emberFire=Color3.fromRGB(255,117,54)
local glacierBlue=Color3.fromRGB(46,132,185)
local glacierIce=Color3.fromRGB(159,237,255)

heroKits.Ember=function(model,pos,paint)
 local p=towerParts(model,pos)
 -- Swept flame hair sits above the brow and leaves the whole face open.
 p("EmberHairBack",0,6.04,.53,2.56,1.39,1.28,emberRed,Enum.PartType.Ball)
 p("EmberHairCap",0,6.43,.05,2.62,.88,2.23,emberRed,Enum.PartType.Ball)
 local sweep=p("EmberFlameSweep",.03,6.82,.23,1.68,.78,1.57,emberFire,Enum.PartType.Ball)
 sweep.CFrame*=CFrame.Angles(-.27,0,-.20)
 local flame=p("EmberFlameTip",.44,7.03,.42,.96,.69,1.04,paint.Trim,Enum.PartType.Ball)
 flame.CFrame*=CFrame.Angles(-.32,0,-.33)
 p("EmberHairShine",-.32,6.92,-.08,.65,.17,1.03,emberGold,Enum.PartType.Ball)

 p("EmberBackHarness",0,3.36,1.04,2.17,1.85,.60,paint.Ink)
 p("EmberFuelPack",0,3.43,1.40,1.90,1.55,.69,emberRed)
 for _,x in ipairs({-.58,.58}) do
  p("EmberPackStrip",x,3.46,1.77,.27,1.18,.13,paint.Trim)
 end
 tube(model,"EmberMedallion",pos+Vector3.new(0,3.48,-1.04),.35,.63,paint.Ink)
 tube(model,"EmberMedallionRim",pos+Vector3.new(0,3.48,-1.24),.16,.52,emberGold)
 p("EmberReactor",0,3.48,-1.35,.49,.49,.22,emberFire,Enum.PartType.Ball).Material=Enum.Material.Neon
 p("FlareGauntlet",1.69,2.64,-.47,1.21,1.09,1.52,paint.Ink,Enum.PartType.Ball)
 p("FlareGauntletShell",1.69,2.72,-.58,1.23,.84,1.36,emberRed,Enum.PartType.Ball)
 tube(model,"FlareLensRing",pos+Vector3.new(1.69,2.72,-1.25),.35,.44,emberGold)
 tube(model,"FlareLens",pos+Vector3.new(1.69,2.72,-1.44),.12,.25,emberFire).Material=Enum.Material.Neon
end

heroGear.Ember=function(folder,pos,paint,level)
 local p=towerParts(folder,pos)
 if level>=3 then
  for _,side in ipairs({-1,1}) do
   local plate=p("AfterburnPauldron",side*1.72,4.04,.09,1.30,.86,1.40,emberRed,Enum.PartType.Ball)
   plate.CFrame*=CFrame.Angles(0,0,-side*.26)
   local tip=p("AfterburnFlame",side*1.93,4.37,.20,.80,.51,1.17,emberGold,Enum.PartType.Ball)
   tip.CFrame*=CFrame.Angles(0,0,-side*.33)
  end
 end
 if level>=7 then
  local cape=p("FireCaptainCape",0,2.72,1.38,2.93,2.75,.24,emberRed)
  cape.CFrame*=CFrame.Angles(-.22,0,0)
  for _,side in ipairs({-1,1}) do
   local seam=p("FireCaptainCapeTrim",side*1.44,2.68,1.51,.20,2.72,.20,emberGold)
   seam.CFrame*=CFrame.Angles(-.22,0,0)
  end
 end
 if level>=10 then
  tube(folder,"SupernovaCollar",pos+Vector3.new(1.69,2.72,-1.60),.32,.57,paint.Highlight)
  tube(folder,"SupernovaBore",pos+Vector3.new(1.69,2.72,-1.78),.09,.39,emberRed)
  tube(folder,"SupernovaCore",pos+Vector3.new(1.69,2.72,-1.84),.06,.25,emberFire).Material=Enum.Material.Neon
 end
 if level>=20 then
  p("PhoenixCrownBand",0,6.50,-.94,2.30,.25,.37,emberGold)
  for _,side in ipairs({-1,0,1}) do
   local point=p("PhoenixCrownFlame",side*.78,6.94+(1-math.abs(side))*.34,-1.02,.61,1.03,.40,emberGold,Enum.PartType.Ball)
   point.CFrame*=CFrame.Angles(0,0,-side*.31)
  end
  for _,side in ipairs({-1,1}) do
   for feather=1,3 do
    local wing=p("PhoenixFeather",side*(1.82+feather*.30),3.96+feather*.37,1.12+feather*.11,.62,1.75+feather*.31,.43,feather==3 and emberGold or emberFire,Enum.PartType.Ball)
    wing.CFrame*=CFrame.Angles(-.14,0,-side*.45)
   end
  end
 end
end

heroKits.Glacier=function(model,pos,paint)
 local p=towerParts(model,pos)
 -- The dark brim anchors the ice blue helmet, while the cheek pieces frame the eyes.
 p("GlacierHelmetBack",0,5.97,.49,2.66,1.81,1.65,glacierBlue,Enum.PartType.Ball)
 p("GlacierHelmetDome",0,6.40,.04,2.69,1.12,2.34,paint.Trim,Enum.PartType.Ball)
 p("GlacierHelmetBrim",0,6.15,-.15,2.72,.20,2.38,paint.Ink,Enum.PartType.Ball)
 p("GlacierHelmetCrest",0,6.73,.05,.82,.58,1.53,iceWhite,Enum.PartType.Ball)
 for _,side in ipairs({-1,1}) do
  p("GlacierEarCover",side*1.23,5.76,.05,.52,1.14,1.38,paint.Highlight,Enum.PartType.Ball)
  p("GlacierEarInlay",side*1.46,5.79,-.11,.14,.60,.65,glacierBlue,Enum.PartType.Ball)
 end
 p("GlacierScarf",0,4.52,-.10,2.50,.46,1.89,iceWhite,Enum.PartType.Ball)
 local scarfTail=p("GlacierScarfTail",-.98,3.81,-1.09,.46,1.30,.22,paint.Trim)
 scarfTail.CFrame*=CFrame.Angles(0,0,-.20)

 p("PermafrostStaff",1.72,3.67,-.62,.38,5.11,.38,paint.Ink)
 p("StaffGrip",1.72,2.49,-.62,.61,1.04,.57,glacierBlue,Enum.PartType.Ball)
 p("StaffFerrule",1.72,5.92,-.62,.57,.73,.54,iceWhite)
 local staffGem=p("StaffCrystal",1.72,6.51,-.62,1.04,1.07,.83,paint.Trim)
 staffGem.CFrame*=CFrame.Angles(0,.27,math.pi/4)
 local glint=p("StaffCrystalGlint",1.72,6.53,-1.10,.52,.52,.17,iceWhite)
 glint.CFrame*=CFrame.Angles(0,0,math.pi/4)

 local shield=p("GlacierBuckler",-1.84,3.09,-.86,1.31,1.76,.46,glacierBlue)
 shield.CFrame*=CFrame.Angles(0,-.11,.12)
 local inlay=p("GlacierShieldCrystal",-1.84,3.12,-1.12,.88,.89,.29,glacierIce)
 inlay.CFrame*=CFrame.Angles(0,0,math.pi/4+.12)
end

heroGear.Glacier=function(folder,pos,paint,level)
 local p=towerParts(folder,pos)
 if level>=3 then
  for _,side in ipairs({-1,1}) do
   local coat=p("WinterPauldron",side*1.69,4.09,.10,1.19,.76,1.38,iceWhite,Enum.PartType.Ball)
   coat.CFrame*=CFrame.Angles(0,0,-side*.27)
  end
 end
 if level>=7 then
  p("IceScoutPack",-1.08,3.85,1.14,1.06,1.68,.81,glacierBlue)
  p("IceScoutAntenna",-1.54,4.99,1.19,.17,1.76,.18,iceWhite)
  p("IceScoutBeacon",-1.54,5.82,1.19,.52,.48,.49,glacierIce,Enum.PartType.Ball)
 end
 if level>=10 then
  local guard=p("PolarReachShield",-1.88,3.11,-1.13,1.48,1.96,.47,iceWhite)
  guard.CFrame*=CFrame.Angles(0,-.11,.12)
  local lens=p("PolarReachLens",-1.88,3.13,-1.42,.99,1.01,.18,paint.Trim)
  lens.CFrame*=CFrame.Angles(0,0,math.pi/4+.12)
  local staffTip=p("PolarReachCrystal",1.72,6.98,-.62,.66,.69,.64,iceWhite)
  staffTip.CFrame*=CFrame.Angles(0,.27,math.pi/4)
 end
 if level>=20 then
  p("AbsoluteZeroTiara",0,6.43,-1.05,2.33,.25,.39,glacierBlue)
  for _,side in ipairs({-1,0,1}) do
   local crown=p("AbsoluteZeroCrownCrystal",side*.75,6.77+(1-math.abs(side))*.30,-1.13,.57,.66,.39,iceWhite)
   crown.CFrame*=CFrame.Angles(0,0,math.pi/4)
  end
  for _,side in ipairs({-1,1}) do
   local mantle=p("AbsoluteZeroIceMantle",side*2.10,4.54,1.28,.62,2.57,.73,glacierBlue)
   mantle.CFrame*=CFrame.Angles(-.17,math.pi/4,-side*.39)
   local prism=p("AbsoluteZeroIcePrism",side*2.54,4.95,1.36,.57,2.75,.62,glacierIce)
   prism.CFrame*=CFrame.Angles(-.16,math.pi/4,-side*.43)
  end
 end
end

local orbitCyan=Color3.fromRGB(137,236,248)
local orbitGold=Color3.fromRGB(255,208,86)
local voltTurquoise=Color3.fromRGB(98,225,221)
local voltCream=Color3.fromRGB(255,247,191)

-- The astronaut helmet frames the face with a thick rim and a shallow rear shell.
heroKits.Orbit=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("OrbitalHelmetRear",0,5.73,.47,2.84,2.60,1.83,paint.Ink,Enum.PartType.Ball)
 p("OrbitalHelmetShell",0,6.54,.18,2.73,1.37,2.38,paint.Trim,Enum.PartType.Ball)
 p("HelmetCrownGlint",-.55,6.92,-.58,.88,.19,.61,paint.Highlight,Enum.PartType.Ball)
 p("VisorBrowSeal",0,6.20,-1.03,2.70,.31,.52,paint.Ink)
 p("VisorRim",0,6.27,-1.31,2.18,.17,.15,orbitCyan)
 p("HelmetCollar",0,4.53,-.08,2.32,.32,2.03,paint.Highlight)
 for _,side in ipairs({-1,1}) do
  p("HelmetCheekGuard",side*1.22,5.40,-.81,.44,1.08,.74,paint.Ink,Enum.PartType.Ball)
  p("HelmetComms",side*1.40,5.69,-.14,.49,1.10,1.11,paint.Trim,Enum.PartType.Ball)
  p("CommsGlow",side*1.62,5.69,-.21,.17,.51,.56,orbitCyan,Enum.PartType.Ball)
 end
 p("LifeSupportCase",0,3.71,1.22,2.27,2.19,1.14,paint.Ink)
 p("LifeSupportShell",0,3.81,1.61,2.08,1.94,.68,paint.Trim)
 p("ControlPanel",0,3.56,-1.04,1.71,1.01,.38,paint.Ink)
 p("ControlScreen",-.20,3.65,-1.27,.92,.58,.11,orbitCyan)
 p("ControlKnob",.50,3.67,-1.31,.25,.25,.20,orbitGold,Enum.PartType.Ball)
 p("ControlLabel",-.12,3.58,-1.342,.39,.09,.04,paint.Ink)
 local dish=disc(model,"SupplyAntenna",pos+Vector3.new(-2.06,6.98,.90),.52,.16,paint.Highlight)
 dish.CFrame*=CFrame.Angles(.31,0,.20)
 p("AntennaPost",-2.06,5.71,.90,.24,2.51,.24,paint.Ink)
 p("AntennaReceiver",-2.06,7.12,.90,.41,.41,.41,orbitCyan,Enum.PartType.Ball)
end

heroGear.Orbit=function(folder,pos,paint,level)
 local p=towerParts(folder,pos)
 if level>=3 then
  for _,side in ipairs({-1,1}) do
   p("SupplyPouch",side*1.31,2.64,-.38,.85,.86,.88,paint.Ink)
   p("SupplyFlap",side*1.31,2.92,-.67,.69,.31,.45,orbitGold)
   p("SupplyClasp",side*1.31,2.64,-.86,.27,.30,.13,paint.Highlight)
  end
 end
 if level>=7 then
  for _,side in ipairs({-1,1}) do
   local x=side*1.33
   p("HarvestLinkCell",x,4.20,1.50,.75,1.75,.71,orbitCyan,Enum.PartType.Ball)
   disc(folder,"HarvestLinkCap",pos+Vector3.new(x,4.90,1.50),.37,.28,paint.Ink)
   p("HarvestLinkLight",x,4.96,1.50,.36,.14,.35,Color3.fromRGB(172,240,119))
  end
 end
 if level>=10 then
  p("NavigatorBoom",1.87,6.37,.88,.32,2.13,.32,paint.Ink)
  p("NavigatorMount",1.87,7.48,.88,.72,.33,.70,paint.Trim)
  p("NavigatorOrb",1.87,7.82,.88,.62,.62,.62,orbitCyan,Enum.PartType.Ball).Material=Enum.Material.Neon
 end
 if level>=20 then
  for _,side in ipairs({-1,1}) do
   local x=side*2.44
   local wing=p("OrbitalWing",x,5.62,1.47,.81,2.78,.64,paint.Ink)
   wing.CFrame*=CFrame.Angles(0,0,-side*.28)
   local trim=p("OrbitalWingPanel",x,5.69,1.18,.67,2.39,.24,paint.Trim)
   trim.CFrame*=CFrame.Angles(0,0,-side*.28)
   p("OrbitalPod",side*2.80,6.86,1.45,1.04,1.04,1.04,orbitGold,Enum.PartType.Ball)
   p("OrbitalPodGlint",side*2.67,7.07,1.01,.28,.24,.13,paint.Highlight,Enum.PartType.Ball)
  end
 end
end

-- Volt's open helmet, cheek pads and broad painted stripe read as a racer.
heroKits.Volt=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("RacerShellRear",0,5.89,.52,2.75,2.38,1.78,paint.Ink,Enum.PartType.Ball)
 p("RacerShell",0,6.43,.12,2.77,1.62,2.48,paint.Trim,Enum.PartType.Ball)
 p("RaceStripe",0,6.86,-.26,.59,.68,1.83,voltCream,Enum.PartType.Ball)
 p("RacerPeak",0,6.17,-1.15,2.63,.24,.57,paint.Ink)
 p("RacerPeakAccent",0,6.22,-1.44,2.22,.12,.15,voltTurquoise)
 for _,side in ipairs({-1,1}) do
  p("RacerEarpiece",side*1.26,5.53,.15,.52,1.29,1.17,paint.Ink,Enum.PartType.Ball)
  p("RacerEarpieceCap",side*1.50,5.60,.17,.33,.84,.80,paint.Trim,Enum.PartType.Ball)
  p("RacerEarInset",side*1.65,5.60,.12,.15,.45,.48,voltTurquoise,Enum.PartType.Ball)
  p("RacerCuff",side*1.64,2.78,-.10,1.07,.35,1.24,paint.Highlight)
 end
 p("BatteryPack",0,3.76,1.22,2.29,2.09,1.19,paint.Ink)
 p("BatteryHousing",0,3.88,1.65,1.98,1.84,.58,paint.Body)
 p("OverdriveBadge",0,3.66,-1.05,1.16,.92,.34,paint.Ink)
 local bar=p("FlashStripe",-.12,3.80,-1.24,.20,.56,.12,paint.Trim)
 bar.CFrame*=CFrame.Angles(0,0,-.49)
 bar=p("FlashStripe",.03,3.52,-1.25,.19,.49,.12,paint.Trim)
 bar.CFrame*=CFrame.Angles(0,0,-.49)
 p("FlashBridge",0,3.65,-1.25,.42,.13,.12,voltCream)
end

heroGear.Volt=function(folder,pos,paint,level)
 local p=towerParts(folder,pos)
 if level>=3 then
  for _,x in ipairs({-.63,.63}) do
   disc(folder,"ChargeTerminal",pos+Vector3.new(x,4.78,1.56),.32,.26,paint.Ink)
   p("LongChargeCell",x,5.15,1.55,.52,.77,.51,voltTurquoise,Enum.PartType.Ball)
   disc(folder,"TerminalCap",pos+Vector3.new(x,5.48,1.55),.24,.17,voltCream)
  end
 end
 if level>=7 then
  for _,side in ipairs({-1,1}) do
   local x=side*2.21
   local fin=p("QuickHandsFin",x,4.68,.87,.66,1.89,.61,paint.Ink)
   fin.CFrame*=CFrame.Angles(-.24,0,-side*.40)
   local flash=p("QuickHandsStripe",x,4.73,.53,.47,1.58,.16,paint.Trim)
   flash.CFrame*=CFrame.Angles(-.24,0,-side*.40)
  end
 end
 if level>=10 then
  for _,side in ipairs({-1,1}) do
   local x=side*2.0
   p("CurrentPost",x,6.11,1.32,.34,2.13,.32,paint.Ink)
   disc(folder,"CurrentSocket",pos+Vector3.new(x,7.01,1.32),.46,.28,paint.Trim)
   p("DoubleCurrentOrb",x,7.43,1.32,.88,.88,.88,voltTurquoise,Enum.PartType.Ball).Material=Enum.Material.Neon
  end
 end
 if level>=20 then
  p("ThunderCrownMount",0,7.17,1.10,1.29,.69,.51,paint.Ink)
  local upper=p("ThunderBolt",-.23,8.39,1.1,.53,1.69,.43,paint.Trim)
  upper.CFrame*=CFrame.Angles(0,0,-.48)
  local lower=p("ThunderBolt",.19,7.62,1.1,.52,1.50,.43,paint.Trim)
  lower.CFrame*=CFrame.Angles(0,0,-.48)
  p("ThunderBoltJoint",0,8.02,1.08,1.19,.33,.49,voltCream)
 end
end

local fern=Color3.fromRGB(68,146,98)
local forest=Color3.fromRGB(38,91,69)
local bark=Color3.fromRGB(142,91,54)
local leafGold=Color3.fromRGB(255,215,111)
local moonInk=Color3.fromRGB(50,53,113)
local twilight=Color3.fromRGB(107,102,205)
local moonSilver=Color3.fromRGB(220,232,255)
local starlight=Color3.fromRGB(133,229,251)

local function terraLeaf(p,name,x,y,z,w,h,color,tilt)
 local leaf=p(name,x,y,z,w,h,.23,color,Enum.PartType.Ball)
 leaf.CFrame*=CFrame.Angles(0,0,tilt or 0)
 return leaf
end

heroKits.Terra=function(model,pos,paint)
 local p=towerParts(model,pos)
 -- The brim meets the top of the head and leaves the eyes uncovered.
 disc(model,"RangerBrim",pos+Vector3.new(0,6.44,-.06),1.49,.20,forest)
 p("RangerCap",0,6.78,.04,2.49,.69,2.26,fern)
 p("CapTop",0,7.15,.06,2.18,.16,1.96,paint.Trim)
 p("CapBand",0,6.56,-1.12,2.36,.22,.19,cream)
 terraLeaf(p,"CapLeaf",1.21,6.96,.06,.49,1.06,leafGold,-.49)
 p("CapLeafClasp",1.22,6.61,-.08,.19,.21,.21,bark,Enum.PartType.Ball)
 p("RangerVest",0,3.49,-1.02,1.90,1.39,.21,forest)
 p("VestClasp",0,4.10,-1.17,.39,.28,.17,leafGold)
 -- A shield on one forearm and a living sapling in the other hand.
 p("ShieldGrip",-1.61,2.73,-.98,.44,.67,.63,bark)
 tube(model,"LeafShield",pos+Vector3.new(-1.72,3.03,-1.55),.36,1.09,forest)
 tube(model,"ShieldEdge",pos+Vector3.new(-1.72,3.03,-1.79),.18,.96,leafGold)
 tube(model,"ShieldFace",pos+Vector3.new(-1.72,3.03,-1.91),.12,.82,fern)
 terraLeaf(p,"ShieldLeaf",-1.74,3.08,-2.02,.54,1.16,paint.Highlight,-.34)
 p("StaffGrip",1.70,2.45,-.55,.54,.57,.57,forest)
 p("SaplingStaff",1.98,2.85,-.57,.31,4.09,.31,bark)
 disc(model,"StaffCollar",pos+Vector3.new(1.98,4.84,-.57),.26,.27,leafGold)
 terraLeaf(p,"SaplingLeaf",1.78,5.16,-.57,.61,.83,paint.Trim,.60)
 terraLeaf(p,"SaplingLeaf",2.29,5.28,-.57,.59,.99,paint.Highlight,-.55)
end

heroGear.Terra=function(folder,pos,paint,level)
 local p=towerParts(folder,pos)
 if level>=3 then
  for _,side in ipairs({-1,1}) do
   local root=p("RootBrace",side*1.84,1.05,.92,1.48,.24,.27,bark)
   root.CFrame*=CFrame.Angles(0,side*.41,0)
   terraLeaf(p,"RootLeaf",side*2.29,1.28,.97,.49,.40,paint.Trim,-side*.38)
  end
 end
 if level>=7 then
  for _,side in ipairs({-1,1}) do
   p("FortressPauldron",side*1.57,4.22,.35,1.16,.54,1.43,forest)
   p("FortressInlay",side*1.57,4.50,.30,.88,.13,1.18,paint.Trim)
  end
  for _,side in ipairs({-1,1}) do
   p("ShieldStud",-1.72+side*.83,3.03,-1.91,.19,.22,.18,cream,Enum.PartType.Ball)
  end
 end
 if level>=10 then
  disc(folder,"RenewalCollar",pos+Vector3.new(1.98,4.88,-.57),.32,.18,paint.Highlight)
  p("RenewalBud",1.98,5.42,-.65,.53,.66,.46,leafGold,Enum.PartType.Ball)
  terraLeaf(p,"RenewalLeaf",2.23,5.66,-.60,.43,.60,paint.Trim,-.66)
 end
 if level>=20 then
  p("GuardianMantle",0,3.52,1.02,2.80,2.05,.32,forest)
  for _,side in ipairs({-1,1}) do
   terraLeaf(p,"GuardianLeaf",side*2.06,4.18,1.17,.82,1.88,paint.Trim,-side*.70)
   terraLeaf(p,"GuardianLeaf",side*2.29,3.59,1.09,.68,1.40,paint.Highlight,-side*.97)
  end
  tube(folder,"GuardianSeal",pos+Vector3.new(-1.72,3.03,-2.17),.12,.35,leafGold)
  terraLeaf(p,"GuardianCrest",-1.72,3.08,-2.25,.25,.52,forest,-.36)
 end
end

local function lunarStaff(model,pos,x,y,z)
 local p=towerParts(model,pos)
 p("MoonStaff",x,2.82,z,.28,4.05,.28,moonInk)
 disc(model,"MoonStaffCollar",pos+Vector3.new(x,4.80,z),.35,.24,moonSilver)
 -- Overlapping tapered beads form a single crescent attached to the staff.
 for i=0,8 do
  local turn=math.rad(42+i*35)
  local size=.27+.24*math.sin(math.pi*i/8)
  p("MoonCrescent",x+math.cos(turn)*.56,y+math.sin(turn)*.56,z,size,size,.31,moonSilver,Enum.PartType.Ball)
 end
end

heroKits.Nyx=function(model,pos,paint)
 local p=towerParts(model,pos)
 p("HoodBack",0,5.87,1.05,2.42,1.57,.48,moonInk)
 p("HoodCap",0,6.57,.05,2.56,.53,2.30,moonInk)
 p("HoodPanel",0,6.86,.10,2.24,.23,1.93,twilight)
 p("HoodBrow",0,6.36,-1.11,2.37,.22,.22,paint.Trim)
 for _,side in ipairs({-1,1}) do
  p("HoodSeam",side*1.19,5.91,-.04,.24,1.06,1.92,moonInk)
  p("CollarFlap",side*.74,4.22,-1.06,.47,.41,.29,twilight)
 end
 p("Mantle",0,3.43,1.10,2.69,2.12,.45,moonInk)
 local jewel=p("CloakClasp",0,4.12,-1.19,.46,.46,.25,moonSilver)
 jewel.CFrame*=CFrame.Angles(0,0,math.pi/4)
 p("Satchel",-.69,2.82,-1.09,.76,.66,.30,twilight)
 p("SatchelClasp",-.69,2.92,-1.27,.24,.18,.12,paint.Highlight)
 p("MoonStaffGrip",1.72,2.42,-.54,.56,.48,.58,moonInk)
 lunarStaff(model,pos,2.02,5.05,-.57)
end

heroGear.Nyx=function(folder,pos,paint,level)
 local p=towerParts(folder,pos)
 if level>=3 then
  local jewel=p("MoonSight",0,6.43,-1.25,.42,.42,.19,moonSilver)
  jewel.CFrame*=CFrame.Angles(0,0,math.pi/4)
  local lens=p("MoonSightLens",0,6.43,-1.36,.22,.22,.08,starlight)
  lens.CFrame*=CFrame.Angles(0,0,math.pi/4)
 end
 if level>=7 then
  V.ring(folder,"GravityField",pos+Vector3.new(0,1.08,0),2.51,paint.Trim)
  for _,side in ipairs({-1,1}) do
   p("GravityAnchor",side*1.99,1.24,.68,.57,.41,.55,moonInk)
   p("AnchorLens",side*1.99,1.47,.68,.34,.16,.32,starlight,Enum.PartType.Ball)
  end
 end
 if level>=10 then
  p("GravityGauntlet",-1.65,2.68,-.19,1.12,.81,1.21,moonInk)
  p("GauntletInlay",-1.65,2.71,-.84,.58,.44,.14,moonSilver)
  p("GauntletLens",-1.65,2.71,-.93,.29,.29,.13,starlight,Enum.PartType.Ball).Material=Enum.Material.Neon
  disc(folder,"StaffSocket",pos+Vector3.new(2.02,4.78,-.57),.40,.16,twilight)
 end
 if level>=20 then
  p("Singularity",2.03,5.17,-.57,.53,.53,.53,moonInk,Enum.PartType.Ball)
  p("SingularityLight",2.05,5.22,-.82,.27,.27,.13,starlight,Enum.PartType.Ball).Material=Enum.Material.Neon
  for _,side in ipairs({-1,1}) do
   local mantle=p("OracleWing",side*1.71,3.89,1.26,.81,1.85,.36,twilight)
   mantle.CFrame*=CFrame.Angles(0,0,-side*.43)
   local edge=p("OracleWingEdge",side*1.99,4.03,1.05,.17,1.46,.14,moonSilver)
   edge.CFrame*=CFrame.Angles(0,0,-side*.43)
  end
 end
end

function V.hero(parent,key,pos)
 local model=Instance.new("Model")
 model.Name=C.Heroes[key].Name
 model:SetAttribute("Hero",key)
 model:SetAttribute("HeroLevel",1)
 local paint=heroPaint(key)
 disc(model,"HeroFooting",pos+Vector3.new(0,.21,0),3.45,.44,paint.Ink)
 disc(model,"HeroTrim",pos+Vector3.new(0,.49,0),3.34,.18,paint.Trim)
 disc(model,"HeroDeck",pos+Vector3.new(0,.72,0),3.12,.30,paint.Highlight)
 disc(model,"DeckInset",pos+Vector3.new(0,.875,0),2.62,.07,paint.Body:Lerp(cream,.48))
 for _,x in ipairs({-.95,0,.95}) do
  disc(model,"HeroBadgeStud",pos+Vector3.new(x,.89,-2.63),.16,.13,paint.Trim)
 end
 model.PrimaryPart=recruit(model,pos,heroSuit[key].Skin,paint)
 heroKits[key](model,pos,paint)
 dressAvatar(model,key)
 model.Parent=parent
 return model
end

function V.refreshHero(model,key,level)
 local previous=model:FindFirstChild("LevelGear")
 if previous then previous:Destroy() end
 local gear=Instance.new("Folder")
 gear.Name="LevelGear"
 gear.Parent=model
 local root=model.PrimaryPart
 local pos=root.Position-Vector3.new(0,2.5,0)
 local paint=heroPaint(key)
 heroGear[key](gear,pos,paint,level)
 if level>=20 then
  disc(gear,"LegendRim",pos+Vector3.new(0,.47,0),3.63,.16,paint.Trim)
 end
 local world=CFrame.new(pos)*root.CFrame.Rotation
 local scale=model:GetAttribute("BattleScale") or 1
 for _,part in ipairs(gear:GetDescendants()) do
  if part:IsA("BasePart") then
   part.Size*=scale
   part.CFrame=world*CFrame.new((part.Position-pos)*scale)*part.CFrame.Rotation
   part.CanQuery=false
  end
 end
 model:SetAttribute("HeroLevel",level)
end

V.LobbyCamera={Eye=Vector3.new(0,15,-43),Target=Vector3.new(0,8.5,0),Fov=48}
function V.lobbyScene(parent)
 local scene=Instance.new("Model")
 scene.Name="SkyboundLaunchDeck"
 local midnight=Color3.fromRGB(22,16,62)
 local slate=Color3.fromRGB(51,46,122)
 local steelBlue=Color3.fromRGB(99,99,212)
 local brass=Color3.fromRGB(255,194,46)
 local mint=Color3.fromRGB(27,255,224)
 local sunset=Color3.fromRGB(255,223,105)
 local function block(name,x,y,z,w,h,d,color,glow)
  local p=V.part(scene,name,Vector3.new(w,h,d),Vector3.new(x,y,z),color)
  p.CanQuery=false
  if glow then p.Material=Enum.Material.Neon end
  return p
 end
 local function disk(name,x,y,z,r,h,color,glow)
  local p=disc(scene,name,Vector3.new(x,y,z),r,h,color)
  p.CanQuery=false
  if glow then p.Material=Enum.Material.Neon end
  return p
 end
 -- The cyclorama, sun and skyline keep the same composition across the map roster.
 local zenith=Color3.fromRGB(65,37,188)
 local horizon=Color3.fromRGB(255,141,104)
 local dusk=Color3.fromRGB(235,71,183)
 for i=0,31 do
  local fade=(i/31)^1.5
  local sky=fade<.62 and zenith:Lerp(dusk,fade/.62) or dusk:Lerp(horizon,(fade-.62)/.38)
  block("LobbySky",0,88-i*3.6,120,360,3.62,1,sky,true)
 end
 local sun=V.part(scene,"LobbySun",Vector3.new(.28,27,27),Vector3.new(-36,31,104),sunset,Enum.PartType.Cylinder)
 sun.CFrame=CFrame.new(sun.Position)*CFrame.Angles(0,math.pi/2,0)
 sun.Material=Enum.Material.Neon
 sun.CanQuery=false
 for i=1,27 do
  local x=-113+i*8.4
  local height=5+(i*11%15)
  local z=71+(i%4)*5
  local tint=i%3==0 and steelBlue or slate
  block("LobbySkyline",x,height/2-1,z,6+(i%4),height,6,tint)
  if i%3~=1 then
   block("LobbySkylineCap",x,height-1,z,4.3,.42,4.8,brass)
   for j=1,2 do block("LobbyWindow",x-1.8+j*1.4,height-3,z-3.03,.52,.45,.06,sunset,true) end
  end
 end
 block("Ground",0,-2,14,145,4,177,midnight)
 block("DisplayRoad",0,.06,0,43,.12,87,slate)
 for _,side in ipairs({-1,1}) do
  block("RoadMarker",side*19,.145,0,.41,.05,84,mint,true)
  for i=1,10 do block("RoadMarker",side*(13+i%2*2),.148,34-i*7,.7,.06,2.6,steelBlue) end
  for i=1,5 do
   local z=5+i*9
   block("LobbyRailPost",side*24,1.35,z,.66,2.7,.66,slate)
   block("LobbyRailLight",side*24,2.74,z,.88,.16,.88,mint,true)
  end
  for index=1,8 do
   block("RunwayGuide",side*9,.15,-13+index*5,.21,.05,2,mint,true)
  end
  block("LobbyRail",side*24,2,32,.4,.32,48,steelBlue)
  block("LobbyMast",side*16,7.2,18,.62,14.4,.66,midnight)
  block("LobbyMastCap",side*16,14.5,18,4,.9,1.5,steelBlue)
  for j=-1,1 do block("LobbyFloodlight",side*16+j*1.1,14.5,17.20,.75,.52,.18,sunset,true) end
 end
 local function display(kind,power,speed,ascension,x,y,z,scale,yaw)
  disk("LobbyBase",x,y*.39,z,4.8*scale,y*.78,midnight)
  local trim=disk("LobbyTrim",x,y*.82,z,4.65*scale,y*.16,ascension and brass or mint,true)
  local glow=Instance.new("PointLight",trim)
  glow.Color=ascension and brass or mint
  glow.Brightness=1.55
  glow.Range=16
  disk("LobbyTop",x,y*.94,z,4.4*scale,y*.14,steelBlue)
  local look=kind=="Chill" and "Arctic" or kind=="Boom" and "Surge" or "Classic"
  local model=V.tower(scene,kind,Vector3.zero,1,0,look,ascension)
  if power then V.refreshTower(model,power,speed) end
  local transform=CFrame.new(x,y,z)*CFrame.Angles(0,yaw,0)
  for _,p in ipairs(model:GetDescendants()) do
   if p:IsA("BasePart") then
    local rotation=p.CFrame.Rotation
    local offset=p.Position*scale
    resizePart(p,scale)
    p.CFrame=transform*CFrame.new(offset)*rotation
    p.CanQuery=false
   end
  end
 end
 display("Chill",2,1,nil,9.2,1.2,8,1.45,-.20)
 display("Boom",2,1,nil,-10.2,1.2,9,1.58,.24)
 display("Idol",nil,nil,3,0,1.8,-2,1.94,-.12)
 scene.Parent=parent
 return scene
end
-- Landmark geometry is shared in scale and silhouette with tools/build.py.
function V.mapLandmark(parent,cx,map,feature)
 local kind=feature.Kind or "Wall"; local x,z=cx+(feature.X or 0),feature.Z or 0
 local w,d,h=feature.W or 8,feature.D or 8,feature.H or 8
 local rock=map.Rock; local accent=feature.Color and Color3.fromRGB(table.unpack(feature.Color)) or map.Accent
 local pale=map.PathColor:Lerp(Color3.fromRGB(245,240,215),.4); local dark=rock:Lerp(Color3.fromRGB(23,33,43),.35)
 local function block(name,dx,y,dz,sx,sy,sz,color,angle,shape,tilt,neon)
  local p=V.part(parent,kind..name,Vector3.new(sx,sy,sz),Vector3.new(x+dx,y,z+dz),color or rock,shape)
  p.CFrame=CFrame.new(p.Position)*CFrame.Angles(0,math.rad(angle or 0),0)*CFrame.Angles(0,0,math.rad(tilt or 0))
  if neon then p.Material=Enum.Material.Neon end
  return p
 end
 local function circle(name,y,radius,height,color) return block(name,0,y,0,height,radius*2,radius*2,color,0,Enum.PartType.Cylinder,90) end
 if kind=="Fountain" then
  circle("Plinth",1.1,math.min(w,d)*.5,.7,pale); circle("Basin",1.65,math.min(w,d)*.44,.6,rock)
  circle("Water",2,math.min(w,d)*.35,.12,Color3.fromRGB(83,175,195))
  block("Pedestal",0,2.8,0,w*.2,2,d*.2,pale)
  block("StatueBody",0,h*.58,0,w*.28,h*.31,d*.23,pale)
  block("StatueHead",0,h*.84,0,w*.28,h*.25,d*.28,pale,0,Enum.PartType.Ball)
  for _,sign in ipairs({-1,1}) do block("StatueArm",sign*w*.21,h*.62,0,w*.15,h*.12,d*.15,pale,0,nil,sign*25) end
  block("Dart",w*.33,h*.7,-d*.13,w*.1,h*.36,d*.1,accent,0,nil,-25)
 elseif kind=="Barn" or kind=="Warehouse" then
  local wall=kind=="Barn" and Color3.fromRGB(167,64,53) or accent
  block("Foundation",0,1.2,0,w,.6,d,dark); block("Siding",0,1+h*.39,0,w,h*.74,d,wall)
  for _,sign in ipairs({-1,1}) do
   block("Roof",sign*w*.24,1+h*.84,0,w*.57,h*.09,d*1.12,dark,0,nil,-sign*24)
   block("Corner",sign*w*.46,1+h*.38,-d*.51,w*.06,h*.75,.2,pale)
  end
  block("Door",0,1+h*.22,-d*.513,w*.37,h*.43,.22,dark)
  block("DoorFrame",0,1+h*.45,-d*.53,w*.45,h*.06,.3,pale); block("DoorBrace",0,1+h*.22,-d*.55,w*.035,h*.43,.25,pale)
  if kind=="Barn" then block("LoftWindow",0,1+h*.64,-d*.515,w*.17,h*.17,.25,pale)
  else for _,sign in ipairs({-1,1}) do block("Window",sign*w*.32,1+h*.5,-d*.52,w*.16,h*.2,.25,Color3.fromRGB(138,205,213)) end end
 elseif kind=="Castle" then
  block("CurtainWall",0,1+h*.34,0,w*.86,h*.68,d*.48,pale)
  for _,sign in ipairs({-1,1}) do
   block("Tower",sign*w*.36,1+h*.44,0,w*.29,h*.88,d*.72,rock)
   block("TowerCoping",sign*w*.36,1+h*.9,0,w*.35,h*.1,d*.8,pale)
   for _,dx in ipairs({-1,1}) do for _,dz in ipairs({-1,1}) do block("Battlement",sign*w*.36+dx*w*.11,1+h*.99,dz*d*.27,w*.11,h*.15,d*.2,pale) end end
  end
  for _,dx in ipairs({-.19,0,.19}) do block("WallMerlon",w*dx,1+h*.73,0,w*.1,h*.13,d*.5,pale) end
  block("GateShadow",0,1+h*.23,-d*.25,w*.25,h*.46,.24,dark)
  for _,dx in ipairs({-.08,0,.08}) do block("Portcullis",w*dx,1+h*.23,-d*.27,w*.025,h*.46,.2,accent) end
 elseif kind=="Temple" then
  for layer=0,4 do local t=1-layer*.15; block("PyramidTier",0,1+h*(layer+.5)/6,0,w*t,h/6,d*t,rock:Lerp(pale,layer*.1)) end
  block("Sanctum",0,1+h*.92,0,w*.31,h*.2,d*.31,pale); block("SanctumDoor",0,1+h*.92,-d*.158,w*.14,h*.16,.18,dark)
  for step=0,6 do block("Stair",0,1+step*h*.11,-d*.5+step*d*.048,w*.2,.25,d*.11,pale) end
  block("Roof",0,1+h*1.05,0,w*.4,h*.06,d*.4,accent)
 elseif kind=="Mine" then
  block("RockBase",0,1.1,0,w,.7,d,rock)
  local clusters={{-.24,.16,.73,-9,{255,99,142}},{.23,.15,.82,8,{238,56,115}},{-.2,-.2,.67,-6,{255,139,178}},{.22,-.17,.76,7,{255,72,126}},{0,0,1,0,{255,83,145}}}
  for _,q in ipairs(clusters) do
   local dx,dz,scale,lean=q[1],q[2],q[3],q[4]; local color=Color3.fromRGB(table.unpack(q[5]))
   local width=math.min(w,d)*(scale==1 and .22 or .18); local height=h*scale
   block("CrystalSpire",dx*w,1.35+height*.45,dz*d,width,height*.9,width,color,45,nil,lean,true)
   block("CrystalTip",dx*w,1.35+height*.94,dz*d,width*.72,width*.72,width*.72,color:Lerp(Color3.fromRGB(255,207,225),.35),45,nil,45+lean,true)
   block("CrystalFacet",dx*w-width*.2,1.35+height*.5,dz*d-width*.29,width*.22,height*.68,.1,color:Lerp(Color3.fromRGB(255,226,239),.6),45,nil,lean,true)
  end
 elseif kind=="Wall" then
  block("Footing",0,1.1,0,w,.5,d,pale)
  for layer=0,2 do
   block("Masonry",0,1+h*(layer+.5)/3,0,w,h/3-.1,d,rock)
   for _,dx in ipairs({-.32,0,.32}) do block("Mortar",w*dx,1+h*(layer+.5)/3,-d*.505,.08,h/3,.06,pale) end
  end
  block("Coping",0,1+h,0,w*1.03,.3,d*1.06,accent)
 elseif kind=="Ice" then
  block("SnowFoot",0,1.1,0,w,.7,d,Color3.fromRGB(229,242,246),0,Enum.PartType.Ball)
  for _,q in ipairs({{-.25,0,.7},{.1,-.15,1},{.3,.2,.6}}) do block("Crystal",w*q[1],1+h*q[3]*.5,d*q[2],w*.24,h*q[3],d*.24,accent,45,nil,q[1]*35) end
 elseif kind=="Log" then
  local path=map.Path or {{0,0},{0,1}}
  local yaw=math.atan2(path[2][1]-path[1][1],path[2][2]-path[1][2]); local angle=math.deg(yaw)
  local function wood(name,dx,y,dz,sx,sy,sz,color,turn,shape,tilt)
   return block(name,dx*math.cos(yaw)+dz*math.sin(yaw),y,-dx*math.sin(yaw)+dz*math.cos(yaw),sx,sy,sz,color,angle+(turn or 0),shape,tilt)
  end
  for n=0,11 do
   local theta=n*math.pi/6
   wood("Bark",math.cos(theta)*w*.27,1+h*.46+math.sin(theta)*h*.32,0,w*.18,h*.18,d*.64,Color3.fromRGB(120,78,45),0,nil,math.deg(theta)+90)
   wood("CutRim",math.cos(theta)*w*.27,1+h*.46+math.sin(theta)*h*.32,-d*.33,w*.19,h*.19,.18,Color3.fromRGB(194,146,84),0,nil,math.deg(theta)+90)
  end
  wood("HollowMouth",0,1+h*.46,-d*.325,.15,h*.57,w*.46,Color3.fromRGB(38,31,25),90,Enum.PartType.Cylinder)
  wood("Branch",w*.12,1+h*.83,d*.13,w*.17,h*.4,d*.15,Color3.fromRGB(120,78,45),0,nil,-22)
 elseif kind=="Tree" then
  block("Trunk",0,1+h*.3,0,w*.16,h*.6,d*.16,Color3.fromRGB(126,86,60))
  for _,q in ipairs({{0,0,.72,1},{-.23,.05,.6,.7},{.23,-.1,.8,.7}}) do block("Canopy",q[1]*w,1+h*q[3],q[2]*d,w*q[4],h*.45*q[4],d*q[4],accent,0,Enum.PartType.Ball) end
 elseif kind=="Hourglass" then
  for _,y in ipairs({1.2,1+h*.95}) do circle("Rim",y,math.min(w,d)*.45,.6,dark) end
  for _,sign in ipairs({-1,1}) do block("Upright",sign*w*.34,1+h*.5,0,w*.09,h*.9,d*.09,pale) end
  block("UpperBulb",0,1+h*.72,0,w*.56,h*.37,d*.56,Color3.fromRGB(185,222,223),0,Enum.PartType.Ball)
  block("LowerBulb",0,1+h*.28,0,w*.56,h*.37,d*.56,Color3.fromRGB(185,222,223),0,Enum.PartType.Ball)
  block("Sand",0,1+h*.22,0,w*.37,h*.22,d*.37,accent,0,Enum.PartType.Ball)
  block("FallingSand",0,1+h*.5,0,w*.05,h*.35,d*.05,accent)
 elseif kind=="Fossil" then
  local bone=Color3.fromRGB(235,226,192)
  block("Spine",0,1+h*.3,.01*d,w*.07,h*.18,d*.7,bone)
  for n=0,6 do
   local zz=-d*.25+n*d*.085
   block("Vertebra",0,1+h*.33,zz,w*.13,h*.25,d*.045,bone,0,Enum.PartType.Ball)
   for _,sign in ipairs({-1,1}) do
    block("Rib",sign*w*.22,1+h*.28,zz,w*.48,h*.15,d*.035,bone,sign*25)
    block("RibTip",sign*w*.42,1+h*.28,zz-sign*d*.05,w*.09,h*.2,d*.07,bone,0,Enum.PartType.Ball)
   end
  end
  block("Skull",0,1+h*.47,-d*.4,w*.35,h*.62,d*.23,bone,0,Enum.PartType.Ball)
  block("Jaw",0,1+h*.2,-d*.42,w*.3,h*.12,d*.25,bone)
  for _,sign in ipairs({-1,1}) do
   block("EyeSocket",sign*w*.1,1+h*.65,-d*.43,w*.08,h*.08,d*.07,dark,0,Enum.PartType.Ball)
   block("Tooth",sign*w*.1,1+h*.31,-d*.5,w*.035,h*.18,d*.035,bone)
  end
  for n=0,2 do block("Tail",0,1+h*.3,d*(.36+n*.04),w*(.1-n*.025),h*.16,d*.045,bone) end
 elseif kind=="Basalt" then
  local base=h<=.5 and .3 or 1
  for _,q in ipairs({{-.25,-.2,.7},{.2,-.16,1},{0,.25,.8}}) do for _,angle in ipairs({0,60,120}) do
   block("HexColumn",q[1]*w,base+h*q[3]*.5,q[2]*d,w*.42,h*q[3],d*.24,rock,angle)
   block("HexCap",q[1]*w,base+h*q[3],q[2]*d,w*.43,.25,d*.25,accent,angle)
  end end
 else block("Cover",0,1+h/2,0,w,h,d,rock) end
end
function V.mapPreview(parent,key)
 local map=C.Maps[key]; local model=Instance.new("Model"); model.Name=key.."Preview"
 if map.PreviewParts then
  local shapes={[0]=Enum.PartType.Ball,[2]=Enum.PartType.Cylinder}
  for _,spec in ipairs(map.PreviewParts) do
   local name,pos,size,color,yaw,shape,material,tilt,alpha=table.unpack(spec)
   local part=V.part(model,name,Vector3.new(table.unpack(size)),Vector3.new(table.unpack(pos)),Color3.fromRGB(table.unpack(color)),shapes[shape])
   if yaw~=0 or tilt~=0 then
    part.CFrame=CFrame.new(part.Position)*CFrame.Angles(0,math.rad(yaw),0)*CFrame.Angles(0,0,math.rad(tilt))
   end
   if material==288 then part.Material=Enum.Material.Neon end
   part.Transparency=alpha
  end
  model.Parent=parent
  return model
 end
 for side,cx in ipairs(C.Centers) do
  local grass=side==1 and map.Ground or map.GroundAlt
  V.part(model,"Island",Vector3.new(C.Arena.Width,6,C.Arena.Depth+4),Vector3.new(cx,-3,2),map.Rock)
  V.part(model,"Shore",Vector3.new(C.Arena.Width-1,1.3,C.Arena.Depth+2),Vector3.new(cx,-.4,2),grass:Lerp(Color3.fromRGB(250,246,218),.32))
  V.part(model,"Turf",Vector3.new(C.Arena.Width-4,1,C.Arena.Depth),Vector3.new(cx,.4,2),grass)
  local function route(path,prefix)
   local isSend=prefix~=""
   local color=isSend and map.PathColor:Lerp(map.Rock,.43) or map.PathColor
   for i=1,#path-1 do
    local a,b=path[i],path[i+1]; local dx,dz=b[1]-a[1],b[2]-a[2]; local angle=math.atan2(dx,dz)
    local y=isSend and 1.05 or 1.09; local pos=Vector3.new(cx+(a[1]+b[1])/2,y,(a[2]+b[2])/2)
    local shoulder=V.part(model,prefix.."PathShoulder",Vector3.new(9.2,.3,math.sqrt(dx*dx+dz*dz)+8.8),pos-Vector3.new(0,.19,0),color:Lerp(map.Rock,.22))
    shoulder.CFrame*=CFrame.Angles(0,angle,0)
    local p=V.part(model,prefix.."Path",Vector3.new(7,.18,math.sqrt(dx*dx+dz*dz)+7),pos,color)
    p.CFrame*=CFrame.Angles(0,angle,0)
   end
  end
  for _,spec in ipairs({{"SendPath","Send"},{"BossSendPath","BossSend"}}) do
   if map[spec[1]] then route(map[spec[1]],spec[2]) end
  end
  route(map.Path,"")
  for _,area in ipairs(map.Water or {}) do
   disc(model,"PondBank",Vector3.new(cx+area[1],1,area[2]),area[3]+.5,.45,map.Rock:Lerp(Color3.fromRGB(245,240,219),.45))
   disc(model,"ReflectingPool",Vector3.new(cx+area[1],1.3,area[2]),area[3],.15,Color3.fromRGB(106,183,197))
  end
  for _,area in ipairs(map.WaterRects or {}) do
   V.part(model,"RectPondBank",Vector3.new(area.W+1,.45,area.D+1),Vector3.new(cx+area.X,1,area.Z),map.Rock:Lerp(Color3.fromRGB(245,240,219),.45))
   V.part(model,"RectPool",Vector3.new(area.W,.15,area.D),Vector3.new(cx+area.X,1.3,area.Z),Color3.fromRGB(106,183,197))
  end
  for _,ob in ipairs(map.Obstacles or {}) do V.mapLandmark(model,cx,map,ob) end
  for _,feature in ipairs(map.Landmarks or {}) do V.mapLandmark(model,cx,map,feature) end
 end
 model.Parent=parent; return model
end
function V.balloon(parent,tier,pos,flags)
 flags=flags or {}
 local d=C.Balloons[tier]; local m=Instance.new("Model"); m.Name=d.Name
 local camo=flags.Camo or d.InnateCamo or d.Camo
 if d.Boss then
  local scale=d.Size or 1
  local dart=d.Name=="DDT"
  local body=V.part(m,"Body",(dart and Vector3.new(4,4.3,12.8) or Vector3.new(5.4,5.4,11))*scale,pos,d.Color,Enum.PartType.Ball)
  for _,z in ipairs({-3.2,3.2}) do V.part(m,"ArmorBelt",(dart and Vector3.new(4.1,4.4,.7) or Vector3.new(5.5,5.5,.55))*scale,pos+Vector3.new(0,0,z*scale),dart and Color3.fromRGB(94,108,117) or cream,Enum.PartType.Ball) end
  for _,x in ipairs({-1,1}) do V.part(m,"Fin",(dart and Vector3.new(1.7,.35,4.8) or Vector3.new(2.6,.4,4))*scale,pos+Vector3.new(x*(dart and 2.4 or 3.2)*scale,-.7*scale,2.7*scale),navy) end
  V.part(m,"Gondola",Vector3.new(2,1.3,4)*scale,pos+Vector3.new(0,(dart and -2.3 or -2.8)*scale,0),navy)
  if camo then body.Transparency=dart and .16 or .3; V.part(m,"CamoStripe",(dart and Vector3.new(4.1,.6,5.5) or Vector3.new(5.6,.7,4))*scale,pos+Vector3.new(0,.3*scale,0),Color3.fromRGB(76,113,83)) end
  if dart then
   V.part(m,"NoseArmor",Vector3.new(2.9,3.3,4.3)*scale,pos+Vector3.new(0,0,-4.5*scale),Color3.fromRGB(35,44,51),Enum.PartType.Ball)
   V.part(m,"Scanner",Vector3.new(2.1,.25,.25)*scale,pos+Vector3.new(0,.4*scale,-6.55*scale),Color3.fromRGB(129,224,167)).Material=Enum.Material.Neon
   V.part(m,"TailRudder",Vector3.new(.35,3,3.4)*scale,pos+Vector3.new(0,1.2*scale,4.5*scale),Color3.fromRGB(62,77,88))
  end
  if flags.Fortified then for _,x in ipairs(dart and {-2.05,2.05} or {-2.7,2.7}) do V.part(m,"FortifiedPlate",Vector3.new(.4,3,7)*scale,pos+Vector3.new(x*scale,0,0),Color3.fromRGB(137,149,163)) end end
  if flags.Regen then V.part(m,"RegenBadge",Vector3.new(.6,1.6,.2)*scale,pos+Vector3.new(0,3*scale,0),Color3.fromRGB(103,230,142)).Material=Enum.Material.Neon end
  m.PrimaryPart=body; m.Parent=parent; return m
 end
 local scale=tier==7 and 2.2 or (tier==6 and 1.3 or 1)
 local body=V.part(m,"Body",Vector3.new(2.3,2.9,2.3)*scale,pos,d.Color,Enum.PartType.Ball)
 body.Material=Enum.Material.SmoothPlastic
 if d.Name=="Zebra" then
  for _,y in ipairs({-.85,0,.85}) do
   local width=2.35*math.sqrt(1-(y/1.5)^2)
   V.part(m,"ZebraBand",Vector3.new(width,.42,width)*scale,pos+Vector3.new(0,y*scale,0),Color3.fromRGB(37,43,49),Enum.PartType.Ball)
  end
 elseif d.Name=="Rainbow" then
  local colors={Color3.fromRGB(244,87,102),Color3.fromRGB(247,158,73),Color3.fromRGB(255,213,79),Color3.fromRGB(93,211,137),Color3.fromRGB(69,164,231),Color3.fromRGB(116,119,231),Color3.fromRGB(196,114,221)}
  for i,color in ipairs(colors) do
   local y=1.17-(i-1)*.39; local width=2.35*math.sqrt(1-(y/1.55)^2)
   V.part(m,"RainbowBand",Vector3.new(width,.49,width)*scale,pos+Vector3.new(0,y*scale,0),color,Enum.PartType.Ball)
  end
 end
 if camo then
  body.Transparency=.36
  for i=1,3 do
   local patch=V.part(m,"CamoPatch",Vector3.new(.9,.5,.16)*scale,pos+Vector3.new((i%2==0 and .5 or -.4)*scale,(i-2)*.65*scale,-1.05*scale),Color3.fromRGB(84,115,89))
   patch.CFrame*=CFrame.Angles(0,0,i*.35); patch.Transparency=.15
  end
 end
 if flags.Fortified then
  for _,x in ipairs({-1.15,1.15}) do V.part(m,"ArmorPlate",Vector3.new(.35,1.8,1.3)*scale,pos+Vector3.new(x*scale,0,0),Color3.fromRGB(133,153,166)) end
  V.part(m,"ArmorBand",Vector3.new(2.3,.48,.35)*scale,pos+Vector3.new(0,-.15*scale,-1.1*scale),Color3.fromRGB(241,187,99))
 end
 if flags.Regen then
  local green=Color3.fromRGB(102,229,139)
  V.part(m,"RegenVertical",Vector3.new(.28,.85,.22),pos+Vector3.new(0,1.9*scale,-.2),green).Material=Enum.Material.Neon
  V.part(m,"RegenHorizontal",Vector3.new(.85,.28,.22),pos+Vector3.new(0,1.9*scale,-.2),green).Material=Enum.Material.Neon
 end
 V.part(m,"Knot",Vector3.new(.55,.6,.55)*scale,pos+Vector3.new(0,-1.5*scale,0),d.Color)
 V.part(m,"String",Vector3.new(.07,1.5,.07),pos+Vector3.new(0,-2.5*scale,0),Color3.fromRGB(230,232,239))
 local shine=V.part(m,"Shine",Vector3.new(.6,.85,.12)*scale,pos+Vector3.new(-.6*scale,.65*scale,-.94*scale),Color3.fromRGB(255,255,255),Enum.PartType.Ball)
 shine.Transparency=.28
 m.PrimaryPart=body; m.Parent=parent; return m
end
-- Cosmetic factories only. The caller owns movement, lifetime and impact timing.
-- PrimaryPart is exactly pos; every shot faces -Z so CFrame.lookAt follows flight.
local function effectModel(parent,name,pos,kind,attribute)
 local model=Instance.new("Model"); model.Name=name; model:SetAttribute(attribute,name); model:SetAttribute("Kind",kind)
 local pivot=V.part(model,"EffectRoot",Vector3.new(.1,.1,.1),pos,navy); pivot.Transparency=1
 model.PrimaryPart=pivot; model.Parent=parent; return model
end
local function finishEffect(model)
 for _,part in ipairs(model:GetDescendants()) do if part:IsA("BasePart") then part.CanQuery=false end end
 return model
end
function V.projectile(parent,kind,pos,power,ascension)
 power=math.clamp(tonumber(power) or 0,0,3)
 local name=kind=="Bolt" and (power>=2 and "SpikeBall" or "Dart") or ({Boom="Shell",Chill="FrostShot",Sniper="RailRound",Skywing="RailRound",Tide="Harpoon",Venom="VenomGlob",Idol="SolarOrb",Hero="SolarOrb",Tesla="ArcBolt",Blaster="PulseOrb",Farm="Coin"})[kind] or "Dart"
 local color=C.Towers[kind] and C.Towers[kind].Color or Color3.fromRGB(255,184,68)
 local model=effectModel(parent,name,pos,kind,"ProjectileKind")
 local function p(label,size,offset,c,shape) return V.part(model,label,size,pos+offset,c or color,shape) end
 if name=="SpikeBall" then
  spikedBall(model,pos,power>=3 and 1.02 or .82,navy)
  for _,sign in ipairs({-1,1}) do p("IronRivet",Vector3.new(.25,.25,.18),Vector3.new(sign*.38,.25,-.72),color,Enum.PartType.Ball) end
 elseif name=="Dart" or name=="RailRound" then
  local length=name=="RailRound" and 2.7 or 1.75
  p("DartShaft",Vector3.new(.16,.16,length),Vector3.new(0,0,.12),cream)
  p("DartHead",Vector3.new(.34,.34,.56),Vector3.new(0,0,-length/2),navy,Enum.PartType.Ball)
  p("DartTail",Vector3.new(.65,.1,.55),Vector3.new(0,0,length/2-.1),color)
  p("DartFin",Vector3.new(.1,.65,.55),Vector3.new(0,0,length/2-.1),color)
  if name=="RailRound" then p("TracerCore",Vector3.new(.2,.2,1.65),Vector3.new(0,0,.85),color).Material=Enum.Material.Neon end
 elseif name=="Shell" then
  tube(model,"ShellCasing",pos,.85,.5,color).Material=Enum.Material.Metal
  p("ShellNose",Vector3.new(.92,.92,1.05),Vector3.new(0,0,-.55),navy,Enum.PartType.Ball)
  tube(model,"ShellBand",pos+Vector3.new(0,0,.25),.15,.54,cream)
  p("ShellPrimer",Vector3.new(.3,.3,.12),Vector3.new(0,0,.5),cream,Enum.PartType.Ball)
 elseif name=="FrostShot" then
  local size=1.05+power*.16
  p("Snowball",Vector3.one*size,Vector3.zero,iceWhite,Enum.PartType.Ball)
  local crystal=p("IceShell",Vector3.new(size*.7,size*.7,size*.7),Vector3.zero,color)
  crystal.CFrame*=CFrame.Angles(.55,math.pi/4,.4); crystal.Material=Enum.Material.Glass; crystal.Transparency=.22
  for _,offset in ipairs({Vector3.new(.65,.2,.25),Vector3.new(-.5,.45,.4),Vector3.new(.2,-.6,.5)}) do
   local shard=p("FrostShard",Vector3.new(.22,.4,.6),offset*size,iceWhite)
   shard.CFrame*=CFrame.Angles(.3,.4,.5)
  end
  p("FrostTail",Vector3.new(.5,.5,1.1),Vector3.new(0,0,.75),color,Enum.PartType.Ball).Transparency=.42
 elseif name=="Harpoon" then
  p("HarpoonShaft",Vector3.new(.2,.2,2.9),Vector3.new(0,0,.25),cream)
  local tip=p("HarpoonHead",Vector3.new(.7,.2,.8),Vector3.new(0,0,-1.45),steel); tip.CFrame*=CFrame.Angles(0,math.pi/4,0)
  for _,sign in ipairs({-1,1}) do local barb=p("HarpoonBarb",Vector3.new(.18,.18,.85),Vector3.new(sign*.3,0,-1.05),color); barb.CFrame*=CFrame.Angles(0,sign*.55,0) end
  p("HarpoonFletch",Vector3.new(.7,.12,.6),Vector3.new(0,0,1.5),color)
 elseif name=="VenomGlob" then
  p("VenomCore",Vector3.new(1.1,1.1,1.45),Vector3.zero,color,Enum.PartType.Ball).Material=Enum.Material.Neon
  p("VenomBubble",Vector3.new(.4,.4,.4),Vector3.new(-.36,.32,-.35),cream,Enum.PartType.Ball).Transparency=.2
  for _,offset in ipairs({Vector3.new(.38,-.25,.65),Vector3.new(-.22,.33,1)}) do p("VenomDroplet",Vector3.new(.33,.33,.55),offset,color,Enum.PartType.Ball) end
 elseif name=="Coin" then
  local coin=tube(model,"FarmCoin",pos,.2,.65,Color3.fromRGB(255,208,72)); coin.CFrame=CFrame.new(pos)*CFrame.Angles(0,0,math.pi/2)
  p("CoinStamp",Vector3.new(.5,.12,.5),Vector3.new(0,.16,0),cream)
 else
  local radius=(name=="SolarOrb" and .66 or .46)+math.min(3,ascension or 0)*.12
  p(name=="SolarOrb" and "SolarCore" or "EnergyCore",Vector3.one*radius*2,Vector3.zero,cream,Enum.PartType.Ball).Material=Enum.Material.Neon
  for i=1,6 do
   local angle=i*math.pi/3
   local ray=p("OrbRay",Vector3.new(.2,.6,.2),Vector3.new(math.sin(angle)*radius,math.cos(angle)*radius,0),color)
   ray.CFrame*=CFrame.Angles(0,0,-angle); ray.Material=Enum.Material.Neon
  end
  p("OrbTail",Vector3.new(radius,radius,1.5),Vector3.new(0,0,.8),color,Enum.PartType.Ball).Transparency=.35
 end
 return finishEffect(model)
end
function V.impact(parent,kind,pos,power,radius)
 power=math.clamp(tonumber(power) or 0,0,3)
 local name=({Chill="FrostBurst",Boom="ShellBurst",Bolt=power>=2 and "SpikeBurst" or "DartHit",Sniper="RailHit",Skywing="RailHit",Tide="HarpoonHit",Venom="VenomSplash",Idol="SolarBurst",Hero="SolarBurst",Tesla="ArcBurst",Blaster="PulseWave",Farm="CoinSpark",Ascend="AscendWave"})[kind] or "PopBurst"
 local model=effectModel(parent,name,pos,kind,"ImpactKind")
 local color=C.Towers[kind] and C.Towers[kind].Color or Color3.fromRGB(255,184,68)
 local radial=kind=="Blaster" or kind=="Ascend"
 local extent=math.clamp(tonumber(radius) or 1.5,1,radial and 32 or 6)
 local core=V.part(model,"ImpactCore",Vector3.one*(kind=="Boom" and 1.6 or .7),pos,kind=="Chill" and iceWhite or cream,Enum.PartType.Ball); core.Material=Enum.Material.Neon; core.Transparency=.15
 V.ring(model,"ImpactRing",pos,extent,color)
 if radial then for _,part in ipairs(model:GetChildren()) do if part.Name=="ImpactRing" then part.Transparency=.58; part.Size=Vector3.new(.18,.1,extent*.48) end end end
 local count=kind=="Chill" and 8 or 6
 for i=1,count do
  local angle=i*math.pi*2/count
  local direction=Vector3.new(math.sin(angle),.25+(i%3)*.2,math.cos(angle))
  local shard=V.part(model,kind=="Chill" and "IceBurstShard" or "ImpactSpark",Vector3.new(.18,kind=="Chill" and .65 or .24,.85),pos+direction*(extent*.65),i%2==0 and color or cream)
  shard.CFrame*=CFrame.Angles(-.35,angle,-.25); shard.Material=kind=="Chill" and Enum.Material.Glass or Enum.Material.Neon
  shard.Transparency=.12
 end
 return finishEffect(model)
end

-- Original pass reward models. Currency uses minted stacks and crystal clusters.
function V.reward(parent,reward,pos)
 local kind=reward and reward.Kind or "Coins"
 if kind=="Hero" then
  local model=V.hero(parent,"Orbit",pos)
  model.Name="PassReward_Hero"; model:SetAttribute("RewardKind","Hero"); model:SetAttribute("HeroKey","Orbit")
  return finishEffect(model)
 end
 local model=effectModel(parent,"PassReward_"..kind,pos,kind,"RewardKind")
 model:SetAttribute("RewardKind",kind); model:SetAttribute("Amount",reward and reward.Amount or 0)
 local gold=Color3.fromRGB(255,205,58)
 local edge=Color3.fromRGB(177,115,34)
 local face=Color3.fromRGB(255,225,99)
 if kind=="Coins" then
  local function coin(x,y,z,radius)
   disc(model,"CoinEdge",pos+Vector3.new(x,y,z),radius,.32,edge).Material=Enum.Material.Metal
   disc(model,"CoinRim",pos+Vector3.new(x,y+.11,z),radius*.96,.2,gold).Material=Enum.Material.Metal
   disc(model,"CoinFace",pos+Vector3.new(x,y+.22,z),radius*.78,.06,face).Material=Enum.Material.Metal
   local mark=V.part(model,"CoinMark",Vector3.new(radius*.68,.08,radius*.68),pos+Vector3.new(x,y+.28,z),gold)
   mark.CFrame*=CFrame.Angles(0,math.pi/4,0)
  end
  for i=1,4 do coin(-1.4,.25+(i-1)*.38,.35,1.25) end
  for i=1,6 do coin(1.35,.25+(i-1)*.38,.8,1.3) end
  coin(.1,.25,-1.4,1.25)
  local center=pos+Vector3.new(-.2,2.2,-1.3)
  tube(model,"ShowcaseCoinEdge",center,.42,1.65,edge).Material=Enum.Material.Metal
  tube(model,"ShowcaseCoinRim",center+Vector3.new(0,0,-.18),.16,1.6,gold).Material=Enum.Material.Metal
  tube(model,"ShowcaseCoinFace",center+Vector3.new(0,0,-.28),.12,1.35,face).Material=Enum.Material.Metal
  local mark=V.part(model,"ShowcaseCoinMark",Vector3.new(1,1,.12),center+Vector3.new(0,0,-.38),gold)
  mark.CFrame=CFrame.new(mark.Position)*CFrame.Angles(0,0,math.pi/4)
  for i=1,6 do
   local angle=i*math.pi/3
   local mint=V.part(model,"MintRivet",Vector3.new(.17,.17,.1),center+Vector3.new(math.sin(angle)*1.13,math.cos(angle)*1.13,-.37),gold,Enum.PartType.Ball)
   mint.Material=Enum.Material.Metal
  end
 else
  local colors={Color3.fromRGB(85,228,245),Color3.fromRGB(119,175,255),Color3.fromRGB(174,250,255)}
  local gems={{-1.45,1.35,.45,1.5,-.17},{1.4,1.55,.8,1.4,.16},{.05,2.35,.1,1.95,0},{-.1,.85,-1.3,1.2,.12}}
  for index,g in ipairs(gems) do
   local center=pos+Vector3.new(g[1],g[2],g[3]); local size=g[4]
   local angle=math.pi/4+g[5]
   local crystal=V.part(model,"GemCrystal",Vector3.new(size,size,size*.64),center,colors[(index-1)%#colors+1])
   crystal.CFrame*=CFrame.Angles(0,.15,angle); crystal.Material=Enum.Material.Glass; crystal.Transparency=.05
   local facet=V.part(model,"GemFace",Vector3.new(size*.72,size*.72,.15),center+Vector3.new(-.05,.05,-size*.36),colors[index%#colors+1])
   facet.CFrame*=CFrame.Angles(0,.15,angle); facet.Material=Enum.Material.Glass; facet.Transparency=.04
   local highlight=V.part(model,"GemFacet",Vector3.new(size*.52,.08,.06),center+Vector3.new(-size*.22,size*.36,-size*.44),iceWhite)
   highlight.CFrame*=CFrame.Angles(0,.15,angle); highlight.Transparency=.1
  end
 end
 return finishEffect(model)
end

-- Fixed-content shop packs: the container silhouette indicates pack size.
function V.currencyPack(parent,key,pos)
 local fallback={CoinsPocket={Currency="Coins",Amount=500},CoinsCrate={Currency="Coins",Amount=2000},CoinsVault={Currency="Coins",Amount=7500},GemsPouch={Currency="Gems",Amount=50},GemsCrate={Currency="Gems",Amount=200},GemsVault={Currency="Gems",Amount=750}}
 local pack=(C.CurrencyPacks and C.CurrencyPacks[key]) or fallback[key]
 if not pack then return nil end
 local currency=pack.Currency or pack.Kind or fallback[key].Currency
 local tier=key:find("Vault") and 3 or (key:find("Crate") and 2 or 1)
 local model=effectModel(parent,"ShopPack_"..key,pos,key,"CurrencyPackKey")
 model:SetAttribute("CurrencyPackKey",key); model:SetAttribute("Currency",currency); model:SetAttribute("Amount",pack.Amount); model:SetAttribute("Tier",tier)
 local gem=currency=="Gems"
 local accent=gem and Color3.fromRGB(90,218,245) or Color3.fromRGB(255,205,58)
 local pale=gem and Color3.fromRGB(187,246,255) or Color3.fromRGB(255,231,122)
 local dark=gem and Color3.fromRGB(59,69,112) or Color3.fromRGB(103,68,42)
 local metal=Color3.fromRGB(79,104,123)
 local function block(name,size,offset,color,shape)
  return V.part(model,name,size,pos+offset,color or accent,shape)
 end
 local function coin(x,y,z,radius)
  disc(model,"PackCoinEdge",pos+Vector3.new(x,y,z),radius,.23,Color3.fromRGB(182,122,31)).Material=Enum.Material.Metal
  disc(model,"PackCoinRim",pos+Vector3.new(x,y+.1,z),radius*.95,.13,accent).Material=Enum.Material.Metal
  disc(model,"PackCoinFace",pos+Vector3.new(x,y+.18,z),radius*.74,.06,pale).Material=Enum.Material.Metal
 end
 local function crystal(x,y,z,size,tilt)
  local center=Vector3.new(x,y,z)
  local p=block("PackGem",Vector3.new(size,size,size*.6),center,accent)
  p.CFrame*=CFrame.Angles(.03,.15,math.pi/4+(tilt or 0)); p.Material=Enum.Material.Glass; p.Transparency=.05
  local face=block("PackGemFacet",Vector3.new(size*.68,size*.68,.13),center+Vector3.new(-.03,.03,-size*.34),pale)
  face.CFrame*=CFrame.Angles(.03,.15,math.pi/4+(tilt or 0)); face.Material=Enum.Material.Glass; face.Transparency=.06
 end
 local function fill(x,y,z,level)
  if gem then
   crystal(x,y+.4,z,1+level*.12,-.15)
   crystal(x+1.05,y+.65,z+.35,.95+level*.1,.12)
   crystal(x-.8,y+.6,z+.55,.85+level*.08,0)
  else
   for n=1,2+level do coin(x-.65,y+(n-1)*.27,z,.72); coin(x+.65,y+(n-1)*.27,z+.35,.78) end
  end
 end
 if tier==1 then
  local body=block("CurrencyBag",Vector3.new(3.3,2.8,2.6),Vector3.new(0,1.55,0),dark,Enum.PartType.Ball); body.Material=Enum.Material.Fabric
  disc(model,"BagNeck",pos+Vector3.new(0,2.7,0),.9,.65,dark)
  disc(model,"BagCinch",pos+Vector3.new(0,2.62,0),.98,.21,accent)
  for _,sign in ipairs({-1,1}) do
   local tie=block("BagTie",Vector3.new(.24,.95,.24),Vector3.new(sign*.55,2.55,-.8),pale)
   tie.CFrame*=CFrame.Angles(0,0,-sign*.6)
  end
  if gem then
   crystal(0,1.6,-1.31,1.13,0)
   crystal(-.35,3.15,.15,.9,-.12); crystal(.4,3.35,.25,1.1,.15)
  else
   tube(model,"BagCoinEmblem",pos+Vector3.new(0,1.6,-1.3),.19,.75,accent)
   tube(model,"BagCoinFace",pos+Vector3.new(0,1.6,-1.42),.08,.56,pale)
   local seal=block("BagMintMark",Vector3.new(.36,.36,.12),Vector3.new(0,1.6,-1.5),accent); seal.CFrame*=CFrame.Angles(0,0,math.pi/4)
   for n=1,3 do coin(0,2.95+(n-1)*.24,0,.7) end
  end
 elseif tier==2 then
  block("TreasureCrate",Vector3.new(4.7,2.4,3.7),Vector3.new(0,1.45,0),dark)
  for _,sign in ipairs({-1,1}) do
   block("CrateStrap",Vector3.new(.38,2.65,3.92),Vector3.new(sign*1.55,1.5,0),metal)
   for _,front in ipairs({-1,1}) do block("CrateCorner",Vector3.new(.42,2.7,.42),Vector3.new(sign*2.25,1.5,front*1.73),accent) end
  end
  for row=0,2 do block("CratePlank",Vector3.new(4.15,.07,.08),Vector3.new(0,.75+row*.62,-1.89),metal) end
  local lid=block("CrateLid",Vector3.new(4.7,.42,2.3),Vector3.new(0,3.5,1.5),dark); lid.CFrame*=CFrame.Angles(-.65,0,0)
  block("CrateLatch",Vector3.new(.7,.8,.22),Vector3.new(0,1.6,-2.03),accent)
  fill(-.3,2.75,-.3,1)
  if gem then crystal(.9,.7,-2.5,.8,.2) else coin(1.4,.35,-2.4,.7); coin(1.4,.6,-2.4,.7) end
 else
  block("TreasureVault",Vector3.new(5.6,4.5,3.5),Vector3.new(0,2.4,.4),navy)
  block("VaultDoor",Vector3.new(4.75,3.75,.35),Vector3.new(0,2.45,-1.54),metal)
  for _,sign in ipairs({-1,1}) do
   block("VaultBrace",Vector3.new(.4,4.6,3.7),Vector3.new(sign*2.45,2.4,.4),accent)
   block("VaultHinge",Vector3.new(.6,.85,.55),Vector3.new(2.18,2.4+sign*1.25,-1.77),navy)
   block("VaultFoot",Vector3.new(1.1,.45,3.9),Vector3.new(sign*1.8,.18,.4),metal)
  end
  tube(model,"VaultWheelBase",pos+Vector3.new(0,2.35,-1.85),.35,1.12,navy)
  tube(model,"VaultWheel",pos+Vector3.new(0,2.35,-2.08),.24,.86,accent)
  tube(model,"VaultWheelHub",pos+Vector3.new(0,2.35,-2.26),.24,.32,pale)
  for i=1,3 do local spoke=block("VaultWheelSpoke",Vector3.new(.17,1.6,.14),Vector3.new(0,2.35,-2.27),pale); spoke.CFrame*=CFrame.Angles(0,0,i*math.pi/3) end
  fill(-.4,4.85,.5,2)
  fill(-1.3,.35,-2.45,gem and 1 or 2)
  if gem then crystal(2.65,.7,-1.7,1.1,-.18) else for n=1,4 do coin(2.7,.25+(n-1)*.26,-1.4,.72) end end
 end
 return finishEffect(model)
end

return V

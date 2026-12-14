local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local RunService=game:GetService("RunService")
local TweenService=game:GetService("TweenService")
local Debris=game:GetService("Debris")
local GuiService=game:GetService("GuiService")
local StarterGui=game:GetService("StarterGui")
local player=Players.LocalPlayer
local root=RS:WaitForChild("BalloonRivals")
local C=require(root.Config)
local V=require(root.Visuals)
local remote=root.Action
local camera=workspace.CurrentCamera
pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack,false); StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList,false); StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health,false); StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat,false) end)
-- Night circuit. Saturated edges identify actions against the dark glass.
local palette={BG=Color3.fromRGB(8,12,29),Panel=Color3.fromRGB(18,24,50),Card=Color3.fromRGB(45,58,100),
 Line=Color3.fromRGB(5,8,22),White=Color3.fromRGB(249,252,255),Muted=Color3.fromRGB(182,201,239),
 Green=Color3.fromRGB(151,255,60),Blue=Color3.fromRGB(50,227,255),Gold=Color3.fromRGB(255,211,55),Red=Color3.fromRGB(255,106,128)}
local paper=Color3.fromRGB(8,12,32)
local displayFont=Font.new("rbxasset://fonts/families/SourceSansPro.json",Enum.FontWeight.Heavy,Enum.FontStyle.Italic)
local function ink(color) return color or palette.White end
local function contrast(color) return color.R*.2126+color.G*.7152+color.B*.0722>.56 and paper or palette.White end
local effectsOn=true
local soundOn=true
local preferences={Value=C.copySettings(nil),Tab="Audio",Group=1,Ready=false,Held={},Revision=0}
function preferences.apply()
 effectsOn=preferences.Value.Effects
 soundOn=preferences.Value.Volume>0
end
function preferences.label(key)
 if not key or key=="" then return "UNBOUND" end
 local names={One="1",Two="2",Three="3",Four="4",Five="5",Six="6",Seven="7",Eight="8",Nine="9",Zero="0",
  Space="SPACE",LeftShift="L SHIFT",RightShift="R SHIFT",LeftControl="L CTRL",RightControl="R CTRL",
  LeftAlt="L ALT",RightAlt="R ALT"}
 return names[key] or key
end
function preferences.hint(id)
 local key=preferences.Value.Keybinds[id]
 return key and key~="" and (" ["..preferences.label(key).."]") or ""
end
function preferences.actionName(id)
 for _,action in ipairs(C.ControlActions) do if action.Id==id then return action.Name end end
 return id
end
local clickSound=Instance.new("Sound"); clickSound.Name="InterfaceTick"; clickSound.SoundId="rbxasset://sounds/volume_slider.ogg"; clickSound.Volume=.18; clickSound.Parent=game:GetService("SoundService")
local popSound=clickSound:Clone(); popSound.Name="Pop"; popSound.Volume=.12; popSound.Parent=clickSound.Parent
local lastPop=0
function preferences.volume(value,save)
 value=math.floor(math.clamp(value,0,1)*100+.5)/100
 if value>0 then preferences.LastVolume=value end
 preferences.Value.Volume=value
 preferences.apply()
 clickSound.Volume=.18*value
 popSound.Volume=.12*value
 local slider=preferences.Slider
 if slider and slider.Hit.Parent then
  slider.Fill.Size=UDim2.fromOffset(584*value,8)
  slider.Knob.Position=UDim2.fromOffset(584*value,11)
  slider.Percent.Text=tostring(math.floor(value*100+.5)).."%"
  slider.Mute.Text=value==0 and "UNMUTE" or "MUTE"
 end
 if save then preferences.persist() end
end
function preferences.slide(x)
 local hit=preferences.Slider and preferences.Slider.Hit
 if not hit or not hit.Parent or hit.AbsoluteSize.X<=0 then return end
 local fraction=(x-hit.AbsolutePosition.X)/hit.AbsoluteSize.X
 -- Leave an eleven-pixel margin on each side for the slider thumb.
 preferences.volume((fraction*606-11)/584,false)
end
local function clickAudio()
 if soundOn then clickSound.TimePosition=0; clickSound.PlaybackSpeed=1.25; clickSound:Play() end
end
local gui=Instance.new("ScreenGui"); gui.Name="BalloonRivalsUI"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true; gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling; gui.Parent=player:WaitForChild("PlayerGui")
local backdrop=Instance.new("Frame"); backdrop.Name="MenuBackdrop"; backdrop.Size=UDim2.fromScale(1,1); backdrop.BackgroundColor3=palette.BG; backdrop.BackgroundTransparency=.9; backdrop.BorderSizePixel=0; backdrop.ZIndex=0; backdrop.Parent=gui
local canvas=Instance.new("Frame"); canvas.Name="Canvas"; canvas.Size=UDim2.fromOffset(1440,900); canvas.AnchorPoint=Vector2.new(0,0); canvas.BackgroundTransparency=1; canvas.Parent=gui
local scale=Instance.new("UIScale",canvas)
-- Studio can replace CurrentCamera or resize the client pane independently of
-- its cached viewport. Fit the actual GUI surface and position its scaled bounds
-- explicitly; a centered anchor on an offset-sized UIScale root can drift.
local function resize()
 local surface=gui.AbsoluteSize
 if not surface or surface.X<=0 or surface.Y<=0 then surface=camera.ViewportSize end
 local width,height=math.max(1,surface.X),math.max(1,surface.Y)
 local fit=math.min(width/1440,height/900)
 scale.Scale=fit
 canvas.Position=UDim2.fromOffset((width-1440*fit)/2,(height-900*fit)/2)
end
resize(); gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize)
workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
 camera=workspace.CurrentCamera
 if camera then camera:GetPropertyChangedSignal("ViewportSize"):Connect(resize); resize() end
end)
local function frame(parent,x,y,w,h,color,radius)
 local f=Instance.new("Frame"); f.Position=UDim2.fromOffset(x,y); f.Size=UDim2.fromOffset(w,h); f.BackgroundColor3=color or palette.Panel; f.BorderSizePixel=0; f.Parent=parent
 if radius~=0 then local r=Instance.new("UICorner",f); r.CornerRadius=UDim.new(0,radius or 12) end
 return f
end
local function text(parent,value,x,y,w,h,size,color,bold)
 local t=Instance.new("TextLabel"); t.Position=UDim2.fromOffset(x,y); t.Size=UDim2.fromOffset(w,h); t.BackgroundTransparency=1; t.Text=value; t.Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham; t.TextSize=size or 18; if bold and t.TextSize>=21 then t.FontFace=displayFont end; t.TextColor3=ink(color); t.TextXAlignment=Enum.TextXAlignment.Left; t.TextYAlignment=Enum.TextYAlignment.Center; t.TextWrapped=true; t.Parent=parent; return t
end
local function button(parent,value,x,y,w,h,color,fn)
 local b=Instance.new("TextButton"); b.Position=UDim2.fromOffset(x,y); b.Size=UDim2.fromOffset(w,h); b.BackgroundColor3=color or palette.Card; b.BorderSizePixel=0; b.Text=value; b.Font=Enum.Font.GothamBold; b.TextSize=17; b.TextColor3=contrast(b.BackgroundColor3); b.Selectable=true; b.AutoButtonColor=true; b.Parent=parent
 local edge=Instance.new("UIStroke",b); edge.Color=palette.Line; edge.Thickness=2; edge.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
 local r=Instance.new("UICorner",b); r.CornerRadius=UDim.new(0,8)
 local sheen=Instance.new("UIGradient",b); sheen.Name="ButtonLight"; sheen.Rotation=90
 sheen.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(202,218,246))
 if h>=45 then b.FontFace=displayFont end
 if b.MouseEnter then
  b.MouseEnter:Connect(function()
   if not effectsOn or not b.Selectable then return end
   sheen.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(246,252,255))
  end)
  b.MouseLeave:Connect(function()
   sheen.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(202,218,246))
  end)
 end
 b.Activated:Connect(function()
  clickAudio()
  fn()
  if effectsOn and edge.Parent then
   local normalColor=edge.Color
   edge.Color=palette.Gold
   task.delay(.12,function()
    if edge.Parent and edge.Color==palette.Gold then edge.Color=normalColor end
   end)
  end
 end)
 return b
end
local function outline(f,color)
 local st=f:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke",f); st.ApplyStrokeMode=Enum.ApplyStrokeMode.Border; st.Color=color or palette.Line; st.Thickness=2; st.Transparency=.2; return st
end
local sticker={
 Cream=palette.Panel, Ice=Color3.fromRGB(164,198,246), Sky=palette.Blue,
 Mint=Color3.fromRGB(81,255,175), Peach=Color3.fromRGB(255,134,72), Lilac=Color3.fromRGB(180,134,255),
 Lemon=palette.Gold, Pink=Color3.fromRGB(255,109,186), Crimson=Color3.fromRGB(239,49,88),
 Copy=palette.Muted, Periwinkle=Color3.fromRGB(120,99,255), Rim=Color3.fromRGB(83,105,173),
}
function sticker.edge(node, thickness, color)
 local border=outline(node,color or paper)
 border.Thickness=thickness or 3; border.Transparency=0
 return node
end
function sticker.gloss(node, color)
 node.BackgroundColor3=color
 local shine=node:FindFirstChildOfClass("UIGradient") or Instance.new("UIGradient")
 shine.Name="StickerGloss"
 shine.Rotation=90
 shine.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(171,194,236))
 shine.Parent=node
 return node
end
function sticker.title(parent,value,x,y,w,h,size,color)
 local label=text(parent,value,x,y,w,h,size,color or palette.White,true)
 label.FontFace=displayFont
 local stroke=Instance.new("UIStroke",label)
 stroke.ApplyStrokeMode=Enum.ApplyStrokeMode.Contextual
 stroke.Color=paper; stroke.Thickness=size>=40 and 3 or 2
 return label
end
function sticker.button(parent,value,x,y,w,h,color,fn)
 local control=button(parent,value,x,y,w,h,color,fn)
 control.FontFace=displayFont; control.TextWrapped=true; control.TextSize=20
 sticker.edge(control)
 return sticker.gloss(control,color)
end
function sticker.icon(parent,key,x,y,size,color)
 local u=size/24
 local function line(a,b,w,h,rotation,tint)
  local part=frame(parent,x+a*u,y+b*u,w*u,h*u,tint or color,u)
  part.Rotation=rotation or 0
 end
 if key=="Check" then
  line(1,13,10,4,43); line(6,10,18,4,-47)
 else
  line(3,10,18,7)
  line(2,4,4,12,-21); line(18,4,4,12,21)
  line(8,6,5,9,30); line(11,6,5,9,-30)
  line(4,18,16,3)
  line(10,10,4,4,45,sticker.Crimson)
  line(10.5,2,3,3,45); line(0,3,3,3,45); line(21,3,3,3,45)
 end
end
-- Solid geometry keeps the lobby symbols crisp at different UI scales.
function sticker.glyph(parent,key,x,y,size,color)
 local unit=size/24
 local function shape(a,b,w,h,r,angle)
  local piece=frame(parent,x+a*unit,y+b*unit,w*unit,h*unit,color,0)
  if r then Instance.new("UICorner",piece).CornerRadius=UDim.new(0,r*unit) end
  if angle then piece.Rotation=angle end
 end
 local function dot(a,b,d) shape(a,b,d,d,d/2) end
 if key=="Play" then
  shape(5,4,3,16,1)
  shape(5,7,15,3,1,31)
  shape(5,14,15,3,1,-31)
 elseif key=="Star" then
  shape(10,2,4,20,2)
  shape(2,10,20,4,2)
  shape(6,6,12,12,2,45)
 elseif key=="Tower" then
  shape(4,8,16,4,1)
  for _,a in ipairs({4,10,16}) do shape(a,4,4,6,1) end
  shape(7,11,10,6,1)
  shape(4,18,16,3,1)
 elseif key=="Ticket" then
  shape(2,5,20,14,3)
  for _,a in ipairs({0,19}) do
   frame(parent,x+a*unit,y+9*unit,5*unit,6*unit,parent.BackgroundColor3,3*unit)
  end
  for b=7,16,4 do frame(parent,x+11*unit,y+b*unit,2*unit,2*unit,parent.BackgroundColor3,1) end
 elseif key=="Coins" then
  shape(3,3,18,5,3)
  shape(3,10,18,4,2)
  shape(3,16,18,5,2)
 elseif key=="Gem" then
  shape(5,5,14,14,2,45)
 elseif key=="Rank" then
  for _,a in ipairs({3,16}) do
   shape(a,4,5,2,1); shape(a,10,5,2,1)
   shape(a==3 and 2 or 20,4,2,7,1)
  end
  shape(6,2,12,12,5); shape(5,2,14,2,1)
  shape(10.5,13,3,6,1); shape(7,18,10,3,1)
  frame(parent,x+10*unit,y+6*unit,4*unit,4*unit,Color3.fromRGB(231,139,20),1).Rotation=45
  frame(parent,x+6*unit,y+2*unit,7*unit,unit,Color3.fromRGB(255,247,177),2)
 elseif key=="Enemy" then
  shape(4,2,16,17,8)
  shape(10,19,4,4,1,45)
 elseif key=="Gear" then
  for _,angle in ipairs({0,45,90,135}) do shape(9,1,6,22,2,angle) end
  dot(5,5,14)
  local hole=frame(parent,x+9*unit,y+9*unit,6*unit,6*unit,parent.BackgroundColor3,100)
  hole.Name="GearCenter"
 end
end

local snapshot={}
local function viewport(parent,x,y,w,h,key,hero,override)
 local vp=Instance.new("ViewportFrame"); vp.Size=UDim2.fromOffset(w,h); vp.Position=UDim2.fromOffset(x,y); vp.BackgroundTransparency=1; vp.Ambient=Color3.fromRGB(180,195,225); vp.LightColor=Color3.fromRGB(255,244,222); vp.LightDirection=Vector3.new(-1,-1,-2); vp.Parent=parent
 local skin=override or C.skinFor(snapshot.Data,key)
 vp:SetAttribute("Outfit",skin)
 local model=hero and V.hero(vp,key,Vector3.zero) or V.tower(vp,key,Vector3.zero,1,0,skin)
 local cam=Instance.new("Camera",vp); cam.FieldOfView=32
 cam.CFrame=CFrame.lookAt(hero and Vector3.new(11,12,-23) or Vector3.new(12,11,-20),Vector3.new(0,hero and 4.25 or 3.8,0)); vp.CurrentCamera=cam
 return vp,model
end
local function balloonIcon(parent,x,y,color,size)
 local b=frame(parent,x,y,size,size*1.2,color,100)
 outline(b,palette.Line)
 frame(b,size*.2,size*.18,size*.18,size*.3,Color3.fromRGB(255,255,255),100).BackgroundTransparency=.55
 text(parent,"▼",x+size*.3,y+size*1.03,size*.5,size*.4,math.floor(size*.4),color,true)
 return b
end
local page="Home"; local chosen,selected,ghost,rangePart,placingPos,placeValid
local soloMap="SkyGarden"
local soloPage,soloPageSize=1,6
local lobbyScene
local menu=frame(canvas,0,0,1440,900,palette.BG,0); menu.BackgroundTransparency=1
-- Use a screen-sized shade outside the fitted control canvas.
local fade=frame(backdrop,0,0,1440,900,Color3.fromRGB(11,28,60),0); fade.Name="LobbyShade"; fade.Size=UDim2.fromScale(1,1)
local gradient=Instance.new("UIGradient"); gradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,.35),NumberSequenceKeypoint.new(.38,.96),NumberSequenceKeypoint.new(1,.87)}); gradient.Parent=fade
local modalShade=frame(backdrop,0,0,1440,900,palette.BG,0)
modalShade.Size=UDim2.fromScale(1,1); modalShade.BackgroundTransparency=.62; modalShade.Visible=false; modalShade.Name="ModalShade"
-- Reusable on the roster, wallet, and mastery tracks. Coins have a star
-- stamp, gems have two facets. The silhouette stays readable at small scale.
function sticker.money(parent,kind,x,y,size)
 local isCoin=kind=="Coins"
 local c=isCoin and palette.Gold or palette.Blue
 local dark=isCoin and Color3.fromRGB(221,124,10) or Color3.fromRGB(36,93,224)
 local span=isCoin and size or size*.72
 local inset=(size-span)/2
 local shell=sticker.edge(frame(parent,x+inset,y+inset,span,span,dark,isCoin and size or 3),2,paper)
 if not isCoin then shell.Rotation=45 end
 frame(shell,span*.08,span*.06,span*.84,span*.78,c,isCoin and size or 2)
 if isCoin then sticker.glyph(shell,"Star",span*.18,span*.14,span*.64,dark)
 else frame(shell,span*.15,span*.13,span*.35,span*.32,Color3.fromRGB(203,255,255),2) end
 return shell
end
function sticker.glass(node,accent)
 node.BackgroundTransparency=.06
 sticker.edge(node,2,accent or sticker.Rim)
 local sheen=Instance.new("UIGradient",node); sheen.Rotation=90
 sheen.Color=ColorSequence.new(Color3.new(1,1,1),Color3.fromRGB(163,180,224))
 return node
end
function sticker.focus(parent,x,y,w,c)
 frame(parent,x,y,w,4,c,2)
 for i=0,2 do frame(parent,x+w+9+i*9,y-2,4,8,c,1).Rotation=25 end
end
local navigation=frame(menu,44,107,338,635,palette.Panel,0)
navigation.BackgroundTransparency=1; navigation.Name="LobbyNavigation"
local homeProfile=sticker.glass(frame(menu,1034,79,361,147,palette.Panel,13),sticker.Sky)
do
 local badge=sticker.edge(frame(homeProfile,13,13,66,66,Color3.fromRGB(54,70,125),10),2,sticker.Rim)
 local initials=text(badge,string.sub(player.DisplayName or player.Name,1,1):upper(),0,0,66,66,26,palette.White,true)
 initials.TextXAlignment=Enum.TextXAlignment.Center
 local portrait=Instance.new("ImageLabel")
 portrait.Name="ProfileAvatar"; portrait.Size=UDim2.fromScale(1,1); portrait.BackgroundTransparency=1
 portrait.ScaleType=Enum.ScaleType.Fit
 Instance.new("UICorner",portrait).CornerRadius=UDim.new(0,10)
 portrait.Parent=badge
 if player.UserId>0 then
  local function updatePortrait() initials.Visible=not portrait.IsLoaded end
  portrait:GetPropertyChangedSignal("IsLoaded"):Connect(updatePortrait)
  portrait.Image="rbxthumb://type=AvatarHeadShot&id="..player.UserId.."&w=150&h=150"
  updatePortrait()
 end
end
local profileName=text(homeProfile,"CONNECTING",93,9,255,30,24,palette.White,true)
profileName.TextWrapped=false; profileName.TextTruncate=Enum.TextTruncate.AtEnd
local profileRank=text(homeProfile,"",94,39,252,22,14,palette.Blue,true)
profileRank.TextWrapped=false; profileRank.TextTruncate=Enum.TextTruncate.AtEnd
local serverCount=text(homeProfile,"",94,62,250,18,11,sticker.Copy,true)
function sticker.balance(kind,x)
 local pill=frame(homeProfile,x,91,163,43,palette.BG,8)
 sticker.money(pill,kind,9,9,25)
 local color=kind=="Coins" and palette.Gold or palette.Blue
 local amount=text(pill,"",41,1,112,41,16,color,true)
 amount.TextWrapped=false; amount.TextScaled=true
 local cap=Instance.new("UITextSizeConstraint",amount); cap.MaxTextSize=17; cap.MinTextSize=9
 return amount
end
local coinBalance=sticker.balance("Coins",12)
local gemBalance=sticker.balance("Gems",186)
local wardrobe={Kind="Bolt"}
local toast=frame(canvas,392,80,656,48,palette.Panel); toast.ZIndex=20; toast.Visible=false; outline(toast,palette.Gold)
local toastText=text(toast,"",16,0,624,48,16,palette.White,true); toastText.ZIndex=21
local toastVersion=0
local function notice(msg)
 toastVersion+=1; local version=toastVersion; toast.Visible=true; toastText.Text=msg
 task.delay(4,function() if toastVersion==version then toast.Visible=false end end)
end
local function fire(action,data) remote:FireServer(action,data) end
local renderMenu
function preferences.persist()
 preferences.Revision+=1
 local revision=preferences.Revision
 task.delay(.2,function()
  if revision==preferences.Revision then
   remote:FireServer("Settings",{Settings=C.copySettings(preferences.Value)})
  end
 end)
end
local function openPage(name)
 if preferences.Drag then preferences.persist() end
 preferences.Capture=nil; preferences.Drag=nil; table.clear(preferences.Held)
 if name~="Home" and not snapshot.Data then notice("Your profile is loading"); return end
 wardrobe.Confirm=nil
 page=name
 renderMenu()
end
local function openSolo()
 if snapshot.Queued then notice("Leave the ranked queue before starting a solo match"); return end
 soloMap=snapshot.Data and snapshot.Data.Map or "SkyGarden"
 soloPage=1
 for i,key in ipairs(C.MapOrder) do if key==soloMap then soloPage=math.ceil(i/soloPageSize); break end end
 openPage("Solo")
end
local playButton=sticker.button(navigation,"PLAY",0,17,338,82,palette.Green,function() openPage("Play") end)
playButton.Name="Play"; playButton.TextTransparency=1
sticker.edge(playButton,3,Color3.fromRGB(201,255,130))
sticker.glyph(playButton,"Play",15,19,44,paper)
text(playButton,"PLAY",70,8,162,42,38,paper,true).TextWrapped=false
text(playButton,"SOLO  /  RANKED",72,50,180,21,13,paper,true)
local keycap=frame(playButton,260,26,62,30,paper,6)
text(keycap,"ENTER",0,0,62,30,12,palette.Green,true).TextXAlignment=Enum.TextXAlignment.Center
local navItems={
 {Name="Heroes",Icon="Star",Color=sticker.Peach,Model="Ember"},
 {Name="Towers",Icon="Tower",Color=sticker.Sky,Model="Chill"},
 {Name="Battle pass",Icon="Ticket",Color=sticker.Lilac},
 {Name="Shop",Icon="Coins",Color=sticker.Lemon},
 {Name="Ranks",Icon="Rank",Color=sticker.Mint},
 {Name="Enemies",Icon="Enemy",Color=sticker.Pink},
 {Name="Settings",Icon="Gear",Color=sticker.Ice},
}
local navButtons={}
for i,item in ipairs(navItems) do
 local full=i==#navItems
 local x=((i-1)%2)*177
 local w,h=full and 338 or 161,full and 54 or 128
 local row=button(navigation,item.Name:upper(),x,120+math.floor((i-1)/2)*145,w,h,palette.Panel,function() openPage(item.Name) end)
 row.Name=item.Name; row.TextTransparency=1; row.BackgroundTransparency=.08
 sticker.edge(row,2,item.Color)
 local bg=frame(row,3,3,w-6,h-6,item.Color,6)
 local shade=Instance.new("UIGradient",bg)
 shade.Rotation=90; shade.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,full and .95 or .79),NumberSequenceKeypoint.new(1,.44)})
 if item.Model then
  viewport(row,17,1,127,91,item.Model,i==1,"Classic")
 elseif full then
  sticker.glyph(row,"Gear",14,10,34,palette.White)
 elseif item.Icon=="Coins" then
  sticker.money(row,"Coins",38,31,50); sticker.money(row,"Gems",74,17,49)
 elseif item.Icon=="Enemy" then
  balloonIcon(row,36,29,palette.Blue,34); balloonIcon(row,85,33,sticker.Lilac,35); balloonIcon(row,56,12,sticker.Crimson,44)
 elseif item.Icon=="Ticket" then
  local ticket=frame(row,39,23,83,50,Color3.fromRGB(112,58,225),6)
  sticker.edge(ticket,3,sticker.Lilac)
  sticker.icon(ticket,"Crown",21,9,41,palette.Gold)
  for _,at in ipairs({-4,77}) do frame(ticket,at,19,11,12,palette.Panel,10) end
 else
  sticker.glyph(row,"Rank",47,10,68,palette.Gold)
  frame(row,52,72,57,7,sticker.Mint,3)
 end
 local title=sticker.title(row,item.Name=="Battle pass" and "SEASON PASS" or item.Name:upper(),full and 61 or 0,full and 0 or 88,full and 235 or w,full and h or 34,item.Icon=="Ticket" and 21 or 24)
 title.TextXAlignment=full and Enum.TextXAlignment.Left or Enum.TextXAlignment.Center
 if full then text(row,"→",288,0,40,h,24,palette.White,true) end
 navButtons[item.Name]={Button=row,Color=item.Color}
end
local feature=sticker.glass(frame(menu,1015,588,380,226,palette.Panel,13),sticker.Lilac)
sticker.focus(feature,17,16,48,sticker.Lilac)
text(feature,"TOWER MASTERY",17,28,215,22,14,sticker.Lilac,true)
wardrobe.Title=sticker.title(feature,"",16,52,222,39,28)
wardrobe.Caption=text(feature,"",17,95,218,23,14,palette.White,true)
frame(feature,17,127,203,9,palette.BG,4)
wardrobe.Bar=frame(feature,17,127,0,9,sticker.Lilac,4)
sticker.button(feature,"SKINS",15,161,163,49,sticker.Lilac,function()
 wardrobe.Kind=wardrobe.Featured; wardrobe.Selected=wardrobe.PreviewKey; openPage("Mastery")
end).TextSize=20
sticker.button(feature,"PLAY SOLO",190,161,175,49,palette.Green,openSolo).TextSize=20
function wardrobe.feature(d)
 local key=d.Loadout and d.Loadout[1] or "Bolt"
 local xp=(d.Mastery or {})[key] or 0
 local skin=xp<C.TowerSkins.Surge.XP and "Surge" or "Eclipse"
 local target=C.TowerSkins[skin].XP
 wardrobe.Title.Text=C.skinName(key,skin)
 wardrobe.Caption.Text=(C.Towers[key].Short or key).."   /   "..xp.." of "..target.." XP"
 wardrobe.Bar.Size=UDim2.fromOffset(203*math.min(1,xp/target),9)
 if wardrobe.Featured~=key or wardrobe.PreviewKey~=skin then
  if wardrobe.Portrait then wardrobe.Portrait:Destroy() end
  wardrobe.Portrait=viewport(feature,225,6,149,149,key,false,skin)
  wardrobe.Featured=key; wardrobe.PreviewKey=skin
 end
end
local panel=sticker.glass(frame(menu,422,83,963,722,palette.Panel,13),sticker.Sky); panel.Visible=false
local panelRibbon=frame(panel,9,9,945,72,palette.BG,9)
sticker.focus(panelRibbon,29,62,94,palette.Blue)
local panelTitle=sticker.title(panelRibbon,"",26,4,773,52,36)
local closePanel=sticker.button(panel,"×",891,22,46,45,sticker.Crimson,function() openPage("Home") end); closePanel.Name="CloseMenuPanel"; closePanel.TextSize=31; closePanel.TextColor3=palette.White
local drawerWell=frame(panel,13,92,937,614,palette.Panel,11); drawerWell.BackgroundTransparency=1
local content=frame(drawerWell,45,35,846,542,palette.Panel); content.BackgroundTransparency=1
local function scrollArea(parent,x,y,w,h,cw,ch)
 local scroll=Instance.new("ScrollingFrame"); scroll.Position=UDim2.fromOffset(x,y); scroll.Size=UDim2.fromOffset(w,h); scroll.CanvasSize=UDim2.fromOffset(cw,ch); scroll.ScrollBarThickness=5; scroll.BackgroundTransparency=1; scroll.BorderSizePixel=0; scroll.Parent=parent; return scroll
end
local function renderPlay(d)
 local rank=C.rank(d.Rating)
 text(content,"CHOOSE A MODE",0,0,480,43,30,palette.White,true)
 text(content,rank.Name.."   /   "..d.Rating.." RP   /   "..d.Wins.." W   "..d.Losses.." L",385,4,451,35,15,palette.Gold,true).TextXAlignment=Enum.TextXAlignment.Right
 if snapshot.Queued then
  text(content,"SEARCHING FOR A RIVAL",0,106,820,45,30,palette.Gold,true)
  text(content,"Both players will draft three troops after the map reveal.",0,164,820,58,19,palette.Muted)
  button(content,"CANCEL QUEUE",0,255,826,66,palette.Card,function() fire("CancelQueue") end)
 else
  for i,spec in ipairs({{"RANKED 1v1","Shared arena • Earn rating","Glacier",palette.Blue},{"SOLO VS SENTINEL","Pick a map • Practice vs AI","Ember",sticker.Peach}}) do
   local tile=button(content,spec[1],(i-1)*426,69,406,443,spec[4]:Lerp(palette.BG,.80),function()
    if i==1 then fire("Queue") else openSolo() end
   end)
   tile.TextTransparency=1
   sticker.edge(tile,2,spec[4])
   sticker.focus(tile,20,21,42,spec[4])
   viewport(tile,45,28,316,257,spec[3],true)
   sticker.title(tile,spec[1],6,285,394,48,31).TextXAlignment=Enum.TextXAlignment.Center
   text(tile,spec[2],5,332,396,26,16,palette.Muted,true).TextXAlignment=Enum.TextXAlignment.Center
   local cta=frame(tile,16,375,374,51,spec[4],7)
   text(cta,i==1 and "FIND RIVAL" or "CHOOSE MAP",0,0,374,51,23,paper,true).TextXAlignment=Enum.TextXAlignment.Center
  end
 end
end

local function renderSolo(d)
 if not C.Maps[soloMap] then soloMap=C.Maps[d.Map] and d.Map or "SkyGarden" end
 local pageCount=math.max(1,math.ceil(#C.MapOrder/soloPageSize))
 soloPage=math.clamp(soloPage,1,pageCount)
 text(content,"Choose your solo map",0,0,680,40,29,palette.White,true)
 local back=button(content,"BACK",708,3,118,34,palette.Card,function() openPage("Play") end); back.Name="SoloSetupBack"; back.TextSize=14
 text(content,"Pick an arena for your 1v1 against Sentinel AI, then choose your troops.",0,45,826,28,15,palette.Muted)
 for i=(soloPage-1)*soloPageSize+1,math.min(soloPage*soloPageSize,#C.MapOrder) do
  local key=C.MapOrder[i]; local slot=(i-1)%soloPageSize
  local map=C.Maps[key]; local active=soloMap==key
  local card=button(content,"",(slot%3)*280,84+math.floor(slot/3)*164,266,152,active and palette.Panel or palette.Card,function()
   soloMap=key; renderMenu()
  end); card.Name="SoloMap_"..key
  outline(card,active and palette.Gold or palette.Line)
  local vp=Instance.new("ViewportFrame"); vp.Position=UDim2.fromOffset(2,18); vp.Size=UDim2.fromOffset(124,112); vp.BackgroundTransparency=1; vp.Ambient=Color3.fromRGB(185,205,211); vp.LightColor=Color3.new(1,1,1); vp.Parent=card
  V.mapPreview(vp,key)
  local cam=Instance.new("Camera",vp); cam.FieldOfView=43; cam.CFrame=CFrame.lookAt(Vector3.new(75,180,172),Vector3.new(0,0,0)); vp.CurrentCamera=cam
  text(card,map.Name,130,9,126,49,16,palette.White,true)
  text(card,map.RouteLength.." STUDS",130,60,126,23,12,palette.Gold,true)
  local waterCount=#(map.Water or {})+#(map.WaterRects or {})
  text(card,waterCount..(waterCount==1 and " WATER ZONE" or " WATER ZONES"),130,84,126,21,10,palette.Muted)
  local status=text(card,active and "SELECTED" or "CHOOSE MAP",130,119,126,24,12,active and palette.Gold or palette.Muted,true); status.TextXAlignment=Enum.TextXAlignment.Center
 end
 local pager=frame(content,305,414,216,42,palette.BG,10)
 pager.Name="SoloPager"
 local function pageArrow(name,label,x,step)
  local target=soloPage+step
  local enabled=target>=1 and target<=pageCount
  local arrow=button(pager,label,x,0,46,42,enabled and palette.Card or palette.BG,function()
   if enabled then soloPage=target; renderMenu() end
  end)
  arrow.Name=name
  arrow.TextSize=21
  arrow.TextColor3=enabled and palette.White or palette.Muted
  arrow.TextTransparency=enabled and 0 or .6
  arrow.Active=enabled
  arrow.Selectable=enabled
  arrow.AutoButtonColor=enabled
 end
 pageArrow("SoloMapPrevious","←",0,-1)
 local pageLabel=text(pager,"PAGE "..soloPage.." / "..pageCount,46,0,124,42,13,palette.Muted,true)
 pageLabel.Name="SoloMapPage"
 pageLabel.TextXAlignment=Enum.TextXAlignment.Center
 pageArrow("SoloMapNext","→",170,1)

 local map=C.Maps[soloMap]
 text(content,map.Name:upper(),0,466,564,29,22,palette.Gold,true)
 local waterCount=#(map.Water or {})+#(map.WaterRects or {})
 local mapLabel=map.Original and "ORIGINAL • "..map.Difficulty or map.Difficulty
 text(content,mapLabel.." / "..map.RouteLength.."-stud route / "..waterCount..(waterCount==1 and " water zone" or " water zones"),0,496,564,27,14,palette.Muted)
 local start=button(content,"PLAY VS AI",590,469,236,52,palette.Green,function() fire("Practice",{Map=soloMap}) end)
 start.Name="StartSolo"
 start.TextSize=19
 start.TextXAlignment=Enum.TextXAlignment.Center
 start.TextYAlignment=Enum.TextYAlignment.Center
end

local function renderHeroes(d)
 text(content,"PICK YOUR HERO",0,0,505,40,29,palette.White,true)
 text(content,"Equip one hero here. Deploy them with cash during your match.",1,42,665,25,15,palette.Muted)
 sticker.money(content,"Gems",663,7,27)
 text(content,d.Gems.." GEMS",696,4,144,32,16,palette.Blue,true)
 for i,key in ipairs(C.HeroOrder) do
  local h=C.Heroes[key]; local active=d.Hero==key; local owned=d.Owned[key]
  local card=sticker.glass(frame(content,((i-1)%2)*430,79+math.floor((i-1)/2)*157,413,145,h.Color:Lerp(palette.Panel,.81),10),active and palette.Green or h.Color)
  viewport(card,1,4,128,134,key,true)
  text(card,h.Name,133,5,145,27,23,h.Color,true)
  text(card,"$"..h.MatchCost.." IN MATCH",266,7,134,23,12,palette.Gold,true).TextXAlignment=Enum.TextXAlignment.Right
  text(card,h.Ability,134,33,251,20,13,palette.White,true)
  text(card,h.Description,134,52,265,45,12,palette.Muted)
  local confirm=wardrobe.Confirm=="Hero/"..key
  local label=active and "EQUIPPED" or (owned and "EQUIP" or ((confirm and "CONFIRM" or "UNLOCK").." • "..h.Cost.." GEMS"))
  local pick=button(card,label,133,102,266,33,active and palette.Green or (confirm and palette.Gold or palette.Card),function()
   if active then return end
   if snapshot.Queued or snapshot.Match then notice("Leave matchmaking before switching heroes"); return end
   if not owned then
    if d.Gems<h.Cost then notice("Need "..(h.Cost-d.Gems).." more Gems"); return end
    if not confirm then wardrobe.Confirm="Hero/"..key; renderMenu(); return end
   end
   wardrobe.Confirm=nil
   fire("Hero",{Key=key})
  end)
  pick.Name="Hero_"..key; pick.TextSize=14
 end
end
function wardrobe.open(kind)
 wardrobe.Kind=kind; wardrobe.Selected=C.skinFor(snapshot.Data,kind); openPage("Mastery")
end
function wardrobe.xp(d,kind) return (d.Mastery or {})[kind] or 0 end
function wardrobe.price(def)
 return def.Price.." "..def.Currency:upper()
end
function wardrobe.commit(kind,key)
 if snapshot.Match or snapshot.Queued then notice("Leave matchmaking before changing skins"); return end
 local d=snapshot.Data
 local owned=key=="Default" or C.ownsTowerSkin(d,kind or "Bolt",key)
 local def=C.TowerSkins[key]
 if not owned then
  if def.XP then notice("Earn "..def.XP.." mastery XP with "..C.Towers[kind].Name); return end
  if d[def.Currency]<def.Price then notice("Need "..(def.Price-d[def.Currency]).." more "..def.Currency); return end
  local id=(kind or "All").."/"..key
  if wardrobe.Confirm~=id then wardrobe.Confirm=id; renderMenu(); return end
 end
 wardrobe.Confirm=nil
 fire(kind and "TowerSkin" or "Skin",{Kind=kind,Key=key,Buy=not owned})
 if key=="Default" then wardrobe.Selected=d.Skin or "Classic" end
 renderMenu()
end
local function renderTowers()
 local d=snapshot.Data
 text(content,"TOWER MASTERY",0,0,485,38,30,palette.White,true)
 text(content,"Select a tower to see its skins and rewards.",2,40,520,25,15,palette.Muted)
 local styles=button(content,"SHARED STYLES",635,6,205,44,sticker.Lilac,function() openPage("Tower styles") end)
 styles.Name="TowerStyles"; styles.TextSize=16
 for i,key in ipairs(C.TowerOrder) do
  local t=C.Towers[key]; local xp=wardrobe.xp(d,key)
  local card=button(content,"",2+((i-1)%4)*212,80+math.floor((i-1)/4)*156,199,144,t.Color:Lerp(palette.Panel,.8),function() wardrobe.open(key) end)
  card.Name="Mastery_"..key
  sticker.edge(card,2,t.Color)
  text(card,t.Name,9,4,182,24,16,palette.White,true)
  viewport(card,2,29,101,92,key,false)
  text(card,"$"..t.Cost,103,31,88,24,16,palette.Gold,true)
  text(card,"SELL $"..C.sellValue(t.Cost),103,54,89,20,12,palette.Muted,true)
  text(card,"LV "..C.masteryLevel(xp).." / 5",103,84,92,23,14,t.Color,true)
  frame(card,11,124,177,7,paper,4)
  if xp>0 then frame(card,11,124,177*xp/C.MasteryMax,7,t.Color,4) end
 end
 local total=0
 for _,key in ipairs(C.TowerOrder) do total+=C.masteryLevel(wardrobe.xp(d,key)) end
 local tally=frame(content,638,392,199,144,palette.BG,10)
 text(tally,"TOTAL LEVELS",14,13,173,21,14,sticker.Lilac,true)
 text(tally,total.." / "..(#C.TowerOrder*#C.MasteryRewards),14,39,171,50,33,palette.White,true)
 text(tally,"+"..C.MasteryPerRound.." XP per active round",14,90,171,38,14,palette.Muted)
end
function wardrobe.render(d)
 local kind=wardrobe.Kind
 local t=C.Towers[kind]; local xp=wardrobe.xp(d,kind)
 local equipped=C.skinFor(d,kind)
 local key=wardrobe.Selected or equipped
 local def=C.TowerSkins[key]; local owned=C.ownsTowerSkin(d,kind,key)
 local confirmed=wardrobe.Confirm==kind.."/"..key
 local back=button(content,"‹   TOWERS",0,2,119,39,palette.Card,function() openPage("Towers") end)
 back.Name="MasteryBack"; back.TextSize=14
 text(content,t.Name:upper(),139,0,365,42,26,palette.White,true)
 for i,token in ipairs({"Coins","Gems"}) do
  local at=507+(i-1)*170
  sticker.money(content,token,at,8,25)
  text(content,d[token].." "..token:upper(),at+33,4,135,33,14,i==1 and palette.Gold or palette.Blue,true)
 end
 local stage=sticker.glass(frame(content,1,57,306,370,def.Color:Lerp(palette.Panel,.79),11),def.Color)
 text(stage,key:upper(),16,9,267,22,14,def.Color,true)
 sticker.title(stage,C.skinName(kind,key),15,31,279,38,27)
 local heroPreview=viewport(stage,20,71,266,226,kind,false,key); heroPreview.Name="SkinShowcase"
 local caption=key==equipped and "EQUIPPED" or (owned and "EQUIP SKIN" or (def.XP and ("LOCKED  /  "..def.XP.." XP") or ((confirmed and "CONFIRM  " or "BUY  ")..wardrobe.price(def))))
 local apply=button(stage,caption,13,307,280,48,key==equipped and palette.Card or (def.XP and not owned and palette.BG or (confirmed and palette.Gold or palette.Green)),function()
  if key~=equipped then wardrobe.commit(kind,key) end
 end)
 apply.Name="ApplySkin"; apply.TextSize=17; apply.AutoButtonColor=key~=equipped
 local group=frame(content,325,57,518,370,palette.Panel,0); group.BackgroundTransparency=1
 text(group,"SKINS",2,0,161,30,20,palette.White,true)
 local reset=button(group,"USE DEFAULT",368,0,147,32,palette.Card,function() wardrobe.commit(kind,"Default") end)
 reset.Name="DefaultSkin"; reset.TextSize=12
 for i,id in ipairs(C.TowerSkinOrder) do
  local style=C.TowerSkins[id]; local has=C.ownsTowerSkin(d,kind,id)
  local at=(i-1)%4*131
  local cell=button(group,"",at,43+math.floor((i-1)/4)*128,121,118,style.Color:Lerp(palette.Panel,key==id and .50 or .86),function()
   wardrobe.Selected=id; wardrobe.Confirm=nil; renderMenu()
  end)
  cell.Name="Skin_"..id
  sticker.edge(cell,key==id and 3 or 1,key==id and palette.White or style.Color)
  viewport(cell,15,1,91,71,kind,false,id)
  text(cell,id:upper(),3,71,115,21,13,palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
  local status=id==equipped and "EQUIPPED" or (has and "OWNED" or (style.XP and (style.XP.." XP") or wardrobe.price(style)))
  text(cell,status,2,92,117,18,11,has and palette.Green or palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
 end
 local scope=def.Global and "Shared style for every tower" or (def.XP and "Earned by using "..t.Name or "Permanent skin for "..t.Name)
 text(group,scope,0,297,512,30,15,palette.Muted)
 local stats=t.Farm and ("+$"..t.Farm.." EVERY "..t.Cooldown.."s") or ("RANGE "..t.Range.."   /   PIERCE "..t.Pierce.."   /   "..t.Cooldown.."s")
 text(group,stats,0,333,508,26,15,t.Color,true)
 local level=C.masteryLevel(xp)
 text(content,"MASTERY   "..level.." / 5",0,442,222,26,17,sticker.Lilac,true)
 text(content,xp.." / "..C.MasteryMax.." XP",200,442,167,26,15,palette.White,true)
 text(content,"+"..C.MasteryPerRound.." XP each round this tower "..(t.Farm and "harvests" or "attacks"),368,442,474,26,14,palette.Muted).TextXAlignment=Enum.TextXAlignment.Right
 for i,reward in ipairs(C.MasteryRewards) do
  local x=(i-1)*170; local progress=math.clamp(xp/C.MasteryPerLevel-i+1,0,1)
  frame(content,x,478,161,7,paper,3)
  if progress>0 then frame(content,x,478,161*progress,7,palette.Green,3) end
  local title=reward.Skin and C.skinName(kind,reward.Skin) or ("+"..reward.Amount.." "..reward.Currency)
  local chip=frame(content,x,493,161,43,level>=i and Color3.fromRGB(28,85,70) or palette.Card,6)
  text(chip,title,3,1,155,41,14,level>=i and palette.Green or palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
 end
end
local function renderEnemies()
 text(content,"Know your enemy",0,0,820,40,29,palette.White,true)
 text(content,"Pop the outer shell, then stop the smaller enemies inside.",0,44,820,25,15,palette.Muted)
 local list=scrollArea(content,0,80,846,348,0,math.ceil(#C.Balloons/3)*154)
 for index,tier in ipairs(C.SendOrder) do
  local d=C.Balloons[tier]
  local card=frame(list,((index-1)%3)*280,math.floor((index-1)/3)*154,270,146,palette.Card)
  balloonIcon(card,12,35,d.Color,34)
  text(card,d.Name,62,7,197,25,19,palette.White,true)
  text(card,d.HP.." SHELL HP • "..d.Speed.." SPEED",62,35,197,20,12,palette.Gold)
  text(card,d.Hint or "No special damage immunity",62,59,197,33,11,palette.Muted)
  text(card,d.Layers or "Final layer",12,97,246,42,12,palette.White)
 end
 local descriptions={"CAMO • Inner layers keep camo. Use radar, Falcon or Tesla.","FORTIFIED • Tougher eligible shells. Lead has 4 shell HP; Ceramic has 20.","REGEN • Restores lost layers every 2.6s, up to its starting type. Keep pressure on."}
 for i,desc in ipairs(descriptions) do local card=frame(content,(i-1)*280,447,270,86,palette.Card); text(card,desc,11,8,248,69,13,palette.Muted) end
end
local passScreen=frame(canvas,0,0,1440,900,palette.BG,0)
passScreen.Name="PassScreen"; passScreen.BackgroundTransparency=1; passScreen.Visible=false
local passTrack,passSelected
local passColors={
 Base=Color3.fromRGB(36,32,80), Header=Color3.fromRGB(144,104,255),
 Dark=palette.BG, Cell=Color3.fromRGB(52,51,112), XP=Color3.fromRGB(102,95,211),
 Coin=Color3.fromRGB(248,190,62), Gem=Color3.fromRGB(111,215,255), Hero=Color3.fromRGB(198,154,253),
}
local function rewardViewport(parent,x,y,w,h,tier)
 local reward=C.reward(tier)
 if reward.Kind=="Hero" then return viewport(parent,x,y,w,h,"Orbit",true) end
 local vp=Instance.new("ViewportFrame"); vp.Position=UDim2.fromOffset(x,y); vp.Size=UDim2.fromOffset(w,h); vp.BackgroundTransparency=1; vp.Ambient=Color3.fromRGB(195,210,240); vp.LightColor=Color3.new(1,1,1); vp.LightDirection=Vector3.new(-1,-1,-2); vp.Parent=parent
 V.reward(vp,reward,Vector3.zero)
 local cam=Instance.new("Camera",vp); cam.FieldOfView=34; cam.CFrame=CFrame.lookAt(Vector3.new(11,9,-18),Vector3.new(0,2.5,0)); vp.CurrentCamera=cam
 return vp
end
local function passMark(parent,complete)
 if complete then
  local badge=sticker.edge(frame(parent,101,8,23,23,palette.Green,7),2)
  sticker.icon(badge,"Check",5,5,13,paper)
 else
  sticker.edge(frame(parent,108,7,11,13,passColors.Dark,5),2,palette.Gold)
  sticker.edge(frame(parent,104,14,19,15,palette.Gold,4),2)
  frame(parent,112,19,3,5,paper,1)
 end
end
local function rewardTrackScale(track)
 local width=track.AbsoluteWindowSize
 return width and width.X>0 and width.X/track.Size.X.Offset or scale.Scale
end
local function renderPass(d,scrollTo)
 local previousX=passTrack and passTrack.CanvasPosition and passTrack.CanvasPosition.X/rewardTrackScale(passTrack) or 0
 passScreen:ClearAllChildren()
 local ownership=snapshot.Pass or {}
 local owned=ownership.Owned==true
 local configured=(ownership.GamePassId or 0)>0
 local checking=ownership.Checking==true or ownership.Prompting==true
 local price=ownership.PriceRobux or C.PassPriceRobux
 local xp=math.max(0,d.XP or 0)
 local level=math.min(C.PassTiers,math.floor(xp/C.PassXP))
 local claimedCount=0
 for tier=1,C.PassTiers do
  if d.Claims[tostring(tier)] then claimedCount+=1 end
 end
 local firstVisit=passSelected==nil
 passSelected=passSelected or math.clamp(level+1,1,C.PassTiers)
 local panel=sticker.edge(frame(passScreen,70,98,1300,704,passColors.Base,24),5)
 panel.Name="SeasonPassPanel"
 local header=sticker.gloss(frame(panel,5,5,1290,72,passColors.Header,17),passColors.Header)
 frame(header,0,68,1290,4,sticker.Lilac,0)
 sticker.title(header,"Season Pass",32,8,511,55,37)
 text(header,"SKYBOUND  •  SEASON 01",790,12,419,46,16,palette.White,true).TextXAlignment=Enum.TextXAlignment.Right
 local close=sticker.button(panel,"×",1233,12,49,47,sticker.Crimson,function() openPage("Home") end)
 close.Name="PassBack"; close.TextSize=30; close.TextColor3=palette.White

 local progress=sticker.edge(frame(panel,26,91,425,143,passColors.Dark,15),3)
 local crest=sticker.edge(frame(progress,16,14,65,65,palette.Gold,19),3)
 frame(crest,5,5,55,55,Color3.fromRGB(227,138,26),15)
 sticker.icon(crest,"Crown",13,16,39,sticker.Lemon)
 text(progress,"Skybound",94,11,314,31,24,palette.White,true)
 text(progress,"LEVEL "..level.." / "..C.PassTiers,95,43,302,22,15,palette.Muted,true)
 local track=frame(progress,16,90,393,11,Color3.fromRGB(23,32,74),6)
 local progressRatio=level==C.PassTiers and 1 or (xp%C.PassXP)/C.PassXP
 if progressRatio>0 then frame(track,0,0,393*progressRatio,11,palette.Green,6) end
 local xpLabel=level==C.PassTiers and "ALL TIERS EARNED" or ((xp%C.PassXP).." / "..C.PassXP.." XP TO LEVEL "..(level+1))
 text(progress,xpLabel,16,108,393,23,13,palette.White,true).TextXAlignment=Enum.TextXAlignment.Right

 local access=frame(panel,468,91,806,143,Color3.fromRGB(64,44,127),15)
 sticker.title(access,C.PassTiers.." Premium Rewards",18,11,516,42,31)
 text(access,"Earn season XP in solo and ranked matches.",20,54,492,23,15,palette.White)
 local status=owned and (level==C.PassTiers and "PREMIUM OWNED / ALL TIERS EARNED" or "PREMIUM OWNED / EARN XP TO UNLOCK REWARDS")
  or (checking and "VERIFYING PREMIUM ACCESS..."
  or (ownership.Available and ("ONE PURCHASE / ALL "..C.PassTiers.." PREMIUM REWARDS")
  or (configured and "ROBLOX STORE UNAVAILABLE / CHECK AGAIN TO RETRY" or "PREMIUM SALES OPEN SOON / "..price.." ROBUX")))
 text(access,status,20,96,772,26,14,palette.White,true)
 local buyLabel=owned and "OWNED" or (checking and "PLEASE WAIT..."
  or (configured and not ownership.Available and "CHECK AVAILABILITY" or (ownership.Available and ("BUY / "..price.." ROBUX") or (price.." ROBUX / OFFLINE"))))
 local buy=sticker.button(access,buyLabel,530,25,258,54,owned and palette.Green or (ownership.Available and palette.Gold or sticker.Ice),function()
  local current=snapshot.Pass or {}
  if current.Owned then notice("You already own this season's premium pass"); return end
  if current.Checking or current.Prompting then notice("Please wait while your purchase is verified"); return end
  if not current.Available then
   if (current.GamePassId or 0)>0 then fire("Sync"); notice("Checking premium availability in the Roblox store")
   else notice("The premium pass is not on sale yet") end
   return
  end
  fire("BuyPass")
 end)
 buy.Name="BuyPremium"; buy.TextSize=22

 local shelf=frame(panel,26,249,1248,292,Color3.fromRGB(64,77,146),13)
 text(shelf,"TIER",12,8,91,33,13,palette.White,true)
 text(shelf,"SEASON XP",12,48,91,39,12,palette.White,true)
 text(shelf,"PREMIUM\nREWARDS",12,109,91,112,13,palette.White,true)
 local stride,cardWidth,windowWidth=141,131,1128
 local trackWidth=C.PassTiers*stride
 passTrack=scrollArea(shelf,106,8,windowWidth,270,trackWidth,0)
 passTrack.Name="SeasonRewardTrack"
 passTrack.ScrollingDirection=Enum.ScrollingDirection.X
 passTrack.ScrollBarThickness=9; passTrack.ScrollBarImageColor3=palette.Gold
 passTrack.Active=true; passTrack.ClipsDescendants=true
 for tier=1,C.PassTiers do
  local reward=C.reward(tier)
  local claimed=d.Claims[tostring(tier)]==true
  local earned=xp>=tier*C.PassXP
  local selectedReward=passSelected==tier
  local x=(tier-1)*stride+4
  local number=frame(passTrack,x,0,cardWidth,33,selectedReward and palette.Gold or passColors.Dark,7)
  text(number,string.format("%02d",tier),0,0,cardWidth,33,19,selectedReward and paper or palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
  local milestone=frame(passTrack,x,40,cardWidth,34,earned and sticker.Mint or passColors.Cell,7)
  local xpInset=earned and 16 or 0
  if earned then sticker.icon(milestone,"Check",13,11,13,paper) end
  text(milestone,tier*C.PassXP.." XP",xpInset,0,cardWidth-xpInset,34,14,earned and paper or palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
  local accent=passColors[reward.Kind=="Coins" and "Coin" or reward.Kind=="Gems" and "Gem" or "Hero"]
  local card=sticker.button(passTrack,"",x,81,cardWidth,168,passColors.Cell,function()
   passSelected=tier; renderPass(d)
  end)
  card.Name="PassReward_"..tier
  sticker.edge(card,selectedReward and 4 or 2,selectedReward and palette.Gold or passColors.Dark)
  frame(card,6,6,119,101,accent,8)
  rewardViewport(card,10,8,111,95,tier)
  passMark(card,claimed or (owned and earned))
  text(card,reward.Label,5,110,121,29,14,palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
  local state=claimed and "CLAIMED" or (not owned and "PREMIUM LOCKED" or (earned and "READY TO CLAIM" or "XP REQUIRED"))
  text(card,state,3,141,125,22,10,claimed and palette.Green or (earned and owned and palette.Gold or palette.Muted),true).TextXAlignment=Enum.TextXAlignment.Center
 end
 local preferredX=scrollTo or (firstVisit and math.max(0,passSelected-4)*stride or previousX)
 passTrack.CanvasPosition=Vector2.new(math.clamp(preferredX,0,math.max(0,trackWidth-windowWidth))*rewardTrackScale(passTrack),0)

 local reward=C.reward(passSelected)
 local claimed=d.Claims[tostring(passSelected)]==true
 local earned=xp>=passSelected*C.PassXP
 local details=sticker.edge(frame(panel,26,555,1248,77,passColors.Dark,12),2)
 local rewardLabel=reward.Kind=="Hero" and d.Owned.Orbit and "100 GEMS" or reward.Label
 text(details,string.format("TIER %02d  •  %s",passSelected,rewardLabel),16,6,792,32,21,palette.White,true)
 text(details,claimedCount.." / "..C.PassTiers.." CLAIMED",16,39,870,27,14,palette.Muted)
 local claimText=claimed and "CLAIMED" or (not owned and "PREMIUM REQUIRED" or (earned and "CLAIM REWARD" or ("EARN "..(passSelected*C.PassXP-xp).." MORE XP")))
 local claim=sticker.button(details,claimText,911,13,320,51,owned and earned and not claimed and palette.Green or sticker.Ice,function()
  local current=snapshot.Pass or {}
  local profile=snapshot.Data
  if not current.Owned then notice("Premium is required to claim season rewards"); return end
  if current.Checking or current.Prompting then notice("Please wait while your purchase is verified"); return end
  if profile.Claims[tostring(passSelected)] then notice("This reward has already been claimed"); return end
  if profile.XP<passSelected*C.PassXP then notice("Earn more season XP to claim this reward"); return end
  fire("Claim",{Tier=passSelected})
 end)
 claim.Name="ClaimPassReward"; claim.TextSize=19
 local groups=math.ceil(C.PassTiers/5)
 local groupWidth=1248/groups-9
 for group=1,groups do
  local first,last=(group-1)*5+1,math.min(group*5,C.PassTiers)
  local active=passSelected>=first and passSelected<=last
  local tab=sticker.button(panel,string.format("TIERS %02d–%02d",first,last),26+(group-1)*(groupWidth+12),646,groupWidth,40,active and palette.Gold or sticker.Ice,function()
   passSelected=first
   renderPass(d,(first-1)*stride)
  end)
  tab.Name="PassPage_"..group; tab.TextSize=15
 end
end
local function renderRanks(d)
 local rank,nextRank=C.rank(d.Rating)
 local current=sticker.glass(frame(content,1,0,838,127,rank.Color:Lerp(palette.Panel,.83),12),rank.Color)
 sticker.glyph(current,"Rank",17,17,82,rank.Color)
 text(current,rank.Name,115,10,340,43,34,rank.Color,true)
 text(current,d.Rating.." RP    /    "..d.Wins.." W    "..d.Losses.." L",116,57,360,26,17,palette.White,true)
 local target=nextRank and ((nextRank.Min-d.Rating).." RP TO "..nextRank.Name) or "HIGHEST RANK"
 text(current,target,462,56,349,26,16,palette.White,true).TextXAlignment=Enum.TextXAlignment.Right
 local progress=nextRank and (d.Rating-rank.Min)/(nextRank.Min-rank.Min) or 1
 frame(current,116,94,695,10,paper,5)
 if progress>0 then frame(current,116,94,695*progress,10,rank.Color,5) end
 text(content,"RANKED 1v1",2,150,322,36,26,palette.White,true)
 text(content,"Practice matches keep your rating unchanged.",330,154,507,29,15,palette.Muted).TextXAlignment=Enum.TextXAlignment.Right
 for i,r in ipairs(C.Ranks) do
  local active=r==rank
  local card=sticker.glass(frame(content,2+((i-1)%4)*212,202+math.floor((i-1)/4)*167,198,151,r.Color:Lerp(palette.Panel,active and .62 or .90),10),active and palette.White or r.Color)
  text(card,string.format("%02d",i),12,6,35,23,13,r.Color,true)
  sticker.glyph(card,"Rank",69,9,60,r.Color)
  if active then text(card,"YOU",143,5,44,24,13,palette.Green,true) end
  text(card,r.Name,4,73,190,34,20,palette.White,true).TextXAlignment=Enum.TextXAlignment.Center
  text(card,r.Min.."+ RP",6,110,186,25,15,r.Color,true).TextXAlignment=Enum.TextXAlignment.Center
 end
 local play=button(content,"PLAY MENU",639,369,198,151,palette.Green,function() openPage("Play") end)
 play.Name="OpenRanked"; play.TextSize=21
end
local function renderStyles(d)
 text(content,"SHARED STYLES",0,0,650,40,29,palette.White,true)
 local back=button(content,"TOWER ROSTER",670,2,156,36,palette.Card,function() openPage("Towers") end); back.Name="StyleBack"; back.TextSize=13
 text(content,"Default style for towers without a custom skin.",0,45,600,27,16,palette.Muted)
 text(content,d.Coins.." COINS",615,45,211,27,16,palette.Gold,true).TextXAlignment=Enum.TextXAlignment.Right
 for i,key in ipairs({"Classic","Neon","Sunset"}) do
  local def=C.TowerSkins[key]
  local card=sticker.glass(frame(content,(i-1)*280,97,268,426,def.Color:Lerp(palette.Panel,.82)),def.Color)
  sticker.title(card,key:upper(),16,15,235,36,27)
  viewport(card,9,65,250,254,"Bolt",false,key)
  local owned=C.ownsTowerSkin(d,"Bolt",key)
  local label=d.Skin==key and "EQUIPPED" or (owned and "EQUIP" or ((wardrobe.Confirm=="All/"..key and "CONFIRM  " or "")..wardrobe.price(def)))
  button(card,label,16,352,236,51,d.Skin==key and palette.Card or palette.Gold,function()
   if d.Skin~=key then wardrobe.commit(nil,key) end
  end).Name="Shared_"..key
 end
end
local shopScreen=frame(canvas,0,0,1440,900,Color3.fromRGB(10,28,51),0); shopScreen.Name="ShopScreen"; shopScreen.BackgroundTransparency=1; shopScreen.Visible=false
local function currencyNumber(value)
 local n=tostring(math.floor(value or 0)); local out=n:reverse():gsub("(%d%d%d)","%1,"):reverse()
 return out:sub(1,1)=="," and out:sub(2) or out
end
local function renderShop(d)
 shopScreen:ClearAllChildren()
 local shop=snapshot.Shop or {}; local offers=shop.Packs or {}; local busy=shop.Checking or shop.Prompting
 local panel=sticker.glass(frame(shopScreen,100,87,1240,631,palette.Panel,13),sticker.Sky)
 local header=sticker.gloss(frame(panel,5,5,1230,74,sticker.Sky,16),sticker.Sky)
 frame(header,0,70,1230,4,sticker.Sky,0)
 sticker.title(header,"CURRENCY SHOP",25,8,479,55,36)
 local close=sticker.button(header,"×",1171,13,49,46,sticker.Crimson,function() openPage("Home") end)
 close.Name="ShopBack"; close.TextSize=30; close.TextColor3=palette.White
 for i,item in ipairs({{Kind="Coins",Color=sticker.Lemon},{Kind="Gems",Color=sticker.Lilac}}) do
  local balance=sticker.edge(frame(header,685+(i-1)*237,17,219,39,item.Color,11),2)
  local label=text(balance,currencyNumber(d[item.Kind]).." "..item.Kind:upper(),8,0,203,39,16,paper,true)
  label.TextXAlignment=Enum.TextXAlignment.Center
 end
 text(panel,"COINS   /   TOWER SKINS",23,85,880,32,20,palette.Gold,true)
 text(panel,"GEMS   /   HEROES + PRISM SKINS",23,353,880,32,20,palette.Blue,true)
 for i,key in ipairs(C.CurrencyPackOrder or {}) do
  local pack=C.CurrencyPacks[key]; local offer=offers[key] or {}
  local coins=pack.Currency=="Coins"
  local accents=coins and {sticker.Lemon,sticker.Peach,palette.Gold} or {sticker.Sky,sticker.Lilac,sticker.Pink}
  local accent=accents[(i-1)%3+1]
  local x=23+((i-1)%3)*404; local y=i<=3 and 124 or 392
  local card=sticker.glass(frame(panel,x,y,386,216,accent:Lerp(palette.Panel,.78),10),accent)
  card.Name="CurrencyPack_"..key
  text(card,pack.Name:upper(),15,8,356,29,21,palette.White,true)
  local iconWell=frame(card,14,44,135,105,sticker.Cream,12); iconWell.BackgroundTransparency=.24
  local vp=Instance.new("ViewportFrame")
  vp.Position=UDim2.fromOffset(1,1); vp.Size=UDim2.fromOffset(133,103); vp.BackgroundTransparency=1
  vp.Ambient=Color3.fromRGB(205,220,235); vp.LightColor=Color3.new(1,1,1); vp.Parent=iconWell
  V.currencyPack(vp,key,Vector3.zero)
  local cam=Instance.new("Camera",vp); cam.FieldOfView=34; cam.CFrame=CFrame.lookAt(Vector3.new(12,10,-19),Vector3.new(0,2.7,0)); vp.CurrentCamera=cam
  text(card,currencyNumber(pack.Amount),165,45,210,48,36,accent,true)
  text(card,pack.Currency:upper(),168,93,199,22,15,palette.White,true)
  local configured=(offer.ProductId or pack.ProductId or 0)>0
  local checking=busy or offer.Checking
  local price=offer.PriceRobux or pack.PriceRobux
  text(card,checking and "CHECKING STORE" or (offer.Available and "FIXED PACK" or (configured and "STORE UNAVAILABLE" or "PLANNED PRICE")),168,117,204,25,11,palette.Muted,true)
  local label=checking and "PLEASE WAIT..." or (offer.Available and ("BUY / "..price.." ROBUX") or (configured and "CHECK AVAILABILITY" or (price.." ROBUX / OFFLINE")))
  local buy=sticker.button(card,label,14,161,358,42,offer.Available and not checking and palette.Green or sticker.Ice,function()
   local current=snapshot.Shop or {}; local currentOffer=(current.Packs or {})[key] or {}
   if snapshot.Queued or snapshot.Match then notice("Return to the lobby and leave matchmaking before buying currency"); return end
   if current.Checking or current.Prompting or currentOffer.Checking then notice("Please finish the current Roblox purchase prompt first"); return end
   if not currentOffer.Available then
    if (currentOffer.ProductId or pack.ProductId or 0)>0 then fire("Sync"); notice("Checking currency packs in the Roblox store")
    else notice("Currency packs are not on sale yet") end
    return
   end
   fire("BuyCurrency",{Key=key})
  end); buy.Name="BuyPack_"..key; buy.TextSize=18
 end
end
local function renderHelp()
 text(content,"Field manual",0,0,820,40,29,palette.White,true)
 local steps={
  {"BUILD","Place your hero on clear land. Tide Captain needs water. Keep towers off paths and away from cover."},
  {"UPGRADE & AIM","Tap a troop to upgrade, change its target or sell it. First aims at the enemy closest to its exit."},
  {"ECO & RUSH","Earn cash every "..C.IncomeInterval.." seconds. Send cheap packs to grow eco or save for a rush. Each pack takes one of "..C.SendQueueLimit.." slots."},
  {"BOOSTS","Tower Boost speeds up attacks. Bloon Boost speeds up your sends. Each has "..C.BoostCharges.." uses, "..C.BoostDuration.."s active and a separate "..C.BoostCooldown.."s cooldown."},
  {"HEROES & IDOLS","Heroes gain XP from rounds, pops and training. Ascend an Idol by sacrificing nearby towers. Check which ones you will lose before confirming."},
  {"COUNTERS","Use radar for camo. White resists ice and Black resists blasts. Watch for incoming rushes above the queue. Wait out a rival’s Tower Boost before a big send."},
 }
 for i,step in ipairs(steps) do
  local card=frame(content,0,54+(i-1)*80,826,72,palette.Card)
  text(card,step[1],14,6,188,60,16,palette.Gold,true)
  text(card,step[2],206,5,604,62,14,palette.Muted)
 end
end
local function renderSettings()
 preferences.Slider=nil
 text(content,"Settings",0,0,820,40,29,palette.White,true)
 text(content,"Adjust your audio and make the controls your own.",0,43,820,28,16,palette.Muted)
 for index,tab in ipairs({"Audio","Keybinds"}) do
  local control=button(content,tab:upper(),(index-1)*183,83,172,39,
   preferences.Tab==tab and palette.Gold or palette.Card,function()
    preferences.Tab=tab; preferences.Capture=nil; renderMenu()
   end)
  control.Name="Settings"..tab
 end
 if preferences.Tab=="Audio" then
  local card=frame(content,0,140,826,161,palette.Card)
  text(card,"Game volume",18,12,430,34,22,palette.White,true)
  local percent=text(card,"",654,12,154,34,24,palette.Gold,true)
  percent.TextXAlignment=Enum.TextXAlignment.Right
  local minus=button(card,"−",18,78,44,42,palette.Panel,function()
   preferences.volume(preferences.Value.Volume-.05,true)
  end); minus.Name="VolumeDown"
  local plus=button(card,"+",696,78,44,42,palette.Panel,function()
   preferences.volume(preferences.Value.Volume+.05,true)
  end); plus.Name="VolumeUp"
  local mute=button(card,"MUTE",750,78,58,42,palette.Panel,function()
   local volume=preferences.Value.Volume
   preferences.volume(volume>0 and 0 or (preferences.LastVolume or 1),true)
  end); mute.Name="VolumeMute"; mute.TextSize=11
  local hit=button(card,"",76,77,606,44,palette.Card,function() end)
  hit.Name="VolumeSlider"
  hit.Selectable=false; hit.AutoButtonColor=false
  local border=hit:FindFirstChildOfClass("UIStroke"); border.Transparency=1
  local track=frame(hit,11,18,584,8,palette.Line,4)
  local fill=frame(track,0,0,0,8,palette.Green,4)
  local knob=frame(hit,0,11,22,22,palette.White,11)
  text(card,"0%",18,130,90,18,12,palette.Muted)
  local maximum=text(card,"100%",718,130,90,18,12,palette.Muted)
  maximum.TextXAlignment=Enum.TextXAlignment.Right
  preferences.Slider={Hit=hit,Fill=fill,Knob=knob,Percent=percent,Mute=mute}
  hit.InputBegan:Connect(function(input)
   if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
    preferences.Drag=input
    preferences.slide(input.Position.X)
   end
  end)
  preferences.volume(preferences.Value.Volume,false)
  local effects=button(content,effectsOn and "VISUAL EFFECTS  /  FULL" or "VISUAL EFFECTS  /  LIGHT",
   0,323,826,54,palette.Card,function()
    preferences.Value.Effects=not preferences.Value.Effects
    preferences.apply(); preferences.persist(); renderMenu()
   end); effects.Name="SettingsEffects"
  button(content,"HOW TO PLAY  →",0,397,826,48,palette.Gold,function() openPage("How to play") end)
  return
 end
 for index,group in ipairs({"Troops & boosts","Bloon sends"}) do
  local control=button(content,group:upper(),(index-1)*239,140,228,34,
   preferences.Group==index and palette.Blue or palette.Card,function()
    preferences.Group=index; preferences.Capture=nil; renderMenu()
   end); control.Name="BindingGroup"..index; control.TextSize=13
 end
 local capture=preferences.Capture
 text(content,capture and ("Press a key for "..preferences.actionName(capture)..". Escape cancels. Backspace clears.")
  or "Choose a binding to edit it. Escape and Enter stay reserved for menu navigation.",
  0,185,826,42,14,capture and palette.Gold or palette.Muted)
 local actions={}
 for _,action in ipairs(C.ControlActions) do
  if (action.Id:sub(1,4)=="Send")== (preferences.Group==2) then table.insert(actions,action) end
 end
 local list=scrollArea(content,0,239,846,230,0,math.ceil(#actions/2)*58)
 list.Name="KeybindList"
 for index,action in ipairs(actions) do
  local row=frame(list,((index-1)%2)*418,math.floor((index-1)/2)*58,406,50,palette.Card,8)
  text(row,action.Name,13,5,239,40,15,palette.White,true)
  local control=button(row,capture==action.Id and "PRESS A KEY" or preferences.label(preferences.Value.Keybinds[action.Id]),
   264,7,130,36,capture==action.Id and palette.Gold or palette.Panel,function()
    preferences.Capture=action.Id; renderMenu()
   end)
  control.Name="Bind_"..action.Id; control.TextSize=13
 end
 local reset=button(content,"RESET KEYBINDS",0,488,218,40,palette.Card,function()
  preferences.Value.Keybinds=C.copySettings(nil).Keybinds
  preferences.Capture=nil
  preferences.persist(); renderMenu()
 end); reset.Name="ResetKeybinds"; reset.TextSize=13
end
renderMenu=function()
 content:ClearAllChildren(); panel.Visible=page~="Home"; panelTitle.Text=page:upper()
 content.Name=page=="Solo" and "SoloSetup" or "PageContent"
 menu.Visible=page~="Battle pass" and page~="Shop"; passScreen.Visible=page=="Battle pass"; shopScreen.Visible=page=="Shop"; modalShade.Visible=passScreen.Visible or shopScreen.Visible
 homeProfile.Visible=page=="Home"; feature.Visible=page=="Home"
 for name,control in pairs(navButtons) do
  local active=name==page or (name=="Towers" and (page=="Mastery" or page=="Tower styles")) or (name=="Play" and page=="Solo")
  sticker.edge(control.Button,active and 4 or 2,active and palette.White or control.Color)
  control.Button.BackgroundColor3=active and control.Color:Lerp(palette.Panel,.54) or palette.Panel
 end
 local d=snapshot.Data
 if not lobbyScene then lobbyScene=V.lobbyScene(workspace) end
 if not d then profileName.Text="CONNECTING..."; menu.Visible=true; passScreen.Visible=false; shopScreen.Visible=false; modalShade.Visible=false; return end
 if page=="Home" then wardrobe.feature(d) end
 profileName.Text=player.DisplayName
 local rank=C.rank(d.Rating); profileRank.Text=rank.Name.." • "..d.Rating.." RP • "..d.Wins.." WINS"
 coinBalance.Text=currencyNumber(d.Coins).." COINS"; gemBalance.Text=currencyNumber(d.Gems).." GEMS"; serverCount.Text=#Players:GetPlayers().." IN THIS SERVER"
 if page=="Play" then renderPlay(d) elseif page=="Solo" then renderSolo(d) elseif page=="Heroes" then renderHeroes(d) elseif page=="Towers" then renderTowers() elseif page=="Mastery" then wardrobe.render(d) elseif page=="Tower styles" then renderStyles(d) elseif page=="Enemies" then renderEnemies() elseif page=="Battle pass" then renderPass(d) elseif page=="Ranks" then renderRanks(d) elseif page=="Shop" then renderShop(d) elseif page=="Settings" then renderSettings() elseif page=="How to play" then renderHelp() end
end
local hud=frame(canvas,0,0,1440,900,palette.BG,0); hud.Name="BattleHUD"; hud.BackgroundTransparency=1; hud.Visible=false
-- Side rails leave the center clear for both arenas.
local updateHUD,sacrificePanel,pausePanel
local modifierButtons={}
local defenseRail=sticker.glass(frame(hud,16,90,184,790,palette.Panel),palette.Blue); defenseRail.Name="DefenseRail"; defenseRail.Active=true
local attackRail=sticker.glass(frame(hud,1172,100,252,780,palette.Panel),palette.Red); attackRail.Name="AttackRail"; attackRail.Active=true
local function healthCard(x,w,opponent)
 local card=sticker.glass(frame(hud,x,16,w,68,palette.Panel),opponent and palette.Red or palette.Blue)
 local initials=text(card,opponent and "AI" or "YOU",4,4,46,46,13,palette.Muted,true); initials.TextXAlignment=Enum.TextXAlignment.Center
 local avatar=Instance.new("ImageLabel"); avatar.Name="RobloxAvatar"; avatar.BackgroundTransparency=1; avatar.Position=UDim2.fromOffset(4,4); avatar.Size=UDim2.fromOffset(46,46); avatar.Parent=card
 local name=text(card,"",58,4,w-124,23,16,opponent and palette.Red or palette.White,true)
 local track=frame(card,58,36,w-128,10,palette.Card,5)
 local fill=frame(track,0,0,w-128,10,palette.Green,5)
 local lives=text(card,"",w-62,19,52,29,22,palette.White,true); lives.TextXAlignment=Enum.TextXAlignment.Right
 return card,name,lives,avatar,fill,w-128
end
local myCard,myName,myStats,myAvatar,myLifeFill,myLifeWidth=healthCard(192,344,false)
local opCard,opName,opStats,opAvatar,opLifeFill,opLifeWidth=healthCard(904,344,true)
preferences.RivalBoost=text(opCard,"",58,47,opLifeWidth,18,12,palette.Gold,true)
preferences.RivalBoost.Name="RivalTowerBoost"
local roundCard=sticker.glass(frame(hud,548,16,344,68,palette.Panel),palette.Gold); roundCard.Name="RoundStatus"
local roundLabel=text(roundCard,"BUILD PHASE",8,3,328,25,17,palette.Gold,true); roundLabel.TextXAlignment=Enum.TextXAlignment.Center
local timeLabel=text(roundCard,"",8,30,328,32,23,palette.Gold,true); timeLabel.TextXAlignment=Enum.TextXAlignment.Center
local hintPlate=frame(hud,284,836,872,44,palette.Panel); hintPlate.Name="PlacementHint"; hintPlate.BackgroundTransparency=.12
local hint=text(hintPlate,"",12,3,848,38,14,palette.White,true); hint.TextXAlignment=Enum.TextXAlignment.Center
-- Each accepted purchase owns one queue card, including repeated identical sends.
local queuePlate=sticker.glass(frame(hud,284,92,872,70,palette.Panel),sticker.Rim); queuePlate.Name="SendQueue"; queuePlate.Active=true
local queueHeading=text(queuePlate,"SEND QUEUE",10,2,183,20,12,palette.Muted,true)
local queueEmpty=text(queuePlate,"No sends queued",200,2,158,20,12,palette.Muted)
local queueItems=frame(queuePlate,10,24,852,40,palette.Panel,0); queueItems.Name="SendQueueItems"; queueItems.BackgroundTransparency=1; queueItems.ClipsDescendants=true
local queueView={Cards={},Slots={},Width=math.floor((852-(C.SendQueueLimit-1)*8)/C.SendQueueLimit)}
for i=1,C.SendQueueLimit do
 local slot=frame(queueItems,(i-1)*(queueView.Width+8),0,queueView.Width,40,palette.BG,6)
 slot.Name="SendSlot_"..i
 local number=text(slot,tostring(i),0,0,queueView.Width,40,14,palette.Muted,true)
 number.TextXAlignment=Enum.TextXAlignment.Center
 queueView.Slots[i]=slot
end
queueView.Alert=text(queuePlate,"",364,1,496,21,13,palette.Muted,true)
queueView.Alert.Name="RushStatus"; queueView.Alert.TextXAlignment=Enum.TextXAlignment.Right
function queueView.refreshAlert(m)
 local label=queueView.Alert
 label.Visible=m.Phase=="Battle" and not m.Result
 if not label.Visible then return end
 local rush=m.IncomingRush
 if rush then
  local parts={"INCOMING"}
  if rush.Boss then table.insert(parts,C.Balloons[rush.Boss].Name:upper())
  elseif rush.Tight then table.insert(parts,"TIGHT")
  elseif (rush.Count or 0)>=3 then table.insert(parts,rush.Count.." PACKS") end
  for _,flag in ipairs({"Camo","Regen","Fortified"}) do
   if rush[flag] then table.insert(parts,flag:upper()) end
  end
  if (rush.Boost or 0)>0 then table.insert(parts,"BOOST "..rush.Boost.."s") end
  label.Text=table.concat(parts,"  •  ")
  label.TextColor3=palette.Gold
 else
  local speed=C.sendSpeed(m.Round)
  label.Text=string.format("SEND SPEED  %.2f×",speed)
  if (m.RushDamage or 0)>0 then label.Text..="    •    LIVES TAKEN  "..m.RushDamage end
  label.TextColor3=palette.Muted
 end
end
local function refreshSendQueue(m)
 queueView.refreshAlert(m)
 local entries=m.SendQueue or {}; local alive={}
 local count=math.min(#entries,C.SendQueueLimit)
 local full=count==C.SendQueueLimit
 queueHeading.Text="SEND QUEUE  "..count.." / "..C.SendQueueLimit
 queueHeading.TextColor3=full and palette.Gold or palette.Muted
 queueEmpty.Text=full and "QUEUE FULL" or "No sends queued"
 queueEmpty.TextColor3=full and palette.Gold or palette.Muted
 queueEmpty.Visible=count==0 or full
 for i,slot in ipairs(queueView.Slots) do slot.Visible=i>count end
 for i=1,count do
  local entry=entries[i]
  local id=entry.Id; alive[id]=true
  local card=queueView.Cards[id]
  if not card then
   local panel=frame(queueItems,0,0,queueView.Width,40,palette.Card,6); panel.Name="SendBatch_"..id
   balloonIcon(panel,5,2,(C.Balloons[entry.Tier] or C.Balloons[1]).Color,10)
   card={Panel=panel,Name=text(panel,"",20,0,queueView.Width-25,17,12,palette.White,true),Detail=text(panel,"",5,16,queueView.Width-10,19,10,palette.Muted)}
   card.Name.TextWrapped=false; card.Name.TextTruncate=Enum.TextTruncate.AtEnd
   local track=frame(panel,5,36,queueView.Width-10,3,palette.Line,2)
   card.Progress=frame(track,0,0,0,3,palette.Green,2)
   queueView.Cards[id]=card
  end
  local active=entry.Status=="Sending"
  local waiting=entry.Status=="Waiting"
  local traits=entry.Flags or {}
  card.Panel.Position=UDim2.fromOffset((i-1)*(queueView.Width+8),0)
  card.Panel.BackgroundColor3=active and palette.Card or palette.BG
  card.Name.Text=(entry.Name or (C.Balloons[entry.Tier] and C.Balloons[entry.Tier].Name) or "Rush")..(traits.Camo and " C" or "")..(traits.Regen and " R" or "")..(traits.Fortified and " F" or "")
  card.Detail.Text=(entry.Remaining or entry.Count).."/"..entry.Count.." · "..(waiting and "WAITING" or (active and "SENDING" or "QUEUED"))
  card.Detail.TextColor3=waiting and palette.Gold or (active and palette.Green or palette.Muted)
  card.Progress.Size=UDim2.fromOffset((queueView.Width-10)*math.clamp(entry.Progress or 0,0,1),3)
 end
 for id,card in pairs(queueView.Cards) do if not alive[id] then card.Panel:Destroy(); queueView.Cards[id]=nil end end
end
sticker.title(defenseRail,"DEFENSE",12,4,161,28,21,palette.Blue)
local function clearPreview()
 if ghost then ghost:Destroy(); ghost=nil end
 if rangePart then rangePart:Destroy(); rangePart=nil end
end
function wardrobe.togglePlacement(kind)
 if chosen==kind then chosen=nil else chosen=kind end
 selected=nil
 clearPreview()
 if updateHUD then updateHUD() end
end
local function chooseHero()
 local m=snapshot.Match
 if not m or m.Result or m.Phase=="Loadout" then return end
 if m.HeroPlaced then fire("Ability"); return end
 wardrobe.togglePlacement("Hero")
end
local heroButton=button(defenseRail,"BUY HERO [H]",10,36,164,112,palette.Card,chooseHero); heroButton.TextTransparency=1; heroButton.Name="HeroDeploy"
sticker.edge(heroButton,2,palette.Gold)
local heroCardLabel=text(heroButton,"",82,18,76,70,13,palette.Gold,true); heroCardLabel.TextXAlignment=Enum.TextXAlignment.Center
local heroPortrait,heroPortraitKey
function wardrobe.syncPortrait(b,key,x,y,w,h)
 local current=b:FindFirstChild("OutfitPreview")
 local skin=C.skinFor(snapshot.Data,key)
 if current and current:GetAttribute("Outfit")==skin then return end
 if current then current:Destroy() end
 local vp=viewport(b,x,y,w,h,key,false,skin); vp.Name="OutfitPreview"
end
local towerButtons,towerLabels={},{}
for _,kind in ipairs(C.TowerOrder) do
 local def=C.Towers[kind]
 local b=button(defenseRail,"",10,36,78,92,palette.Card,function()
  wardrobe.togglePlacement(kind)
 end)
 b.Visible=false; b.TextTransparency=1
 sticker.edge(b,2,def.Color)
 local label=text(b,"",82,16,76,70,14,palette.White,true); label.TextXAlignment=Enum.TextXAlignment.Center
 towerButtons[kind]=b; towerLabels[kind]=label
end
function preferences.boostReady(m,kind)
 return m and m.Phase=="Battle" and not m.Result and (m[kind.."s"] or 0)>0
  and (m[kind.."Remaining"] or 0)<=0 and (m[kind.."ReadyIn"] or 0)<=0
end
function preferences.boost(kind)
 if preferences.boostReady(snapshot.Match,kind) and not pausePanel.Visible then fire(kind) end
end
function preferences.paintBoost(m,b,kind,label,binding,color)
 local charges=m[kind.."s"] or 0
 local active=m[kind.."Remaining"] or 0
 local cooldown=m[kind.."ReadyIn"] or 0
 local ready=preferences.boostReady(m,kind)
 local caption,progress
 if active>0 then
  caption="ACTIVE  "..math.ceil(active).."s"
  progress=active/C.BoostDuration
 elseif charges==0 then
  caption="DEPLETED"
 elseif cooldown>0 then
  caption="READY IN  "..math.ceil(cooldown).."s"
  progress=1-cooldown/C.BoostCooldown
 else
  caption=charges.." LEFT"
 end
 b.Text=label..(ready and preferences.hint(binding) or (progress and ("  "..charges.."/"..C.BoostCharges) or "")).."\n"..caption
 b.Active=ready; b.Selectable=ready; b.AutoButtonColor=ready
 b.BackgroundColor3=ready and color or palette.Card
 b.TextColor3=ready and paper or (active>0 and color or (charges>0 and palette.White or palette.Muted))
 local bar=b:FindFirstChild("TimerBar")
 if not bar then
  bar=frame(b,0,0,0,3,color,2); bar.Name="TimerBar"
  bar.Position=UDim2.new(0,8,1,-6)
 end
 bar.Visible=progress~=nil
 if progress then bar.Size=UDim2.fromOffset(math.floor((b.Size.X.Offset-16)*math.clamp(progress,0,1)),3) end
end
local towerBoost=button(defenseRail,"TOWER BOOST / 3",10,504,164,50,palette.Green,function() preferences.boost("TowerBoost") end); towerBoost.TextSize=14; towerBoost.TextWrapped=true; towerBoost.Name="TowerBoost"
local enemyBoost=button(attackRail,"ENEMY BOOST / 3",12,726,228,42,palette.Red,function() preferences.boost("EnemyBoost") end); enemyBoost.TextSize=14; enemyBoost.TextWrapped=true; enemyBoost.Name="EnemyBoost"
local inspect=frame(defenseRail,10,36,164,430,palette.Panel); inspect.Name="TroopInspector"
button(inspect,"BACK TO TROOPS",10,8,144,30,palette.Card,function() selected=nil; chosen=nil; if updateHUD then updateHUD() end end).TextSize=12
local inspectTitle=text(inspect,"CHOOSE A TROOP",10,48,144,44,16,palette.White,true)
local targetButton=button(inspect,"FIRST",10,100,144,32,palette.Card,function()
 local m=snapshot.Match; if not m or not selected then return end
 for _,t in ipairs(m.Towers) do if t.Id==selected then local index=table.find(C.TargetModes,t.TargetMode or "First") or 1; fire("Target",{Id=selected,Mode=C.TargetModes[index%#C.TargetModes+1]}) end end
end); targetButton.TextSize=13
local inspectInfo=text(inspect,"",10,140,144,64,12,palette.Muted)
local upgradeA=button(inspect,"POWER",10,218,144,48,palette.Green,function() if selected then fire("Upgrade",{Id=selected,Branch=1}) end end); upgradeA.TextWrapped=true
local upgradeB=button(inspect,"SPEED",10,276,144,48,palette.Green,function() if selected then fire("Upgrade",{Id=selected,Branch=2}) end end); upgradeB.TextWrapped=true
local sell=button(inspect,"SELL",10,334,144,38,palette.Red,function() if selected then fire("Sell",{Id=selected}); selected=nil end end)
local flight={Buttons={},Rendered=setmetatable({},{__mode="k"}),Next=0}
do
 local panel=frame(inspect,10,380,144,72,palette.Panel,0)
 panel.Name="SkywingFlightControls"
 panel.BackgroundTransparency=1
 panel.Visible=false
 flight.Panel=panel
 for index,mode in ipairs(C.FlightModes) do
  local label=mode=="Pursuit" and "PURSUE" or mode:upper()
  local control=button(panel,label,(index-1)*49,0,46,32,palette.Card,function()
   if not selected then return end
   if mode=="Hold" then
    flight.Picking=flight.Picking~=selected and selected or nil
   else
    flight.Picking=nil
    flight.LastId=nil
    fire("Flight",{Id=selected,Mode=mode})
   end
   if updateHUD then updateHUD() end
  end)
  control.Name="Flight"..mode
  control.TextSize=10
  flight.Buttons[mode]=control
 end
 flight.Help=text(panel,"",1,35,142,36,11,palette.Muted)
end
local trainHero=button(defenseRail,"TRAIN HERO",10,644,164,34,palette.Card,function()
 if not snapshot.Match or not snapshot.Match.HeroPlaced then notice("Place your hero on your island first"); return end
 fire("TrainHero")
end); trainHero.TextSize=12
local heroXPTrack=frame(defenseRail,10,628,164,6,palette.Line,4)
local heroXPFill=frame(heroXPTrack,0,0,0,6,palette.Gold,4)
local incomeLabel=text(defenseRail,"",10,690,164,40,12,palette.Muted,true)
local ecoTrack=frame(roundCard,12,61,320,4,palette.Line,3)
local ecoFill=frame(ecoTrack,0,0,0,4,palette.Green,3)
local ecoLabel=text(defenseRail,"",10,568,164,50,13,palette.Green,true)
local quit=button(defenseRail,"OPTIONS",10,742,164,36,palette.Card,function() pausePanel.Visible=true end)
local rushFlags={Camo=false,Fortified=false,Regen=false}
sticker.title(attackRail,"ATTACK",13,6,218,28,21,palette.Red)
for i,key in ipairs(C.ModifierOrder) do
 modifierButtons[key]=button(attackRail,key:upper(),12+(i-1)*76,42,70,38,palette.Card,function() rushFlags[key]=not rushFlags[key]; if updateHUD then updateHUD() end end); modifierButtons[key].TextSize=11; modifierButtons[key].Name=key:upper()
end
local nextSendLabel=text(attackRail,"",12,654,228,38,12,palette.Gold)
local sendPanel=scrollArea(attackRail,12,96,228,550,0,918); sendPanel.Name="EnemySends"; sendPanel.Active=true
local sendButtons,sendLabels={},{}
function preferences.send(tier)
 local m=snapshot.Match
 if not m or m.Result or m.Phase~="Battle" or pausePanel.Visible then return end
 if #(m.SendQueue or {})>=C.SendQueueLimit then return end
 if C.sendAvailability(tier,m.Round,rushFlags)~="Available" then return end
 local quote=C.enemyQuote(tier,1,rushFlags,m.Round)
 if m.Cash<quote.Cost then return end
 fire("Send",{Tier=tier,Packs=1,Modifiers=rushFlags})
end
for tier,d in ipairs(C.Balloons) do
 local b=button(sendPanel,"",((tier-1)%2)*116,math.floor((tier-1)/2)*102,108,94,palette.Card,function()
  local m=snapshot.Match; if not m or #(m.SendQueue or {})>=C.SendQueueLimit then return end
  fire("Send",{Tier=tier,Packs=1,Modifiers=rushFlags})
 end); b.TextTransparency=1
 local vp=Instance.new("ViewportFrame"); vp.Size=UDim2.fromOffset(38,40); vp.Position=UDim2.fromOffset(2,22); vp.BackgroundTransparency=1; vp.Ambient=Color3.new(.9,.9,.9); vp.LightColor=Color3.new(1,1,1); vp.Parent=b
 V.balloon(vp,tier,Vector3.zero)
 local cam=Instance.new("Camera",vp); cam.FieldOfView=32; cam.CFrame=CFrame.lookAt(d.Boss and Vector3.new(20,10,-26) or Vector3.new(6,4,-9),Vector3.zero); vp.CurrentCamera=cam
 sendLabels[tier]={Name=text(b,d.Name,6,3,59,19,13,palette.White,true),Key=text(b,"",66,3,36,19,9,palette.Muted,true),Mode=text(b,"",41,24,63,30,11,palette.Muted),Traits=text(b,"",43,49,60,12,10,palette.Gold,true),Cost=text(b,"",6,61,96,20,18,palette.Gold,true),Eco=text(b,"",6,80,96,12,11,palette.Green,true)}
 sendButtons[tier]=b
end
sacrificePanel=frame(hud,284,174,596,484,palette.Panel); sacrificePanel.Visible=false; sacrificePanel.Active=true
outline(sacrificePanel,palette.Gold)
local armedSacrifice=nil
local ascendToggle=button(inspect,"ASCEND IDOL",10,382,144,38,palette.Green,function() sacrificePanel.Visible=true; armedSacrifice=nil; if updateHUD then updateHUD() end end)
ascendToggle.Visible=false
text(sacrificePanel,"Ascend the Sunspire",20,15,500,38,28,palette.White,true)
button(sacrificePanel,"×",527,15,48,42,palette.Card,function() sacrificePanel.Visible=false; armedSacrifice=nil end)
local ascensionName=text(sacrificePanel,"",20,65,555,35,24,palette.Gold,true)
local ascensionCost=text(sacrificePanel,"",20,106,555,60,17,palette.Muted)
local ascensionGain=text(sacrificePanel,"",20,170,555,52,17,palette.Green,true)
local consumedScroll=Instance.new("ScrollingFrame"); consumedScroll.Position=UDim2.fromOffset(20,232); consumedScroll.Size=UDim2.fromOffset(555,153); consumedScroll.CanvasSize=UDim2.fromOffset(0,153); consumedScroll.BackgroundTransparency=1; consumedScroll.BorderSizePixel=0; consumedScroll.ScrollBarThickness=5; consumedScroll.Parent=sacrificePanel
local consumedList=text(consumedScroll,"",0,0,535,153,15,palette.Muted)
local confirmSacrifice=button(sacrificePanel,"REVIEW SACRIFICE",20,407,555,53,palette.Gold,function()
 local m=snapshot.Match; if not m or not selected then return end
 local tower
 for _,t in ipairs(m.Towers) do if t.Id==selected then tower=t end end
 local q=tower and tower.Sacrifice; if not q then return end
 if q.Value<q.Required then notice("Need $"..(q.Required-q.Value).." more nearby tower value"); return end
 if m.Cash<q.Fee then notice("Need $"..q.Fee.." match cash"); return end
 if armedSacrifice~=q.Key then armedSacrifice=q.Key; if updateHUD then updateHUD() end; return end
 fire("Sacrifice",{Id=selected,Confirm=true,QuoteKey=q.Key}); armedSacrifice=nil; sacrificePanel.Visible=false
end)
pausePanel=frame(hud,440,260,560,348,palette.Panel); pausePanel.Visible=false; pausePanel.Active=true; pausePanel.Name="BattleOptions"
text(pausePanel,"Battle options",24,16,512,42,30,palette.White,true)
text(pausePanel,"The match keeps running while this menu is open.",24,66,512,32,15,palette.Muted)
local surrenderConfirm=false
local surrenderButton
button(pausePanel,"KEEP PLAYING",24,122,512,64,palette.Green,function() pausePanel.Visible=false; surrenderConfirm=false; surrenderButton.Text="SURRENDER" end)
surrenderButton=button(pausePanel,"SURRENDER",24,208,512,56,palette.Red,function()
 if not surrenderConfirm then surrenderConfirm=true; surrenderButton.Text="CONFIRM SURRENDER"; return end
 fire("Lobby"); pausePanel.Visible=false; surrenderConfirm=false; surrenderButton.Text="SURRENDER"
end)
local resultOverlay=frame(canvas,0,0,1440,900,palette.BG,0); resultOverlay.BackgroundTransparency=.15; resultOverlay.Visible=false
local resultCard=sticker.glass(frame(resultOverlay,350,166,740,568,palette.Panel,16),sticker.Lilac)
local resultTitle=sticker.title(resultCard,"VICTORY",30,15,680,66,50,palette.Green); resultTitle.TextXAlignment=Enum.TextXAlignment.Center
local resultDetail=text(resultCard,"",35,84,670,62,19,palette.Muted); resultDetail.TextXAlignment=Enum.TextXAlignment.Center
local resultRewards=text(resultCard,"",35,152,670,68,24,palette.Gold,true); resultRewards.TextXAlignment=Enum.TextXAlignment.Center
wardrobe.Results=frame(resultCard,30,235,680,205,palette.BG,10)
function wardrobe.outcome(m,r)
 local panel=wardrobe.Results
 if wardrobe.LastResult==m.Id then return end
 wardrobe.LastResult=m.Id
 panel:ClearAllChildren()
 text(panel,"TOWER MASTERY",15,9,235,28,18,sticker.Lilac,true)
 local bonus={}
 if (r.MasteryCoins or 0)>0 then table.insert(bonus,"+"..r.MasteryCoins.." COINS") end
 if (r.MasteryGems or 0)>0 then table.insert(bonus,"+"..r.MasteryGems.." GEMS") end
 if #bonus>0 then text(panel,table.concat(bonus,"   ").." INCLUDED",240,9,423,28,13,palette.Gold,true).TextXAlignment=Enum.TextXAlignment.Right end
 for i,kind in ipairs(m.Loadout or C.DefaultLoadout) do
  local xp=wardrobe.xp(snapshot.Data,kind)
  local amount=(r.Mastery or {})[kind] or 0
  local key=(r.Unlocked or {})[kind]
  local row=frame(panel,13,40+(i-1)*53,654,47,palette.Panel,5)
  text(row,C.Towers[kind].Name,11,2,162,41,15,palette.White,true)
  frame(row,176,19,150,8,paper,4)
  if xp>0 then frame(row,176,19,150*xp/C.MasteryMax,8,C.Towers[kind].Color,4) end
  text(row,"+"..amount.." XP",340,2,89,41,14,amount>0 and palette.Green or palette.Muted,true)
  text(row,key and ("NEW  /  "..C.skinName(kind,key)) or (xp==C.MasteryMax and "MAX LEVEL" or ("LV "..C.masteryLevel(xp).."    "..xp.." / "..C.MasteryMax)),427,2,214,41,14,key and palette.Gold or palette.Muted,true).TextXAlignment=Enum.TextXAlignment.Right
 end
end
button(resultCard,"RETURN TO HANGAR",45,467,650,65,palette.Green,function() fire("Lobby"); selected=nil; chosen=nil end)
-- Both match modes reveal the map before troops are confirmed.
local draft=frame(canvas,0,0,1440,900,palette.BG,0); draft.Name="MapSelection"; draft.Active=true; draft.Visible=false
text(draft,"MATCH FOUND / MAP REVEAL",36,84,950,48,34,palette.White,true)
local draftTimer=text(draft,"",1010,90,394,36,23,palette.Gold,true); draftTimer.TextXAlignment=Enum.TextXAlignment.Right
local mapCard=sticker.glass(frame(draft,36,160,650,560,palette.Panel),palette.Blue)
local draftMapName=text(mapCard,"",20,14,610,40,29,palette.White,true)
local draftMapView=Instance.new("ViewportFrame"); draftMapView.Name="DraftMapPreview"; draftMapView.BackgroundTransparency=1; draftMapView.Position=UDim2.fromOffset(12,70); draftMapView.Size=UDim2.fromOffset(626,360); draftMapView.Ambient=Color3.new(.8,.8,.8); draftMapView.LightColor=Color3.new(1,1,1); draftMapView.Parent=mapCard
local draftMapInfo=text(mapCard,"",20,446,610,93,18,palette.Muted)
local choiceCard=sticker.glass(frame(draft,710,160,694,560,palette.Panel),sticker.Lilac)
text(choiceCard,"YOUR BATTLE TEAM",20,14,654,39,29,palette.White,true)
local draftStatus=text(choiceCard,"",20,55,654,28,15,palette.Muted)
local selectionId,selectionMap,selectionModel,selectionDraft
local activeDraftSlot=1
local deckButtons,deckLabels,deckPortraits,deckKeys={},{},{},{}
local deckHeroPortrait,deckHeroKey
local draftButtons,draftLabels={},{}
local refreshDraft
local heroDeck=sticker.glass(frame(choiceCard,20,96,156,112,palette.Card),palette.Gold)
local heroDeckLabel=text(heroDeck,"HERO",4,86,148,22,12,palette.Gold,true); heroDeckLabel.TextXAlignment=Enum.TextXAlignment.Center
for slot=1,3 do
 local b=button(choiceCard,"",20+slot*166,96,156,112,palette.Card,function()
  local m=snapshot.Match; if m and not m.Ready then activeDraftSlot=slot; refreshDraft(m) end
 end); b.Name="LoadoutSlot"..slot
 deckLabels[slot]=text(b,"",4,86,148,22,12,palette.White,true); deckLabels[slot].TextXAlignment=Enum.TextXAlignment.Center
 deckButtons[slot]=b
end
wardrobe.Coverage=text(choiceCard,"",20,215,654,28,14,palette.Muted,true)
wardrobe.Coverage.Name="TowerCoverage"
function wardrobe.updateCoverage()
 local coverage=C.towerCoverage(selectionDraft)
 local line=wardrobe.Coverage
 line.TextColor3=palette.Gold
 if not coverage.Lead then line.Text="No tower can pop Lead. Try Venom Lab before round 10."
 elseif not coverage.Zebra then line.Text="No tower can pop Zebra. Try Bolt Ranger or Tesla Spire."
 elseif not coverage.Purple then line.Text="No tower can pop Purple. Try Bolt Ranger or Boom Cannon."
 elseif not coverage.DDT then line.Text="No tower can hit DDTs. Try Tesla Spire or Venom Lab with radar."
 elseif not coverage.Camo then
  line.Text="Camo starts in round 12. Upgrade an attacking tower to Speed II."
  line.TextColor3=palette.Blue
 else
  line.Text="Your towers cover Lead, Purple and Zebra and start with camo detection."
  line.TextColor3=palette.Green
 end
end
do
local columns=math.ceil(#C.TowerOrder/2)
local stride=math.floor(660/columns)
for i,key in ipairs(C.TowerOrder) do
 local width=stride-8
 local b=button(choiceCard,"",20+((i-1)%columns)*stride,250+math.floor((i-1)/columns)*142,width,132,palette.Card,function()
  local m=snapshot.Match; if not m or m.Phase~="Loadout" or m.Ready then return end
  local slot=table.find(selectionDraft,key)
  if slot then activeDraftSlot=slot
  else selectionDraft[activeDraftSlot]=key; activeDraftSlot=activeDraftSlot%3+1 end
  refreshDraft(m)
 end); b.Name="Draft_"..key
 sticker.edge(b,2,C.Towers[key].Color)
 local label=text(b,"",4,95,width-8,33,12,palette.White,true); label.TextXAlignment=Enum.TextXAlignment.Center
 draftButtons[key]=b; draftLabels[key]=label
end
end
local draftReady=button(draft,"READY / LOCK TROOPS",710,744,694,64,palette.Green,function()
 local m=snapshot.Match; if not m or m.Phase~="Loadout" or m.Ready then return end
 if #selectionDraft~=3 then notice("Choose exactly three different troops first"); return end
 fire("LockLoadout",{MatchId=m.Id,Loadout=selectionDraft})
end); draftReady.Name="LockTroops"; draftReady.TextSize=23
button(draft,"LEAVE MATCH",36,744,260,64,palette.Card,function()
 local m=snapshot.Match; if m and m.Phase=="Loadout" then fire("CancelSelection",{MatchId=m.Id}) end
end)
refreshDraft=function(m)
 if selectionId~=m.Id then selectionId=m.Id; selectionDraft=C.copyLoadout(m.Loadout); activeDraftSlot=1 end
 if m.Ready then selectionDraft=C.copyLoadout(m.Loadout) end
 wardrobe.updateCoverage()
 if selectionMap~=m.Map then
  if selectionModel then selectionModel:Destroy() end
  selectionModel=V.mapPreview(draftMapView,m.Map); selectionMap=m.Map
  if draftMapView.CurrentCamera then draftMapView.CurrentCamera:Destroy() end
  local cam=Instance.new("Camera"); cam.FieldOfView=43; cam.CFrame=CFrame.lookAt(Vector3.new(75,180,172),Vector3.new(0,0,0)); cam.Parent=draftMapView; draftMapView.CurrentCamera=cam
 end
 local map=C.Maps[m.Map]
 draftMapName.Text=map.Name:upper()
 local waterCount=#(map.Water or {})+#(map.WaterRects or {})
 draftMapInfo.Text=map.RouteLength.."-stud route / "..map.Difficulty.."\n"..waterCount..(waterCount==1 and " water zone / Cover blocks firing lines." or " water zones / Cover blocks firing lines.").."\nHero: "..C.Heroes[m.Hero].Name.." / Rival: "..m.Opponent
 draftTimer.Text="SELECT TROOPS / "..m.Time.."s"
 draftStatus.Text=m.Ready and "LOADOUT LOCKED / Waiting for your rival" or ("Pick a tower for slot "..activeDraftSlot.."   /   "..(m.OpponentReady and "Rival is ready" or "Rival is choosing"))
 draftReady.Text=m.Ready and "WAITING FOR RIVAL" or (#selectionDraft==3 and "READY / LOCK THREE TROOPS" or "CHOOSE THREE TROOPS")
 draftReady.BackgroundColor3=m.Ready and palette.Card or palette.Green; draftReady.TextColor3=m.Ready and palette.White or paper
 if deckHeroKey~=m.Hero then
  if deckHeroPortrait then deckHeroPortrait:Destroy() end
  deckHeroPortrait=viewport(heroDeck,16,0,124,86,m.Hero,true); deckHeroKey=m.Hero
 end
 heroDeckLabel.Text="HERO / "..C.Heroes[m.Hero].Name
 for slot,b in ipairs(deckButtons) do
  local key=selectionDraft[slot]
  local outfit=key.."/"..C.skinFor(snapshot.Data,key)
  if deckKeys[slot]~=outfit then
   if deckPortraits[slot] then deckPortraits[slot]:Destroy() end
   deckPortraits[slot]=viewport(b,16,0,124,86,key,false); deckKeys[slot]=outfit
  end
  b.BackgroundColor3=slot==activeDraftSlot and not m.Ready and palette.Gold or palette.Card
  deckLabels[slot].Text=slot..". "..C.Towers[key].Name
  deckLabels[slot].TextColor3=slot==activeDraftSlot and not m.Ready and paper or palette.White
 end
 for key,b in pairs(draftButtons) do
  wardrobe.syncPortrait(b,key,2,2,b.Size.X.Offset-4,90)
  local slot=table.find(selectionDraft,key); local def=C.Towers[key]
  b.BackgroundColor3=slot and palette.Panel or palette.Card
  draftLabels[key].Text=(slot and ("IN SLOT "..slot) or def.Name).."\n$"..def.Cost
  draftLabels[key].TextColor3=slot and palette.Gold or palette.White
 end
end
local function number(value) return (string.format("%.1f",value):gsub("%.0$","")) end
local function signed(value) return (value>=0 and "+" or "")..number(value) end
local function getTower()
 local m=snapshot.Match
 if not m or not selected then return nil end
 for _,t in ipairs(m.Towers) do if t.Id==selected then return t end end
 return nil
end
updateHUD=function()
 local m=snapshot.Match; if not m then return end
 refreshSendQueue(m)
 -- Each rival's controls follow their own territory, including the second seat.
 defenseRail.Position=UDim2.fromOffset(m.Side==2 and 1240 or 16,90)
 attackRail.Position=UDim2.fromOffset(m.Side==2 and 16 or 1172,100)
 myCard.Position=UDim2.fromOffset(m.Side==2 and 904 or 192,16)
 opCard.Position=UDim2.fromOffset(m.Side==2 and 192 or 904,16)
 sacrificePanel.Position=UDim2.fromOffset(m.Side==2 and 560 or 284,174)
 myName.Text=m.Username or player.DisplayName
 myStats.Text=tostring(math.ceil(m.Lives))
 preferences.RivalBoost.Visible=m.Phase=="Battle" and (m.OpponentTowerBoostRemaining or 0)>0
 preferences.RivalBoost.Text=preferences.RivalBoost.Visible and ("TOWER BOOST  "..m.OpponentTowerBoostRemaining.."s") or ""
 opName.Text=m.OpponentUsername or m.Opponent; opStats.Text=tostring(math.ceil(m.OpponentLives))
 myAvatar.Image=(m.UserId or player.UserId)>0 and ("rbxthumb://type=AvatarHeadShot&id="..(m.UserId or player.UserId).."&w=150&h=150") or ""
 opAvatar.Image=(m.OpponentUserId or 0)>0 and ("rbxthumb://type=AvatarHeadShot&id="..m.OpponentUserId.."&w=150&h=150") or ""
 local lifeFraction=math.clamp(m.Lives/math.max(1,m.LifeCap or C.StartLives),0,1)
 local opLifeFraction=math.clamp(m.OpponentLives/math.max(1,m.OpponentLifeCap or C.StartLives),0,1)
 myLifeFill.Size=UDim2.fromOffset(myLifeWidth*lifeFraction,10); myLifeFill.BackgroundColor3=palette.Red:Lerp(palette.Green,lifeFraction)
 opLifeFill.Size=UDim2.fromOffset(opLifeWidth*opLifeFraction,10); opLifeFill.BackgroundColor3=palette.Red:Lerp(palette.Green,opLifeFraction)
 roundLabel.Text=m.Phase=="Build" and "BUILD / "..m.Time.."s" or ("ROUND "..m.Round.." / "..C.MaxRounds.."   ·   "..m.Time.."s")
 timeLabel.Text="$"..m.Cash.."   /   ECO "..number(m.Eco)
 local level=m.HeroLevel or 1
 local heroKey=preferences.label(preferences.Value.Keybinds.Hero)
 local abilityKey=preferences.label(preferences.Value.Keybinds.Ability)
 heroButton.Text=m.HeroPlaced and (C.Heroes[m.Hero].Name.." LV "..level.." ["..abilityKey.."]") or ("BUY HERO ["..heroKey.."]")
 heroCardLabel.Text=C.Heroes[m.Hero].Name.."\n"..(m.HeroPlaced and ("LV "..level.."\n"..(m.Ability>0 and (m.Ability.."s") or ("["..abilityKey.."]"))) or ("$"..(m.HeroCost or C.Heroes[m.Hero].MatchCost).."\n["..heroKey.."] BUY"))
 heroButton.BackgroundColor3=chosen=="Hero" and palette.Green or palette.Card
 heroCardLabel.TextColor3=chosen=="Hero" and paper or palette.Gold
 if heroPortraitKey~=m.Hero then if heroPortrait then heroPortrait:Destroy() end; heroPortrait=viewport(heroButton,1,5,76,90,m.Hero,true); heroPortraitKey=m.Hero end
 preferences.paintBoost(m,towerBoost,"TowerBoost","TOWER BOOST","TowerBoost",palette.Green)
 preferences.paintBoost(m,enemyBoost,"EnemyBoost","BLOON BOOST","BloonBoost",palette.Red)
 heroXPFill.Size=UDim2.fromOffset(level>=20 and 164 or 164*math.clamp((m.HeroXP or 0)/(m.HeroXPNeeded or C.heroXPNeeded(level)),0,1),6)
 trainHero.Text=not m.HeroPlaced and "PLACE HERO FIRST" or (level>=20 and "HERO LEVEL 20 • MAX" or ("TRAIN HERO • $"..(m.HeroTrainCost or C.heroTrainingCost(level))))
 trainHero.TextColor3=m.HeroPlaced and palette.White or palette.Muted
 incomeLabel.Text=m.FarmCount.." FARMS • EARNED $"..m.FarmEarned..(m.Haste>0 and " • OVERDRIVE "..m.Haste.."s" or (m.Shield>0 and " • SHIELD "..m.Shield.."s" or ""))
 ecoFill.Size=UDim2.fromOffset(320*math.clamp(1-m.IncomeIn/C.IncomeInterval,0,1),4)
 ecoLabel.Text="ECO "..number(m.Eco).." • $"..(m.EcoPayout or m.Eco).." / 6s\n"..(m.Phase=="Build" and "STARTS IN ROUND 1" or ("NEXT PAYOUT "..string.format("%.1f",m.IncomeIn).."s"))
 hintPlate.Visible=chosen~=nil
 if chosen then hint.Text="PLACE "..(chosen=="Hero" and C.Heroes[m.Hero].Name or C.Towers[chosen].Name):upper().."  •  Tap the card again to cancel" end
 local sendRow,nextRound,nextName=0,math.huge,nil
 local queueFull=#(m.SendQueue or {})>=C.SendQueueLimit
 local displayRound=math.max(1,m.Round)
 for _,tier in ipairs(C.SendOrder) do
  local d=C.Balloons[tier]
  local q=C.enemyQuote(tier,1,rushFlags,displayRound)
  local availability=C.sendAvailability(tier,displayRound,rushFlags)
  local baseAvailability=C.sendAvailability(tier,displayRound,{})
  local unlocked=m.Phase=="Battle" and availability=="Available"
  local b=sendButtons[tier]; b.Visible=baseAvailability=="Available"
  b.Active=not queueFull; b.Selectable=not queueFull; b.AutoButtonColor=not queueFull
  b.BackgroundColor3=queueFull and palette.BG or palette.Card
  b.Text=d.Name.."\n"..q.Mode.." ×"..q.Count.."\n"..(unlocked and ("$"..q.Cost.." "..signed(q.Eco)) or ("ROUND "..q.Round))
  b.TextColor3=unlocked and (m.Cash>=q.Cost and palette.White or palette.Red) or palette.Muted
  local labels=sendLabels[tier]
  labels.Name.TextColor3=queueFull and palette.Muted or palette.White
  labels.Key.Text=preferences.hint("Send"..tier)
  labels.Key.TextXAlignment=Enum.TextXAlignment.Right
  labels.Key.TextWrapped=false
  labels.Mode.Text=q.Mode.."\n×"..q.Count
  labels.Cost.Text=unlocked and ("$"..q.Cost) or ("ROUND "..q.Round); labels.Cost.TextSize=18
  labels.Cost.TextColor3=m.Cash<q.Cost and palette.Red or palette.Gold
  labels.Eco.Text=signed(q.Eco).." eco"; labels.Eco.TextColor3=q.Eco<0 and palette.Red or palette.Green
  local applied=q.Groups[1].Flags; labels.Traits.Text=(applied.Camo and "C " or "")..(applied.Regen and "R " or "")..(applied.Fortified and "F" or "")
  if b.Visible then b.Position=UDim2.fromOffset((sendRow%2)*116,math.floor(sendRow/2)*102); sendRow+=1 end
  if d.Round>displayRound and d.Round<nextRound then nextRound=d.Round; nextName=d.Name end
 end
 nextSendLabel.Text=nextName and ("NEXT: "..nextName.." / ROUND "..nextRound) or ""
 sendPanel.CanvasSize=UDim2.fromOffset(0,math.max(510,math.ceil(sendRow/2)*102))
 for key,b in pairs(modifierButtons) do
  b.Text=key:upper().."\n"..(rushFlags[key] and "ON" or ("R"..C.Modifiers[key].Round))
  b.TextSize=11; b.BackgroundColor3=rushFlags[key] and palette.Green or palette.Card; b.TextColor3=rushFlags[key] and paper or palette.White
 end
 for kind,b in pairs(towerButtons) do
  local slot=table.find(m.Loadout or C.DefaultLoadout,kind)
  b.Visible=slot~=nil and not selected
  if slot then wardrobe.syncPortrait(b,kind,1,5,76,90); b.Position=UDim2.fromOffset(10,156+(slot-1)*112); b.Size=UDim2.fromOffset(164,104); b.Text=preferences.label(preferences.Value.Keybinds["Troop"..slot])..". "..(C.Towers[kind].Short or kind).." $"..C.Towers[kind].Cost; towerLabels[kind].Text=preferences.label(preferences.Value.Keybinds["Troop"..slot])..". "..(C.Towers[kind].Short or kind).."\n$"..C.Towers[kind].Cost end
  b.BackgroundColor3=chosen==kind and palette.Green or C.Towers[kind].Color:Lerp(palette.Panel,.75); b.TextColor3=chosen==kind and paper or palette.White; towerLabels[kind].TextColor3=chosen==kind and paper or palette.White end
 local t=getTower()
 local wing=t and t.FlightMode
 if flight.Picking~=selected then flight.Picking=nil end
 inspect.Visible=t~=nil
 inspect.Size=UDim2.fromOffset(164,wing and 455 or 430)
 flight.Panel.Visible=wing~=nil
 if wing then
  for mode,control in pairs(flight.Buttons) do
   local active=(flight.Picking and mode=="Hold") or (not flight.Picking and wing==mode)
   control.BackgroundColor3=active and palette.Gold or palette.Card
   control.TextColor3=active and paper or palette.White
  end
  flight.Help.Text=flight.Picking and "Tap or click a spot on your island."
   or (wing=="Follow" and "Point or tap on your island while selected."
   or (wing=="Pursuit" and "Chasing bloons on your lane." or "Holding position. Pick Hold to move."))
 end
 heroButton.Position=UDim2.fromOffset(10,wing and 500 or (t and 480 or 36))
 heroButton.Size=UDim2.fromOffset(164,t and 70 or 112)
 heroCardLabel.Position=UDim2.fromOffset(82,t and 8 or 18); heroCardLabel.Size=UDim2.fromOffset(76,t and 52 or 70)
 if heroPortrait then heroPortrait.Size=UDim2.fromOffset(76,t and 60 or 90) end
 towerBoost.Position=UDim2.fromOffset(10,wing and 580 or (t and 568 or 504))
 towerBoost.Size=UDim2.fromOffset(164,wing and 42 or 50)
 ecoLabel.Visible=t==nil
 targetButton.Visible=t~=nil and not C.Towers[t.Kind].Farm; if t then targetButton.Text=(t.TargetMode or "First"):upper().."  >" end
 upgradeA.Visible=t~=nil; upgradeB.Visible=t~=nil; sell.Visible=t~=nil
 if t then
  local stats=C.stats(t.Kind,t.A,t.B,t.Ascension,t.Bonus); local h=C.heroStats(m.Hero,m.HeroLevel or 1)
  if m.HeroPlaced then stats.Range+=h.RangeAura; stats.Damage*=h.DamageAura; stats.Farm*=h.FarmAura end
  inspectTitle.Text=C.Towers[t.Kind].Name..(C.seesCamo(t.Kind,t.B,t.Ascension) and " • RADAR" or "").." • "..t.Pops.." pops"
  inspectInfo.Text=C.Towers[t.Kind].Farm and ("$"..math.floor(stats.Farm).." / "..string.format("%.1f",stats.Cooldown).."s • earned $"..t.Earned) or string.format("%.1f dmg / %.2fs • range %d • pierce %d",stats.Damage,stats.Cooldown,stats.Range,stats.Pierce)
  inspectInfo.Text..="\nInvested $"..t.Spent.." • Sell value $"..t.SellValue
  upgradeA.Text=(t.A>=3 or t.A+t.B>=5) and (t.Kind=="Farm" and "YIELD MAX" or "POWER MAX") or ((t.Kind=="Farm" and "YIELD " or "POWER ")..t.A.."/3\n"..C.upgradeName(t.Kind,1,t.A+1):upper().."\n$"..C.upgradeCost(t.Kind,1,t.A))
  upgradeB.Text=(t.B>=3 or t.A+t.B>=5) and (t.Kind=="Farm" and "HARVEST MAX" or "SPEED MAX") or ((t.Kind=="Farm" and "HARVEST " or "SPEED ")..t.B.."/3\n"..C.upgradeName(t.Kind,2,t.B+1):upper().."\n$"..C.upgradeCost(t.Kind,2,t.B))
  for branch,b in ipairs({upgradeA,upgradeB}) do
   local level=branch==1 and t.A or t.B
   local capped=level>=3 or t.A+t.B>=5
   local affordable=not capped and m.Cash>=C.upgradeCost(t.Kind,branch,level)
   b.BackgroundColor3=affordable and palette.Green or palette.Panel
   b.TextColor3=capped and palette.Muted or (affordable and paper or palette.Red)
  end
  upgradeA.TextSize=12; upgradeB.TextSize=12; sell.Text="SELL $"..t.SellValue; sell.TextSize=12
 elseif chosen and chosen~="Hero" then inspectTitle.Text=C.Towers[chosen].Name; inspectInfo.Text=C.Towers[chosen].Description.." • green preview = valid" else inspectTitle.Text="CHOOSE A TOWER"; inspectInfo.Text="Build a balanced defense. Send balloons to boost income." end
 ascendToggle.Visible=t~=nil and C.Towers[t.Kind].Sacrifice==true
 if t and C.Towers[t.Kind].Sacrifice then
  local q=t.Sacrifice
  ascendToggle.Text=q and ("ASCEND • "..q.Name) or "SOLAR SOVEREIGN • FINAL FORM"
  if q then
   if armedSacrifice and armedSacrifice~=q.Key then armedSacrifice=nil end
   ascensionName.Text=q.Name
   ascensionCost.Text="$"..q.Fee.." cash + at least $"..q.Required.." in nearby towers.\n"..q.Count.." towers found • $"..q.Value.." value • "..C.SacrificeRadius.."-stud radius"
   ascensionGain.Text=string.format("%.1f damage / %.2fs • range %d • radar",q.Stats.Damage,q.Stats.Cooldown,q.Stats.Range)
   local lines={"THESE TOWERS WILL BE CONSUMED:"}
   for _,item in ipairs(q.Consumed) do table.insert(lines,item.Name.." • $"..item.Value) end
   consumedList.Text=table.concat(lines,"\n"); local height=math.max(153,#lines*22); consumedList.Size=UDim2.fromOffset(535,height); consumedScroll.CanvasSize=UDim2.fromOffset(0,height)
   confirmSacrifice.Text=armedSacrifice==q.Key and ("CONFIRM • SACRIFICE "..q.Count.." TOWERS") or "REVIEW SACRIFICE"
   confirmSacrifice.Visible=true
  else
   ascensionName.Text="SOLAR SOVEREIGN"; ascensionCost.Text="This Idol has reached its final form."
   ascensionGain.Text="Its solar attacks detect camo and pierce all damage immunities."
   consumedList.Text="Sell value: $"..t.SellValue; consumedList.Size=UDim2.fromOffset(535,153); consumedScroll.CanvasSize=UDim2.fromOffset(0,153); consumedScroll.CanvasPosition=Vector2.new(0,0); confirmSacrifice.Visible=false
  end
 else sacrificePanel.Visible=false; armedSacrifice=nil end
 local r=m.Result
 resultOverlay.Visible=r~=nil
 if r then
  wardrobe.outcome(m,r)
  resultTitle.Text=r.Title; resultTitle.TextColor3=r.Title=="DEFEAT" and palette.Red or palette.Green
  resultDetail.Text=r.Reason.."\n"..(r.Ranked and ((r.RatingDelta>=0 and "+" or "")..r.RatingDelta.." RP  •  "..C.rank(snapshot.Data.Rating).Name) or "Solo practice complete")
  if m.RushDamage and m.RivalRushDamage then
   resultDetail.Text..="   •   Sends took "..m.RushDamage.." lives, rival took "..m.RivalRushDamage
  end
  resultRewards.Text="+"..r.Coins.." COINS   +"..r.Gems.." GEMS\n+"..r.XP.." SEASON XP"
  clearPreview(); sacrificePanel.Visible=false; ascendToggle.Visible=false
 end
end
local lastMenuKey=""
root.State.OnClientEvent:Connect(function(data)
 if data.Notice then notice(data.Notice); return end
 local previous=snapshot.Match
 snapshot=data
 if data.Data and not preferences.Ready then
  preferences.Value=C.copySettings(data.Data.Settings)
  preferences.Ready=true
  preferences.volume(preferences.Value.Volume,false)
 end
 local m=data.Match
 if m then preferences.Capture=nil end
 -- Returning from a match must close the previous solo/ranked drawer even
 -- when cancellation left the serialized profile unchanged.
 if previous and not m then
  page="Home"; lastMenuKey=""; wardrobe.Confirm=nil
  surrenderConfirm=false; surrenderButton.Text="SURRENDER"
 end
 menu.Visible=not m and page~="Battle pass" and page~="Shop"; passScreen.Visible=not m and page=="Battle pass"; shopScreen.Visible=not m and page=="Shop"; modalShade.Visible=passScreen.Visible or shopScreen.Visible; backdrop.Visible=not m or m.Phase=="Loadout"; hud.Visible=m~=nil and m.Phase~="Loadout"; draft.Visible=m~=nil and m.Phase=="Loadout"
 local map=C.Maps[m and m.Map or (data.Data and data.Data.Map)] or C.Maps.SkyGarden
 local lighting=game:GetService("Lighting")
 lighting.ClockTime=m and 13.5 or 16.7; lighting.Brightness=m and 1.8 or 2.35
 lighting.FogStart=m and 700 or 110; lighting.FogEnd=m and 1700 or 340
 lighting.Ambient=m and Color3.fromRGB(119,139,153) or Color3.fromRGB(143,143,171)
 lighting.FogColor=m and map.Sky or Color3.fromRGB(91,66,103)
 local atmos=lighting:FindFirstChildOfClass("Atmosphere"); if atmos then atmos.Color=m and map.Sky or Color3.fromRGB(148,122,157); atmos.Density=m and .19 or .1 end
 if not m then wardrobe.LastResult=nil; flight.Picking=nil; flight.Positions=nil; flight.LastId=nil; pausePanel.Visible=false; resultOverlay.Visible=false; chosen=nil; selected=nil; clearPreview() end
 if m then
  if not previous or previous.Id~=m.Id then
   chosen=nil; selected=nil; clearPreview()
   -- A late-game modifier would otherwise lock normal sends in the next opener.
   for _,key in ipairs(C.ModifierOrder) do rushFlags[key]=false end
   sendPanel.CanvasPosition=Vector2.new(0,0)
   table.clear(preferences.Held)
  end
  if chosen=="Hero" and m.HeroPlaced then chosen=nil; clearPreview() end
  if m.Phase=="Loadout" then clearPreview(); sacrificePanel.Visible=false; resultOverlay.Visible=false; refreshDraft(m) else updateHUD() end
 else
  local d=data.Data
  local key=d and game:GetService("HttpService"):JSONEncode({d,data.Queued,data.SaveStatus,data.Pass,data.Shop}) or "loading"
  if key~=lastMenuKey then lastMenuKey=key; if not preferences.Drag and not preferences.Capture then renderMenu() end end
 end
end)
local effectFolder=Instance.new("Folder",workspace); effectFolder.Name="LocalEffects"
-- Combat feedback is client-only; server hit tests remain authoritative.
local movingShots={}
local function combatBurst(kind,pos,power,radius,color)
 if #effectFolder:GetChildren()>=120 then return end
 if not effectsOn then
  local spark=V.part(effectFolder,"LightImpact",Vector3.one*.65,pos,color,Enum.PartType.Ball); spark.CanQuery=false
  TweenService:Create(spark,TweenInfo.new(.12),{Transparency=1}):Play(); Debris:AddItem(spark,.15)
  return
 end
 local model=V.impact(effectFolder,kind,pos,power or 0,radius or 2)
 for _,part in ipairs(model:GetDescendants()) do if part:IsA("BasePart") then
  part.CanQuery=false
  if part~=model.PrimaryPart then
   TweenService:Create(part,TweenInfo.new(.22),{Transparency=1,Position=part.Position+(part.Position-pos)*.35,Size=part.Size*1.35}):Play()
  end
 end end
 Debris:AddItem(model,.25)
end
local function advanceShots(now)
 local m=snapshot.Match
 for i=#movingShots,1,-1 do
  local shot=movingShots[i]
  if not m or m.Offset~=shot.Offset or m.Result or not shot.Model.Parent then
   shot.Model:Destroy(); table.remove(movingShots,i)
  else
   local t=math.clamp((now-shot.Born)/shot.Duration,0,1)
   local pos=shot.From+shot.Delta*t+Vector3.new(0,math.sin(t*math.pi)*shot.Arc,0)
   local pose=CFrame.lookAt(pos,pos+shot.Delta)
   if shot.Spin then pose*=CFrame.Angles(0,0,t*math.pi*4) end
   shot.Model:PivotTo(pose)
   if t>=1 then
    shot.Model:Destroy(); table.remove(movingShots,i)
    combatBurst(shot.Kind,shot.From+shot.Delta,shot.Power,shot.Radius,shot.Color)
   end
  end
 end
end
root.Effect.OnClientEvent:Connect(function(e)
 local m=snapshot.Match
 if not m or m.Offset~=e.Offset or m.Result then return end
 if soundOn and e.Style~="Farm" and os.clock()-lastPop>.09 then lastPop=os.clock(); popSound.TimePosition=0; popSound.PlaybackSpeed=e.Radius==1.5 and 1.9 or 1.5; popSound:Play() end
 if #effectFolder:GetChildren()>=120 then return end
 local a,b=e.From,e.To; local delta=b-a; local length=delta.Magnitude
 local kind=e.Style or "Pop"; local power=e.Power or 0
 if kind=="Farm" then
  if effectsOn then
   local coin=V.part(effectFolder,"HarvestCoin",Vector3.new(.22,1.1,1.1),b,palette.Gold,Enum.PartType.Cylinder); coin.CanQuery=false
   coin.Material=Enum.Material.Neon
   TweenService:Create(coin,TweenInfo.new(.45),{Position=b+Vector3.new(0,3.5,0),Transparency=1}):Play(); Debris:AddItem(coin,.5)
  end
 elseif kind=="Tesla" and length>.2 then
  local segments=math.min(effectsOn and 5 or 1,120-#effectFolder:GetChildren()); local previous=a
  for index=1,segments do
   local t=index/segments
   local point=a+delta*t+(index==segments and Vector3.zero or Vector3.new(math.sin(index*2.3)*.8,math.cos(index*1.7)*.8,math.sin(index*1.3)*.8))
   local arc=V.part(effectFolder,"LightningArc",Vector3.new(.18+power*.035,.18+power*.035,(point-previous).Magnitude),(previous+point)*.5,e.Color)
   arc.CFrame=CFrame.lookAt((previous+point)*.5,point); arc.Material=Enum.Material.Neon; arc.CanQuery=false
   TweenService:Create(arc,TweenInfo.new(.12),{Transparency=1}):Play(); Debris:AddItem(arc,.15); previous=point
  end
 elseif kind=="Blaster" then combatBurst(kind,a,power,e.Radius,e.Color)
 elseif length>.2 and (C.Towers[kind] or kind=="Hero") then
  if #movingShots>=64 then return end
  local model
  if effectsOn then model=V.projectile(effectFolder,kind,Vector3.zero,power,e.Ascension or 0)
  else
   model=Instance.new("Model"); model.Name="LightProjectile"; model.Parent=effectFolder
   local dot=V.part(model,"Shot",Vector3.one*.6,Vector3.zero,e.Color,Enum.PartType.Ball); dot.Material=Enum.Material.Neon
   model.PrimaryPart=dot; model:SetAttribute("ProjectileKind","LightShot")
  end
  for _,part in ipairs(model:GetDescendants()) do if part:IsA("BasePart") then
   part.CanQuery=false
   if kind=="Hero" and (part.Name=="OrbRay" or part.Name=="OrbTail") then part.Color=e.Color end
  end end
  model:PivotTo(CFrame.lookAt(a,b))
  local speed=kind=="Chill" and 95 or (kind=="Boom" and 100 or (kind=="Bolt" and power>=2 and 85 or 180))
  table.insert(movingShots,{Model=model,Offset=e.Offset,From=a,Delta=delta,Born=os.clock(),Duration=math.clamp(length/speed,.09,.28),Kind=kind,Power=power,Radius=e.Radius,Color=e.Color,Spin=model:GetAttribute("ProjectileKind")=="SpikeBall",Arc=kind=="Boom" and math.min(5,length*.12) or 0})
  if effectsOn and #effectFolder:GetChildren()<120 then
   local flash=V.part(effectFolder,"MuzzleFlash",Vector3.new(.8,.8,.3),a,e.Color,Enum.PartType.Ball); flash.Material=Enum.Material.Neon; flash.CanQuery=false
   TweenService:Create(flash,TweenInfo.new(.07),{Transparency=1,Size=Vector3.one*.2}):Play(); Debris:AddItem(flash,.09)
  end
 else combatBurst(kind,b,power,e.Radius,e.Color) end
end)
local function positionFromScreen(location)
 local ray=camera:ViewportPointToRay(location.X,location.Y)
 if math.abs(ray.Direction.Y)<.001 then return nil end
 local t=(1-ray.Origin.Y)/ray.Direction.Y; if t<=0 then return nil end
 return ray.Origin+ray.Direction*t
end
local function placementAllowed(m,x,z,kind)
 local hero=kind=="Hero"
 if hero and (m.HeroPlaced or m.Cash<(m.HeroCost or C.Heroes[m.Hero].MatchCost)) then return false end
 if not C.mapAllows(m.Map,x,z,kind) then return false end
 if not hero and m.Cash<C.Towers[kind].Cost then return false end
 for _,t in ipairs(m.Towers) do if (x-t.X)^2+(z-t.Z)^2<C.placementGap(kind,t.Kind)^2 then return false end end
 if m.HeroPlaced and m.HeroX and m.HeroZ and (x-m.HeroX)^2+(z-m.HeroZ)^2<C.placementGap(kind,"Hero")^2 then return false end
 return true
end
local function flightPoint(m,pos)
 local x,z=pos.X-C.Centers[m.Side],pos.Z-m.Offset
 if x<C.Arena.MinX or x>C.Arena.MaxX or z<C.Arena.MinZ or z>C.Arena.MaxZ then return end
 return math.floor(x*2+.5)/2,math.floor(z*2+.5)/2
end
local function worldClick(location)
 local m=snapshot.Match; if not m or m.Result or m.Phase=="Loadout" or pausePanel.Visible then return end
 local pos=positionFromScreen(location); if not pos then return end
 local tower=getTower()
 if tower and tower.FlightMode and (flight.Picking==tower.Id or tower.FlightMode=="Follow") then
  local x,z=flightPoint(m,pos)
  if x then
   if flight.Picking then
    flight.Picking=nil
    fire("Flight",{Id=tower.Id,Mode="Hold",X=x,Z=z})
   else
    fire("FlightPointer",{Id=tower.Id,X=x,Z=z})
   end
  elseif flight.Picking then
   notice("Choose a point on your own island")
  end
  updateHUD()
  return
 end
 if chosen then
  local x=math.floor((pos.X-C.Centers[m.Side])*2+.5)/2; local z=math.floor((pos.Z-m.Offset)*2+.5)/2
  if chosen=="Hero" then
   if m.Cash<(m.HeroCost or C.Heroes[m.Hero].MatchCost) then notice("Need $"..(m.HeroCost or C.Heroes[m.Hero].MatchCost).." match cash to deploy your hero"); return end
   if not placementAllowed(m,x,z,chosen) then notice("Place your hero on clear land, away from paths, water, cover and troops"); return end
   fire("PlaceHero",{X=x,Z=z})
  else fire("Place",{Kind=chosen,X=x,Z=z}) end
 else
  local best,dist=nil,6
  for _,t in ipairs(m.Towers) do
   local distance=(Vector3.new(C.Centers[m.Side]+t.X,1,m.Offset+t.Z)-pos).Magnitude
   local airborne=flight.Positions and flight.Positions[t.Id]
   if airborne then
    distance=math.min(distance,(Vector3.new(airborne.X,1,airborne.Z)-pos).Magnitude)
   end
   if distance<dist then best=t.Id; dist=distance end
  end
  selected=best; clearPreview()
 end
 updateHUD()
end
UIS.InputBegan:Connect(function(input,processed)
 local key=tostring(input.KeyCode):match("[^.]+$")
 if preferences.Capture and page=="Settings" and not snapshot.Match
   and input.UserInputType==Enum.UserInputType.Keyboard then
  local action=preferences.Capture
  if key=="Escape" then
   preferences.Capture=nil; renderMenu()
  elseif key=="Backspace" then
   preferences.Value.Keybinds[action]=""
   preferences.Capture=nil
   table.clear(preferences.Held)
   preferences.persist(); renderMenu()
  elseif C.BindableKeys[key] then
   for id,binding in pairs(preferences.Value.Keybinds) do
    if id~=action and binding==key then
     notice(preferences.label(key).." is already used by "..preferences.actionName(id)..". Choose another key.")
     return
    end
   end
   preferences.Value.Keybinds[action]=key
   preferences.Capture=nil
   table.clear(preferences.Held)
   preferences.persist(); renderMenu()
  else
   notice("Use a letter, number, Space, Shift, Ctrl or Alt. Enter and Escape are reserved.")
  end
  return
 end
 if processed or UIS:GetFocusedTextBox() then return end
 local m=snapshot.Match
 if m and m.Phase=="Loadout" then return end
 if not m and input.KeyCode==Enum.KeyCode.Return then openPage("Play"); return end
 if not m and input.KeyCode==Enum.KeyCode.Escape then openPage("Home"); return end
 if input.KeyCode==Enum.KeyCode.Escape or input.UserInputType==Enum.UserInputType.MouseButton2 then
  chosen=nil; selected=nil; clearPreview(); sacrificePanel.Visible=false; pausePanel.Visible=false
  table.clear(preferences.Held)
  surrenderConfirm=false; surrenderButton.Text="SURRENDER"
 elseif input.UserInputType==Enum.UserInputType.MouseButton1 then
  worldClick(UIS:GetMouseLocation())
 elseif m and not m.Result and not pausePanel.Visible then
  for _,action in ipairs(C.ControlActions) do
   if preferences.Value.Keybinds[action.Id]==key and key~="" then
    local slot=tonumber(action.Id:match("^Troop(%d)$"))
    local tier=tonumber(action.Id:match("^Send(%d+)$"))
    if slot then
     chosen=(m.Loadout or C.DefaultLoadout)[slot]; selected=nil; clearPreview()
    elseif tier then
     if not preferences.Held[key] then
      preferences.send(tier)
      preferences.HeldOrder=(preferences.HeldOrder or 0)+1
      preferences.Held[key]={Tier=tier,Next=os.clock()+.3,Order=preferences.HeldOrder}
     end
    elseif action.Id=="Hero" or action.Id=="Ability" then
     chooseHero()
    elseif action.Id=="TowerBoost" then
     preferences.boost("TowerBoost")
    elseif action.Id=="BloonBoost" then
     preferences.boost("EnemyBoost")
    end
    break
   end
  end
 end
 if m then updateHUD() end
end)
UIS.InputChanged:Connect(function(input)
 if preferences.Drag and (input==preferences.Drag or (preferences.Drag.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseMovement)) then
  preferences.slide(input.Position.X)
 end
end)
UIS.InputEnded:Connect(function(input)
 local key=tostring(input.KeyCode):match("[^.]+$")
 preferences.Held[key]=nil
 if preferences.Drag and (input==preferences.Drag or (preferences.Drag.UserInputType==Enum.UserInputType.MouseButton1 and input.UserInputType==Enum.UserInputType.MouseButton1)) then
  preferences.Drag=nil
  preferences.persist()
 end
end)
UIS.WindowFocusReleased:Connect(function()
 table.clear(preferences.Held)
 if preferences.Drag then preferences.Drag=nil; preferences.persist() end
end)
UIS.TouchTapInWorld:Connect(function(pos,processed) if not processed then worldClick(pos) end end)
RunService:BindToRenderStep("BalloonRivalsCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
 camera.CameraType=Enum.CameraType.Scriptable
 local m=snapshot.Match; local offset=m and m.Offset or 0
 -- Fit the whole arena inside the clear space between the side controls.
 local viewportSize=camera.ViewportSize
 local focal=viewportSize.Y/(2*math.tan(math.rad(30)/2))
 local eyeY,eyeZ,focusZ=C.Arena.EyeY,C.Arena.EyeZ,C.Arena.FocusZ
 local focusX=m and m.Side==2 and -C.Arena.FocusX or C.Arena.FocusX
 local length=math.sqrt(eyeY*eyeY+eyeZ*eyeZ)
 local distance=0
 for _,x in ipairs({-C.Arena.ViewX,C.Arena.ViewX}) do for _,y in ipairs({0,C.Arena.ViewHeight}) do for _,z in ipairs({C.Arena.ViewMinZ,C.Arena.ViewMaxZ}) do
  local relativeZ=z-focusZ
  local vertical=(eyeZ*y-eyeY*relativeZ)/length
  local toward=(eyeY*y+eyeZ*relativeZ)/length
  local relativeX=x-focusX
  local horizontalRoom=(m and m.Side==2) and (relativeX>0 and 508 or 440) or (relativeX>0 and 440 or 508)
  local verticalRoom=vertical>0 and 276 or 370
  distance=math.max(distance,(focal*math.abs(relativeX)/(scale.Scale*horizontalRoom)+toward)/length,(focal*math.abs(vertical)/(scale.Scale*verticalRoom)+toward)/length)
 end end end
 distance*=1.02
 camera.FieldOfView=30
 if m then camera.CFrame=CFrame.lookAt(Vector3.new(focusX,eyeY*distance,offset+focusZ+eyeZ*distance),Vector3.new(focusX,0,offset+focusZ))
 else
  local view=V.LobbyCamera
  local sway=effectsOn and math.sin(os.clock()*.12)*.4 or 0
  camera.FieldOfView=view.Fov
  camera.CFrame=CFrame.lookAt(view.Eye+Vector3.new(sway,0,0),view.Target)
 end
 if not m or m.Result or m.Phase~="Battle" or pausePanel.Visible or UIS:GetFocusedTextBox() then
  table.clear(preferences.Held)
 else
  local now=os.clock()
  local latest
  for _,held in pairs(preferences.Held) do
   if not latest or held.Order>latest.Order then latest=held end
  end
  if latest and now>=latest.Next then
   preferences.send(latest.Tier)
   latest.Next=now+.2
  end
 end
 advanceShots(os.clock())
 if not m or m.Result or m.Phase=="Loadout" then return end
 local arena=workspace:FindFirstChild("Match_"..m.Id)
 local troops=arena and arena:FindFirstChild("Towers")
 flight.Positions=flight.Positions or {}
 table.clear(flight.Positions)
 if troops then
  for _,model in ipairs(troops:GetChildren()) do
   local aircraft=model:FindFirstChild("Aircraft")
   local pose=aircraft and model:GetAttribute("FlightPose")
   if pose then
    local previous=flight.Rendered[aircraft]
    if previous then pose=previous:Lerp(pose,math.min(1,(dt or 1/60)*14)) end
    aircraft:PivotTo(pose)
    flight.Rendered[aircraft]=pose
    flight.Positions[model:GetAttribute("TowerId")]=pose.Position
   end
  end
 end
 local tower=getTower()
 local range
 if tower and tower.FlightMode=="Follow" and not flight.Picking and not pausePanel.Visible and UIS.MouseEnabled then
  local now=os.clock()
  if now>=flight.Next then
   local pos=positionFromScreen(UIS:GetMouseLocation())
   if pos then
    local x,z=flightPoint(m,pos)
    if x and (flight.LastId~=tower.Id or flight.X~=x or flight.Z~=z) then
     flight.Next=now+.15
     flight.LastId,flight.X,flight.Z=tower.Id,x,z
     fire("FlightPointer",{Id=tower.Id,X=x,Z=z})
    end
   end
  end
 end
 if chosen then
  local pos=positionFromScreen(UIS:GetMouseLocation())
  if pos then
   local x=math.floor((pos.X-C.Centers[m.Side])*2+.5)/2; local z=math.floor((pos.Z-offset)*2+.5)/2
   local isHero=chosen=="Hero"
   local valid=placementAllowed(m,x,z,chosen)
   local p=Vector3.new(C.Centers[m.Side]+x,1,offset+z)
   if not ghost or ghost:GetAttribute("PlacementKind")~=chosen then
    if ghost then ghost:Destroy() end
    local skin=C.skinFor(snapshot.Data,chosen)
    ghost=isHero and V.hero(effectFolder,m.Hero,p) or V.tower(effectFolder,chosen,p,m.Side,0,skin)
    V.setBattleScale(ghost,C.BattleTowerScale)
    ghost:SetAttribute("PlacementKind",chosen)
    for _,part in ipairs(ghost:GetDescendants()) do
     if part:IsA("BasePart") then
      part.Transparency=.5+(part.Transparency or 0)*.5
      part.CanQuery=false
     end
    end
   end
   ghost:PivotTo(CFrame.new(p+Vector3.new(0,2.5,0)))
   placingPos=p; placeValid=valid
   if isHero then
    range=m.HeroRange or C.heroStats(m.Hero,m.HeroLevel or 1).AttackRange
    hint.Text=(valid and "READY TO PLACE  •  " or "BLOCKED  •  ")..C.Heroes[m.Hero].Name.."  •  $"..(m.HeroCost or C.Heroes[m.Hero].MatchCost).." MATCH CASH  •  Clear land  •  Tap the card again to cancel"
   else
    range=C.Towers[chosen].Farm and 0 or C.Towers[chosen].Range+(m.RangeAura or 0)
    hint.Text=(valid and "READY TO PLACE  •  " or "BLOCKED  •  ")..C.Towers[chosen].Name.."  •  $"..C.Towers[chosen].Cost..(C.Towers[chosen].WaterOnly and "  •  Place in water" or "  •  Place on clear land").."  •  Tap the card again to cancel"
   end
  end
 elseif tower then
  local airborne=flight.Positions[tower.Id]
  placingPos=airborne and Vector3.new(airborne.X,1,airborne.Z)
   or Vector3.new(C.Centers[m.Side]+tower.X,1,offset+tower.Z)
  placeValid=true
  range=sacrificePanel.Visible and C.Towers[tower.Kind].Sacrifice and C.SacrificeRadius
   or (C.stats(tower.Kind,tower.A,tower.B,tower.Ascension,tower.Bonus).Range+(m.RangeAura or 0))
 else clearPreview() end
 if range and range>0 and placingPos then
  if not rangePart then rangePart=V.part(effectFolder,"Range",Vector3.new(.12,range*2,range*2),placingPos,palette.Green,Enum.PartType.Cylinder); rangePart.CanQuery=false end
  rangePart.Size=Vector3.new(.12,range*2,range*2); rangePart.CFrame=CFrame.new(placingPos+Vector3.new(0,.08,0))*CFrame.Angles(0,0,math.pi/2); rangePart.Transparency=.84; rangePart.Color=sacrificePanel.Visible and palette.Gold or (placeValid and palette.Green or palette.Red)
 elseif rangePart then rangePart:Destroy(); rangePart=nil
 end
end)
renderMenu(); fire("Sync")
print("BalloonRivals client ready")

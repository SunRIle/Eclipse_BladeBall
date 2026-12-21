-- Hatred V5.7.22-m2: tracked UI tasks, consistent fades and GUI hotkey handling.
-- The readable payload below is compiled separately so compile errors are visible.
local player=game:GetService("Players").LocalPlayer
if not player then warn("[Hatred] Run this in the Roblox client");return end
local parent=player:WaitForChild("PlayerGui",10)
if not parent then warn("[Hatred] PlayerGui unavailable");return end
local previous=parent:FindFirstChild("HatredLaunchStatus")
if previous then previous:Destroy()end
local status=Instance.new("ScreenGui")
status.Name="HatredLaunchStatus";status.ResetOnSpawn=false
status.DisplayOrder=10000;status.IgnoreGuiInset=true;status.Parent=parent
local panel=Instance.new("TextLabel")
panel.Size=UDim2.fromOffset(520,160);panel.Position=UDim2.new(0.5,-260,0.5,-80)
panel.BackgroundColor3=Color3.fromRGB(20,20,20)
panel.TextColor3=Color3.fromRGB(240,240,240)
panel.TextSize=14;panel.Font=Enum.Font.Code;panel.TextWrapped=true
panel.AutoLocalize=false;panel.Text="Hatred: запуск…";panel.Parent=status
local round=Instance.new("UICorner");round.CornerRadius=UDim.new(0,10);round.Parent=panel
local function report(message)
    panel.Text="Hatred — ошибка запуска:\n\n"..tostring(message):sub(1,1500)
    warn("[Hatred] "..tostring(message))
end

local payload=[==[
-- Hatred by sunrile | UI revision 5.9.5 | uniform sidebar icon alignment
-- Full Roblox client Luau script. Combat is disabled on initial load.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local TweenService=game:GetService("TweenService")
local RunService=game:GetService("RunService")
local ContentProvider=game:GetService("ContentProvider")
local GuiService=game:GetService("GuiService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
-- Also unload the previous brand when migrating to Hatred.
for _,name in ipairs({"Hatred","hatred","Elvix","Eclipse"})do
    local previous=playerGui:FindFirstChild(name)
    if previous then previous:Destroy()end
end

local C={
    bg=Color3.fromRGB(20,20,20),panel=Color3.fromRGB(25,25,25),
    card=Color3.fromRGB(27,27,27),hover=Color3.fromRGB(34,34,34),
    active=Color3.fromRGB(30,30,30),line=Color3.fromRGB(45,45,45),
    text=Color3.fromRGB(235,235,235),dim=Color3.fromRGB(150,150,150),
    white=Color3.fromRGB(255,255,255),accent=Color3.fromRGB(255,255,255),
    accentDim=Color3.fromRGB(145,145,145),green=Color3.fromRGB(255,255,255),
}
-- Presentation metadata only; the original V5.7.22 combat block is unchanged.
local ui={sections={},rows={},toggleSetters={},resizeHover=false,resizeAlpha=0,homeTab=0}
ui.setToggle=function(name,value)
    local setter=ui.toggleSetters[name]
    if setter then return setter(value)end
    return false
end
-- Roblox image/audio asset IDs. Leave empty until your uploaded assets are available.
ui.brandImageId="131704485098120"
ui.introAudioId="72248809808621"
ui.introVolume=0.45
ui.resolveAsset=function(value)
    local s=tostring(value or "")
    local id=s:match("^(%d+)$")or s:match("^rbxassetid://(%d+)$")
    if id and tonumber(id)and tonumber(id)>0 then return "rbxassetid://"..id end
end

local connections,cleanupCallbacks={},{}
local parrySphere={shown=true,active=false,radius=9,spent=false}
local fadeEntries={}
local startupReady,pendingAssets=false,0
local mainOpacity,contentOpacity,loaderOpacity=0,1,1
local function setTransparency(object,property,value)
    local entry=fadeEntries[object]
    if entry then entry.base[property]=value end
    object[property]=value
end
local cleaningUp,smooth=false,true
local function connect(signal,fn)
    local c=signal:Connect(fn);table.insert(connections,c);return c
end
local function disconnectTracked(connection)
    if not connection then return end
    connection:Disconnect()
    local index=table.find(connections,connection)
    if index then table.remove(connections,index)end
end
local activeTweens={}
local function releaseTween(object,property,cancel)
    local bucket=activeTweens[object]
    local item=bucket and bucket[property]
    if not item then return end
    bucket[property]=nil
    if next(bucket)==nil then activeTweens[object]=nil end
    if item.connection then item.connection:Disconnect();item.connection=nil end
    if cancel then item.tween:Cancel()end
    item.tween:Destroy()
end
table.insert(cleanupCallbacks,function()
    for object,bucket in pairs(activeTweens)do
        for property in pairs(bucket)do releaseTween(object,property,true)end
    end
end)
ui.jobs={}
ui.spawnTask=function(fn)
    if cleaningUp then return end
    local job={};ui.jobs[job]=true
    job.thread=task.spawn(function()
        local ok,err=true,nil
        if not cleaningUp then ok,err=pcall(fn)end
        ui.jobs[job]=nil;job.thread=nil
        if not ok and not cleaningUp then warn("[Hatred] UI task: "..tostring(err))end
    end)
    -- task.spawn can complete synchronously before returning its thread.
    if not ui.jobs[job]then job.thread=nil end
end
table.insert(cleanupCallbacks,function()
    for job in pairs(ui.jobs)do
        local thread=job.thread
        ui.jobs[job]=nil;job.thread=nil
        if thread and thread~=coroutine.running()then pcall(task.cancel,thread)end
    end
end)
local function create(class,properties,parent)
    local object=Instance.new(class)
    -- Set before parenting, so Roblox cannot translate/retranslate our fixed labels.
    if class=="ScreenGui" or class=="TextLabel" or class=="TextButton" or class=="TextBox" then
        object.AutoLocalize=false
    end
    for key,value in pairs(properties) do object[key]=value end
    object.Parent=parent
    return object
end
local function corner(parent,radius)
    return create("UICorner",{CornerRadius=UDim.new(0,radius or 8)},parent)
end
local function stroke(parent,color,width)
    return create("UIStroke",{Color=color or C.line,Thickness=width or 1,
        ApplyStrokeMode=Enum.ApplyStrokeMode.Border},parent)
end
local function tween(object,properties,duration)
    if cleaningUp then return end
    for property in pairs(properties)do releaseTween(object,property,true)end
    if not smooth then
        local entry=fadeEntries[object]
        for k,v in pairs(properties)do
            if entry and entry.base[k]~=nil then entry.base[k]=v end
            object[k]=v
        end
        return
    end
    local entry=fadeEntries[object]
    local target={}
    for k,v in pairs(properties)do
        if entry and entry.base[k]~=nil then
            entry.base[k]=v
            if entry.alpha==1 then target[k]=v end
        else target[k]=v end
    end
    for property,value in pairs(target)do
        local animation=TweenService:Create(object,TweenInfo.new(duration or 0.13,Enum.EasingStyle.Quad,
            Enum.EasingDirection.Out),{[property]=value})
        local bucket=activeTweens[object]or {};activeTweens[object]=bucket
        local item={tween=animation};bucket[property]=item
        item.connection=animation.Completed:Connect(function()
            if activeTweens[object]and activeTweens[object][property]==item then
                releaseTween(object,property,false)
            end
        end)
        animation:Play()
    end
end
local function text(parent,value,size,position,fontSize,color)
    return create("TextLabel",{Size=size,Position=position,BackgroundTransparency=1,
        Text=value,TextColor3=color or C.text,Font=Enum.Font.Gotham,
        TextSize=fontSize or 12,TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Center,BorderSizePixel=0},parent)
end
local function button(parent,label,position,size)
    local b=create("TextButton",{Position=position,Size=size,BackgroundColor3=C.card,
        BorderSizePixel=0,Text=label,TextColor3=C.text,Font=Enum.Font.GothamMedium,
        TextSize=11,AutoButtonColor=false},parent)
    corner(b,7)
    connect(b.MouseEnter,function()tween(b,{BackgroundColor3=C.hover})end)
    connect(b.MouseLeave,function()tween(b,{BackgroundColor3=C.card})end)
    return b
end
-- Lucide image assets: consistent antialiased outlines, no rotated line Frames.
-- Asset map: https://github.com/Snxdfer/Roblox-UI-Libraries/blob/main/rbxassetidIcons.lua
ui.assets={}
ui.combatPng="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"
ui.getCleanCombatAsset=function()
    if ui.combatAssetAttempted then return ui.cleanCombatAsset end
    ui.combatAssetAttempted=true
    if type(writefile)~="function"or type(getcustomasset)~="function"then return nil end
    local ok,result=pcall(function()
        local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local lookup={}
        for i=1,#alphabet do lookup[alphabet:byte(i)]=i-1 end
        local output,bits,value={},0,0
        for i=1,#ui.combatPng do
            local digit=lookup[ui.combatPng:byte(i)]
            if digit then
                value=value*64+digit;bits+=6
                if bits>=8 then
                    bits-=8;output[#output+1]=string.char(math.floor(value/2^bits)%256)
                    value=value%2^bits
                end
            end
        end
        local filename="Hatred_Combat_Clean_v2_512.png"
        writefile(filename,table.concat(output))
        return getcustomasset(filename)
    end)
    if ok and type(result)=="string"then ui.cleanCombatAsset=result
    else warn("[Hatred] Local Combat icon unavailable: "..tostring(result))end
    return ui.cleanCombatAsset
end


ui.icon=function(parent,kind,x,y,color,size)
    local ids={
        home="10723407389",combat="119086826489725",eye="10723346959",
        sun="10734974297",sword="10734975486",settings="10734950309",
        spark="138635884129147",palette="10734910430",grid="10723424838",
        info="10723415903",pulse="10709752035",wifi="10747382504",
        gamepad="10723395215",clock="10709805144",moon="10734897102",
    }
    if kind=="brand"then
        ids.brand=(ui.resolveAsset(ui.brandImageId)or "rbxassetid://"..ids.moon):match("%d+$")
    end
    local imageSource="rbxassetid://"..(ids[kind]or ids.settings)
    if kind=="combat"then imageSource=ui.getCleanCombatAsset()or imageSource end
    local icon=create("ImageLabel",{Name="Icon_"..kind,Size=UDim2.fromOffset(size,size),
        Position=UDim2.fromOffset(math.round(x),math.round(y)),BackgroundTransparency=1,
        Image=imageSource,ImageColor3=color,
        ScaleType=Enum.ScaleType.Fit,ResampleMode=Enum.ResamplerMode.Default,
        BorderSizePixel=0},parent)
    table.insert(ui.assets,icon)
    return icon
end
ui.tintIcon=function(icon,color)tween(icon,{ImageColor3=color},0.12)end


local gui=create("ScreenGui",{Name="Hatred",ResetOnSpawn=false,DisplayOrder=100,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling,IgnoreGuiInset=true},playerGui)
local function cleanup()
    if cleaningUp then return end
    cleaningUp=true
    for _,fn in ipairs(cleanupCallbacks) do
        local ok,err=pcall(fn);if not ok then warn("[Hatred] Cleanup: "..tostring(err)) end
    end
    table.clear(cleanupCallbacks)
    for _,c in ipairs(connections) do pcall(function()c:Disconnect()end) end
    table.clear(connections)
end
connect(gui.Destroying,cleanup)
-- Audio belongs only to the startup loader, never to hide/reopen.
ui.introMp3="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M5AQABy2BTC8jKFi/TDEj0ERVJl9JWh1L4l5kxhUMhJqJcw6hKtvMpU4itKwqdqPKaRapSgtdDDglwGXxd9BUWtNDcLiUVzBg5WFQgiCKaEwR3gxCv5ro6KSTSFayrsiBICFbC+iKMMPsvlTpmKgybKgqNawKXddsKqzBk422QkqAvE86LyFURjaq7/vWylly6smQIBJG6auU14NXLNxEZApAqoz0RkESt41bNvCrNS2WyaNQ29sro5FqPT8hnKBnNt7ZG6U32IyqX4S37USa1Zux2fw/nctZ2P////////////os/x1zufP////////////w72vnjr74LjqDRgKIAGAEEjKN4AEJGAwaK3TNgjEAgwujC1ICnzDimYmTAtlLaCo856NBZeC/FhzuIMc+IUaHih8ABwwcKnEsMEFLkSVYo9yHZYCJrWVODYUwmsO+rl1aqy2kAARp8oBQIKlM8EqgRN1m/ce9WblMQLG3LikyutosWdqC1z1H0yisusv/K1L49LIRnKGxsUX/C35dl14ilRC5h9LD1Tk9SQS+802Gi3LpQ6jfy+UVXXe6Ca0opbEnpn3pZLA1JKKJ7YvjBkM9lUQdCadp5oxbon5sSiHoRH4Yp6SYppHK5zH9Td21KYcYtM3YxRRSN6wzgmP1I00WigiOUkZlGMUuU0NZyCbw/D/y5qz////////////9jv7y/9Vv////////////pa42Vdmm6hSNiIwIAAgNpgICAUgKoyJOGBRIWY3GZMuZwIZAKBDwAP/+7LEEgAmfdNP+a0ABGKzZ1OxkADJjBcI0AxRhwRUK4ZjBYOYgUMm+gcjeiqz1D4KBl8Swwp9nVAYoCxQAh0U1LwMDMEiNxGQGEw50TFrh0UlQBASQBdNp5gUo8vCCiQz6mOSmiCgq63Bq7jrrduFy+C2HNObdccSWVDTxRtvIDeONuxBK93VlsichUcmXQr921xvQtGCVyt1gVpLuPxLKeYcRp+UUbDQxRabZG9XexpSN5yYi+8RjMifeAX9ePCSsPZe8kOTcYoiz6XbXW5sfa5LoGch77UbTJVyrt23VkVuMRmQylhkOQhvohGX+fyBIvqcfvJnEqgBYjzRxrkD3IpPznKSpJoZszkRk3forXL1Nz///////////////////vf/0gDOAACDiU4XCgsJKZuLNaa7KajX0rZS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"
ui.introDuration=6.98
ui.loaderDuration=3.10
ui.prepareIntro=function()
    if ui.introSound or cleaningUp then return end
    local asset=ui.resolveAsset(ui.introAudioId)
    if not asset then return end
    ui.introSound=create("Sound",{Name="HatredIntro",SoundId=asset,
        Volume=math.clamp(tonumber(ui.introVolume)or 0.45,0,1),Looped=false},gui)
    ui.spawnTask(function()
        pcall(function()ContentProvider:PreloadAsync({ui.introSound})end)
    end)
end
ui.tryLocalIntro=function()
    if ui.localAudioAttempted or cleaningUp then return false end
    ui.localAudioAttempted=true
    if type(writefile)~="function"or type(getcustomasset)~="function"then return false end
    local ok,err=pcall(function()
        local alphabet="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
        local lookup={}
        for i=1,#alphabet do lookup[alphabet:byte(i)]=i-1 end
        local data,bits,value={},0,0
        for i=1,#ui.introMp3 do
            local digit=lookup[ui.introMp3:byte(i)]
            if digit then
                value=value*64+digit;bits+=6
                if bits>=8 then
                    bits-=8
                    data[#data+1]=string.char(math.floor(value/2^bits)%256)
                    value=value%2^bits
                end
            end
        end
        local filename="Hatred_Intro_RU_v4.mp3"
        writefile(filename,table.concat(data))
        local sound=ui.introSound
        if not sound or cleaningUp then return end
        sound.SoundId=getcustomasset(filename)
        ui.spawnTask(function()pcall(function()ContentProvider:PreloadAsync({sound})end)end)
    end)
    if not ok then warn("[Hatred] Local intro unavailable: "..tostring(err))end
    return ok
end


ui.stopIntro=function()
    if ui.introSound then pcall(function()ui.introSound:Stop()end)end
end
ui.playIntro=function()
    if ui.introPlayed or ui.introFinished or cleaningUp then return false end
    local sound=ui.introSound
    if not sound or not sound.IsLoaded then return false end
    ui.introPlayed=true
    local length=tonumber(sound.TimeLength)or 0
    if length>0 then ui.introDuration=math.clamp(length,0.1,30)end
    local ok,err=pcall(function()sound:Play()end)
    if not ok then
        warn("[Hatred] Intro sound: "..tostring(err));ui.introDuration=0.5
    end
    return ok
end
table.insert(cleanupCallbacks,function()
    ui.introFinished=true;ui.stopIntro()
    if ui.introSound then ui.introSound:Destroy();ui.introSound=nil end
end)

local loader=create("Frame",{Name="StartupLoader",Size=UDim2.fromOffset(300,128),
    AnchorPoint=Vector2.new(0.5,0.5),Position=UDim2.fromScale(0.5,0.5),
    BackgroundColor3=C.bg,BorderSizePixel=0,ClipsDescendants=true},gui)
corner(loader,12);stroke(loader,C.line)
local loaderTitle=text(loader,"Hatred",UDim2.new(1,-76,0,30),UDim2.fromOffset(52,16),17,C.text)
ui.icon(loader,"brand",12,14,C.accent,37)
local loaderStatus=text(loader,"Загрузка Hatred…",UDim2.new(1,-36,0,24),UDim2.fromOffset(18,54),11,C.dim)
local loaderTrack=create("Frame",{Size=UDim2.new(1,-36,0,3),Position=UDim2.fromOffset(18,99),
    BackgroundColor3=C.line,BorderSizePixel=0},loader);corner(loaderTrack,2)
local loaderFill=create("Frame",{Size=UDim2.new(0,0,1,0),BackgroundColor3=C.accent,
    BorderSizePixel=0},loaderTrack);corner(loaderFill,2)
local buildReady=false
local startupPhase,startupElapsed="loading",0
local function registerOpacity(root,owner)
    local objects={root}
    for _,object in ipairs(root:GetDescendants())do table.insert(objects,object)end
    for _,object in ipairs(objects)do
        local properties={}
        local class=object.ClassName
        if class=="Frame" or class=="TextLabel" or class=="TextButton" or class=="ImageLabel"
            or class=="ImageButton" or class=="ScrollingFrame" then
            properties.BackgroundTransparency=object.BackgroundTransparency or 0
        end
        if class=="TextLabel" or class=="TextButton" then
            properties.TextTransparency=object.TextTransparency or 0
            properties.TextStrokeTransparency=object.TextStrokeTransparency or 1
        end
        if class=="ImageLabel" or class=="ImageButton" then properties.ImageTransparency=object.ImageTransparency or 0 end
        if class=="UIStroke" then properties.Transparency=object.Transparency or 0 end
        if class=="ScrollingFrame" then properties.ScrollBarImageTransparency=object.ScrollBarImageTransparency or 0 end
        if next(properties)then fadeEntries[object]={base=properties,owner=owner,alpha=1}end
    end
end
local function drawOpacity()
    for object,entry in pairs(fadeEntries)do
        local alpha=entry.owner=="loader" and loaderOpacity
            or entry.owner=="content" and mainOpacity*contentOpacity or mainOpacity
        if alpha~=1 or entry.alpha~=1 then
            for property,base in pairs(entry.base)do
                -- A fade owns transparency until it ends. An earlier hover
                -- tween must not overwrite the composited opacity mid-frame.
                releaseTween(object,property,true)
                object[property]=1-(1-base)*alpha
            end
        end
        entry.alpha=alpha
    end
end
local main=create("Frame",{Visible=false,Name="Window",Size=UDim2.fromOffset(640,480),
    Position=UDim2.new(0.5,-320,0.5,-240),BackgroundColor3=C.bg,BorderSizePixel=0,
    ClipsDescendants=true,Active=true},gui)
corner(main,12);stroke(main,C.line)
create("UIGradient",{Color=ColorSequence.new({ColorSequenceKeypoint.new(0,C.bg),
    ColorSequenceKeypoint.new(1,Color3.fromRGB(23,23,23))}),Rotation=35},main)
local uiScale=create("UIScale",{Scale=1},main)
local sidebar=create("Frame",{Name="Sidebar",Size=UDim2.new(0,195,1,0),
    BackgroundColor3=C.bg,BackgroundTransparency=1,BorderSizePixel=0},main)
create("Frame",{Size=UDim2.new(0,1,1,-52),Position=UDim2.fromOffset(195,28),
    BackgroundColor3=C.line,BorderSizePixel=0},main)
local header=create("Frame",{Name="DragRegion",Size=UDim2.new(1,-195,0,76),
    Position=UDim2.fromOffset(195,0),BackgroundTransparency=1,Active=true},main)
local heading=text(header,"Home",UDim2.new(1,-84,0,26),UDim2.fromOffset(24,19),18)
heading.Font=Enum.Font.Gotham
ui.subtitle=text(header,"",UDim2.new(1,-84,0,17),UDim2.fromOffset(24,43),11,C.dim)
local close=button(header,"×",UDim2.new(1,-44,0,18),UDim2.fromOffset(25,25))
close.BackgroundTransparency=1;close.TextColor3=C.dim;close.TextSize=20
local brand=text(sidebar,"Hatred",UDim2.fromOffset(92,23),UDim2.fromOffset(61,23),16)
brand.Font=Enum.Font.GothamMedium
text(sidebar,"v5.7.22-m2",UDim2.fromOffset(95,16),UDim2.fromOffset(61,43),9,C.dim)
ui.icon(sidebar,"brand",16,19,C.accent,41)
local content=create("Frame",{Name="Content",Size=UDim2.new(1,-243,1,-98),
    Position=UDim2.fromOffset(219,76),BackgroundTransparency=1,ClipsDescendants=true},main)
local pages,buttons,images={},{},{}
local selected=-1
local windowOpen,openAmount,pageAmount=false,0,1
local function approach(value,target,dt,speed,epsilon)
    local nextValue=value+(target-value)*(1-math.exp(-speed*math.max(0,dt)))
    return math.abs(nextValue-target)<(epsilon or 0.001) and target or nextValue
end
local tabs={
    [1]={name="Combat",id="98277005459992",size=18},
    [3]={name="Visuals",id="85956875928263",size=18},
    [4]={name="World",id="124066374524951",size=18},
    [5]={name="Sword",id="71130298015150",size=18},
    [6]={name="Settings",id="115981055996532",size=18},
    [7]={name="Misc",id="124066374524951",size=18},
    [8]={name="Customization",id="71130298015150",size=18},
}
local function makePage(index)
    local page=create("ScrollingFrame",{Name=index==0 and "Home" or tabs[index].name,
        Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,
        ScrollBarThickness=3,ScrollBarImageColor3=C.accentDim,
        CanvasSize=UDim2.fromOffset(0,0),AutomaticCanvasSize=Enum.AutomaticSize.None,
        ScrollingDirection=Enum.ScrollingDirection.Y,Visible=index==0},content)
    pages[index]=page
    return page
end
local function selectPage(index)
    if selected==index then return end
    if selected>=0 and smooth then pageAmount=0 end
    selected=index
    heading.Text=index==0 and "Home" or tabs[index].name
    ui.subtitle.Text=index==1 and "Spam / Auto Parry" or ""
    for key,page in pairs(pages) do page.Visible=key==index end
    for key,item in pairs(buttons) do
        local active=key==index
        item.marker.Visible=active
        if item.border then tween(item.border,{Transparency=active and 0 or 1})end
        tween(item.button,{BackgroundTransparency=active and 0 or 1})
        tween(item.label,{TextColor3=active and C.text or C.dim})
        if item.vector then ui.tintIcon(item.vector,active and C.accent or C.dim)end
    end
end
for _,i in ipairs({0,1,3,4,5,7,8,6}) do
    makePage(i)
    local order=({[0]=0,[1]=1,[3]=2,[4]=3,[5]=4,[7]=5,[8]=6,[6]=7})[i]
    local b=button(sidebar,"",UDim2.fromOffset(17,84+order*42),UDim2.fromOffset(162,40))
    b.BackgroundColor3=C.active;b.BackgroundTransparency=i==0 and 0 or 1
    local label=text(b,i==0 and "Home" or tabs[i].name,UDim2.new(1,-56,1,0),
        UDim2.fromOffset(46,0),12,i==0 and C.text or C.dim)
    local marker=create("Frame",{Size=UDim2.fromOffset(3,19),Position=UDim2.fromOffset(-10,10),
        BackgroundColor3=C.accent,BorderSizePixel=0,Visible=i==0},b)
    corner(marker,2)
    local border=stroke(b,C.line);border.Transparency=i==0 and 0 or 1
    local item={button=b,label=label,marker=marker,border=border}
    connect(b.MouseEnter,function()tween(b,{BackgroundColor3=C.hover,BackgroundTransparency=0})end)
    connect(b.MouseLeave,function()
        tween(b,{BackgroundColor3=C.active,BackgroundTransparency=selected==i and 0 or 1})
    end)
    local kinds={[0]="home","combat","target","eye","sun","sword","settings","spark","palette"}
    -- Every sidebar icon uses the same box, left edge and baseline.
    item.vector=ui.icon(b,kinds[i],12,8,i==0 and C.accent or C.dim,24)
    buttons[i]=item
    connect(b.Activated,function()selectPage(i)end)
end
pendingAssets+=1
ui.spawnTask(function()
    pcall(function()ContentProvider:PreloadAsync(images)end)
    pendingAssets-=1
end)
do
    local key=button(sidebar,"LCtrl",UDim2.new(0,23,1,-37),UDim2.fromOffset(34,22))
    key.TextSize=9;key.TextColor3=C.dim;key.BackgroundColor3=C.panel
    stroke(key,C.line)
    text(sidebar,"to hide",UDim2.fromOffset(55,22),UDim2.new(0,65,1,-37),9,C.dim)
end
-- The outer bracket is a sibling of the clipped window, so the arc is visible.
local resizeHandle=create("TextButton",{Name="ResizeHandle",Size=UDim2.fromOffset(40,40),
    BackgroundTransparency=1,Text="",AutoButtonColor=false,Visible=false,ZIndex=20},gui)
do
    local clip=create("Frame",{Name="CornerClip",Size=UDim2.fromScale(1,1),
        BackgroundTransparency=1,ClipsDescendants=true},resizeHandle)
    local outline=create("Frame",{Name="CornerOutline",Size=UDim2.fromOffset(64,64),
        Position=UDim2.fromOffset(-34,-34),BackgroundTransparency=1,BorderSizePixel=0},clip)
    corner(outline,24)
    ui.resizeStroke=stroke(outline,C.accent,3)
    ui.resizeStroke.Transparency=1
    connect(resizeHandle.MouseEnter,function()ui.resizeHover=true end)
    connect(resizeHandle.MouseLeave,function()ui.resizeHover=false end)
end
ui.shadow=create("Frame",{Name="WindowShadow",BackgroundTransparency=1,
    Visible=false,BorderSizePixel=0,ZIndex=0},gui)
for i=1,4 do
    local layer=create("Frame",{Name="Shadow"..i,Size=UDim2.new(1,i*4,1,i*4),
        Position=UDim2.fromOffset(-i*2,-i*2),BackgroundTransparency=1,BorderSizePixel=0},ui.shadow)
    corner(layer,12+i*2)
    local line=stroke(layer,Color3.fromRGB(0,0,0),2)
    line.Transparency=0.76+i*0.04
end
local reopen=button(gui,"Hatred",UDim2.new(0,18,1,-48),UDim2.fromOffset(108,30))
reopen.Name="CollapsedLauncher"
reopen.TextSize=12
stroke(reopen,C.line)
reopen.Visible=false
local function setWindowOpen(value)
    if not startupReady then return end
    windowOpen=value
    if value then main.Visible=true end
    reopen.Visible=not value
    if not smooth then
        openAmount=value and 1 or 0
        main.Visible=value
        mainOpacity=openAmount
        uiScale.Scale=1
    end
end
connect(close.Activated,function()setWindowOpen(false)end)
connect(reopen.Activated,function()
    if not ui.reopenDragged then setWindowOpen(true)end
    ui.reopenDragged=false
end)

local function section(parent,title,x,y,width,height)
    local layouts={
        ["AUTOMATIC PARRY"]={0,60,184,"AUTO PARRY"},
        ["ACTIVITY"]={0,0,52,"SESSION"},
        ["PREDICTION / INPUT"]={0,0,396,title},
        ["CLOSE EXCHANGES"]={0,412,410,title},
        ["LOCAL DIAGNOSTICS"]={0,838,206,title},
    }
    local layout=layouts[title]
    local size,position=UDim2.fromOffset(width,height),UDim2.fromOffset(x,y)
    if layout then
        size=UDim2.new(1,0,0,layout[3]);position=UDim2.fromOffset(0,layout[2])
    elseif width==504 then size=UDim2.new(1,0,0,height)
    elseif width==246 then
        size=UDim2.new(0.5,-4,0,height)
        position=UDim2.new(x==0 and 0 or 0.5,x==0 and 0 or 4,0,y)
    end
    local frame=create("Frame",{Name=title,Size=size,Position=position,
        BackgroundTransparency=1,BorderSizePixel=0},parent)
    local label=text(frame,layout and layout[4] or title,UDim2.new(1,-8,0,18),
        UDim2.fromOffset(4,0),9,C.dim)
    local line=create("Frame",{Name="SectionRule",Size=UDim2.new(1,-130,0,1),
        Position=UDim2.fromOffset(130,9),BackgroundColor3=C.line,
        BackgroundTransparency=0.35,BorderSizePixel=0},frame)
    if title=="ACTIVITY" then line.Position=UDim2.fromOffset(62,9);line.Size=UDim2.new(1,-62,0,1)end
    ui.sections[title]=frame
    return frame
end
local function controlY(parent,name,y)
    local positions={
        ["AUTOMATIC PARRY"]={["Auto Parry"]=30,["Reaction lead (ms)"]=104},
        ["PREDICTION / INPUT"]={["Curve prediction"]=30,["Ping compensation"]=104,
            ["Prediction radius (studs)"]=178,["Normal F hold (ms)"]=252},
        ["CLOSE EXCHANGES"]={["Auto spam in close clashes"]=30,["Close range (studs)"]=104,
            ["Max inputs / second"]=178},
        ["APPEARANCE"]={["Show watermark"]=30,["Smooth transitions"]=104,["Window transparency"]=178},
    }
    local names=positions[parent.Name]
    return names and names[name] or y
end
local function toggle(parent,name,y,value,callback)
    y=controlY(parent,name,y)
    local help={
        ["Auto Parry"]="Automatically block incoming balls.",
        ["Curve prediction"]="Use the estimated curved trajectory.",
        ["Ping compensation"]="Include measured latency in the input window.",
        ["Auto spam in close clashes"]="Assist verified exchanges at close range.",
        ["Show watermark"]="Show frame rate and latency on screen.",
        ["Smooth transitions"]="Animate pages, controls and window motion.",
        ["Dynamic parry sphere"]="Show the current prediction zone.",
    }
    local row=button(parent,"",UDim2.fromOffset(0,y),UDim2.new(1,0,0,66))
    row.Name=name;stroke(row,C.line)
    text(row,name,UDim2.new(1,-77,0,23),UDim2.fromOffset(14,11),13)
    text(row,help[name] or "",UDim2.new(1,-77,0,18),UDim2.fromOffset(14,35),10,C.dim)
    local track=create("Frame",{Name="SwitchTrack",Size=UDim2.fromOffset(36,20),
        Position=UDim2.new(1,-50,0.5,-10),BackgroundColor3=C.line,BorderSizePixel=0},row);corner(track,10)
    local dot=create("Frame",{Name="SwitchDot",Size=UDim2.fromOffset(14,14),
        BackgroundColor3=C.dim,BorderSizePixel=0},track);corner(dot,7)
    local function draw()
        tween(track,{BackgroundColor3=value and C.accent or C.line},0.16)
        tween(dot,{Position=UDim2.fromOffset(value and 19 or 3,3),
            BackgroundColor3=value and C.bg or C.dim},0.16)
    end
    draw()
    ui.toggleSetters[name]=function(nextValue)
        nextValue=nextValue==true
        if nextValue==value then return true end
        value=nextValue;draw();if callback then callback(value)end
        return true
    end
    connect(row.Activated,function()ui.toggleSetters[name](not value)end)
    ui.rows[name]=row
    return row
end
local function slider(parent,name,y,minimum,maximum,value,callback)
    y=controlY(parent,name,y)
    local row=create("Frame",{Name=name,Size=UDim2.new(1,0,0,66),Position=UDim2.fromOffset(0,y),
        BackgroundColor3=C.card,BorderSizePixel=0},parent)
    corner(row,8);stroke(row,C.line)
    text(row,name,UDim2.new(1,-85,0,25),UDim2.fromOffset(14,7),13)
    local badge=create("Frame",{Size=UDim2.fromOffset(47,22),Position=UDim2.new(1,-61,0,9),
        BackgroundColor3=C.bg,BorderSizePixel=0},row);corner(badge,5);stroke(badge,C.line)
    local label=text(badge,tostring(value),UDim2.fromScale(1,1),UDim2.fromOffset(0,0),10,C.text)
    label.TextXAlignment=Enum.TextXAlignment.Center
    local hit=create("TextButton",{Name="SliderHit",Size=UDim2.new(1,-28,0,28),
        Position=UDim2.fromOffset(14,33),BackgroundTransparency=1,Text="",AutoButtonColor=false},row)
    local bar=create("Frame",{Name="SliderTrack",Size=UDim2.new(1,0,0,3),
        Position=UDim2.fromOffset(0,13),BackgroundColor3=C.line,BorderSizePixel=0},hit);corner(bar,2)
    local fill=create("Frame",{BackgroundColor3=C.accent,BorderSizePixel=0},bar);corner(fill,2)
    local knob=create("Frame",{Name="SliderKnob",Size=UDim2.fromOffset(9,9),AnchorPoint=Vector2.new(0.5,0.5),
        BackgroundColor3=C.accent,BorderSizePixel=0},bar);corner(knob,5)
    local active,dragInput=false,nil
    local function draw()
        local a=(value-minimum)/(maximum-minimum)
        tween(fill,{Size=UDim2.new(a,0,1,0)},0.07)
        tween(knob,{Position=UDim2.new(a,0,0.5,0)},0.07)
        label.Text=tostring(value)
    end
    local function setX(x)
        if bar.AbsoluteSize.X<=0 then return end
        value=math.round(minimum+(maximum-minimum)*math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1))
        draw();if callback then callback(value)end
    end
    connect(hit.InputBegan,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            active,dragInput=true,input;setX(input.Position.X)
        end
    end)
    connect(UIS.InputChanged,function(input)
        if active and (input.UserInputType==Enum.UserInputType.MouseMovement or input==dragInput)then setX(input.Position.X)end
    end)
    connect(UIS.InputEnded,function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input==dragInput then active,dragInput=false,nil end
    end)
    connect(UIS.WindowFocusReleased,function()active,dragInput=false,nil end)
    draw();ui.rows[name]=row;return row
end


-- HOME
local home=pages[0]
ui.homeDetails=create("Frame",{Name="Details",Size=UDim2.new(1,0,0,240),
    Position=UDim2.fromOffset(0,40),BackgroundTransparency=1},home)
ui.homeInfo=create("Frame",{Name="Info",Size=UDim2.new(1,0,0,270),
    Position=UDim2.fromOffset(0,40),BackgroundTransparency=1,Visible=false},home)
do
    ui.detailButton=button(home,"",UDim2.fromOffset(0,0),UDim2.fromOffset(80,35))
    ui.infoButton=button(home,"",UDim2.fromOffset(90,0),UDim2.fromOffset(66,35))
    ui.detailBorder=stroke(ui.detailButton,C.line)
    ui.infoBorder=stroke(ui.infoButton,C.line);ui.infoBorder.Transparency=1
    ui.icon(ui.detailButton,"grid",12,11,C.text,13)
    text(ui.detailButton,"Details",UDim2.fromOffset(44,35),UDim2.fromOffset(32,0),10)
    ui.icon(ui.infoButton,"info",9,11,C.dim,13)
    text(ui.infoButton,"Info",UDim2.fromOffset(34,35),UDim2.fromOffset(29,0),10,C.dim)
    ui.infoButton.BackgroundTransparency=1
    local function choose(value)
        ui.homeTab=value
        ui.homeDetails.Visible=value==0;ui.homeInfo.Visible=value==1
        tween(ui.detailButton,{BackgroundTransparency=value==0 and 0 or 1})
        tween(ui.infoButton,{BackgroundTransparency=value==1 and 0 or 1})
        tween(ui.detailBorder,{Transparency=value==0 and 0 or 1})
        tween(ui.infoBorder,{Transparency=value==1 and 0 or 1})
    end
    connect(ui.detailButton.Activated,function()choose(0)end)
    connect(ui.infoButton.Activated,function()choose(1)end)
    local welcome=create("Frame",{Name="Greeting",Size=UDim2.new(1,0,0,60),
        BackgroundColor3=C.card,BorderSizePixel=0},ui.homeDetails);corner(welcome,8);stroke(welcome,C.line)
    local avatar=create("ImageLabel",{Size=UDim2.fromOffset(36,36),Position=UDim2.fromOffset(12,12),
        BackgroundColor3=C.bg,BorderSizePixel=0,Image=""},welcome);corner(avatar,7);stroke(avatar,C.line)
    pendingAssets+=1
    ui.spawnTask(function()
        local ok,url=pcall(function()return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)end)
        if ok and not cleaningUp then avatar.Image=url end
        pendingAssets-=1
    end)
    text(welcome,"Hello, "..player.DisplayName,UDim2.new(1,-75,0,20),UDim2.fromOffset(60,12),12)
    local hour=tonumber(os.date("%H"))or 12
    text(welcome,hour<12 and "Good morning." or hour<18 and "Good afternoon." or "Good evening.",
        UDim2.new(1,-75,0,19),UDim2.fromOffset(60,31),10,C.dim)
    text(ui.homeDetails,"SYSTEM INFO",UDim2.fromOffset(83,18),UDim2.fromOffset(4,72),9,C.dim)
    create("Frame",{Size=UDim2.new(1,-90,0,1),Position=UDim2.fromOffset(90,81),
        BackgroundColor3=C.line,BackgroundTransparency=0.35,BorderSizePixel=0},ui.homeDetails)
end
local function metric(title,value,x,y,icon)
    local right=x>0
    local card=create("Frame",{Name=title,Size=UDim2.new(0.5,-4,0,63),
        Position=UDim2.new(right and 0.5 or 0,right and 4 or 0,0,y),
        BackgroundColor3=C.card,BorderSizePixel=0},ui.homeDetails);corner(card,8);stroke(card,C.line)
    ui.icon(card,icon,14,14,C.dim,14)
    text(card,title,UDim2.new(1,-48,0,20),UDim2.fromOffset(35,10),10,C.dim)
    return text(card,value,UDim2.new(1,-28,0,20),UDim2.fromOffset(14,34),12)
end
local fpsValue=metric("FPS","—",0,98,"pulse")
local pingValue=metric("Ping","—",1,98,"wifi")
local gameValue=metric("Game","Blade Ball",0,169,"gamepad")
local clockValue=metric("Time of day",os.date("%H:%M"),1,169,"clock")
local session=section(ui.homeInfo,"Hatred",0,0,504,200)
local sessionText=text(session,"Auto Parry is off",UDim2.new(1,-24,0,25),UDim2.fromOffset(12,34),12)
do
    local info=text(session,"Designed by sunrile.\nDrag the header to move the window.\nDrag the rounded outer corner to resize it.\nLeft Ctrl or Right Ctrl hides Hatred.",
        UDim2.new(1,-24,0,112),UDim2.fromOffset(12,66),11,C.dim)
    info.TextWrapped=true
end
home.CanvasSize=UDim2.fromOffset(0,280)
local watermark=create("Frame",{Name="Watermark",Visible=false,Size=UDim2.fromOffset(math.clamp(185+#player.Name*7,280,460),36),
    Position=UDim2.fromOffset(18,112),BackgroundColor3=C.panel,
    BackgroundTransparency=0.08,BorderSizePixel=0,Active=true,ZIndex=10},gui)
corner(watermark,8);stroke(watermark,C.line)
do
    local avatar=create("ImageLabel",{Name="WatermarkAvatar",Size=UDim2.fromOffset(26,26),
        Position=UDim2.fromOffset(5,5),BackgroundColor3=C.card,BorderSizePixel=0,
        Image="",ScaleType=Enum.ScaleType.Crop},watermark)
    corner(avatar,13)
    pendingAssets+=1
    ui.spawnTask(function()
        local ok,url=pcall(function()
            return Players:GetUserThumbnailAsync(player.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size100x100)
        end)
        if ok and not cleaningUp then avatar.Image=url end
        pendingAssets-=1
    end)
end
local watermarkText=text(watermark,player.Name.."  ·  Hatred",UDim2.new(1,-46,1,0),UDim2.fromOffset(39,0),12,C.text)
-- Both the watermark and the collapsed launcher can be moved without moving the main window.
ui.clampFloating=function(object,x,y)
    local area=gui.AbsoluteSize
    local size=object.AbsoluteSize
    -- AbsolutePosition can include ScreenGui/top-bar offsets; Position is parent-local.
    local position=object.Position
    local p=Vector2.new(position.X.Scale*area.X+position.X.Offset,
        position.Y.Scale*area.Y+position.Y.Offset)
    object.Position=UDim2.fromOffset(
        math.round(math.clamp(x or p.X,8,math.max(8,area.X-size.X-8))),
        math.round(math.clamp(y or p.Y,8,math.max(8,area.Y-size.Y-8))))
end
ui.bindFloating=function(object,isLauncher)
    object.Active=true
    connect(object.InputBegan,function(input)
        if ui.floatingDrag then return end
        if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
        if isLauncher then ui.reopenDragged=false end
        local position,area=object.Position,gui.AbsoluteSize
        local p=Vector2.new(position.X.Scale*area.X+position.X.Offset,
            position.Y.Scale*area.Y+position.Y.Offset)
        ui.floatingDrag={object=object,input=input,start=input.Position,x=p.X,y=p.Y,launcher=isLauncher}
    end)
end
ui.bindFloating(watermark,false)
ui.bindFloating(reopen,true)
connect(UIS.InputChanged,function(input)
    local drag=ui.floatingDrag
    if not drag or input.UserInputType~=Enum.UserInputType.MouseMovement and input~=drag.input then return end
    local dx,dy=input.Position.X-drag.start.X,input.Position.Y-drag.start.Y
    if drag.launcher and dx*dx+dy*dy>=16 then ui.reopenDragged=true end
    ui.clampFloating(drag.object,drag.x+dx,drag.y+dy)
end)
connect(UIS.InputEnded,function(input)
    local drag=ui.floatingDrag
    if drag and (input.UserInputType==Enum.UserInputType.MouseButton1 or input==drag.input)then ui.floatingDrag=nil end
end)
connect(UIS.WindowFocusReleased,function()ui.floatingDrag=nil end)
table.insert(cleanupCallbacks,function()ui.floatingDrag=nil end)



local frames,elapsed=0,0
connect(RunService.RenderStepped,function(dt)
    frames+=1;elapsed+=dt
    if elapsed<0.5 then return end
    local fps=math.floor(frames/elapsed+0.5);frames,elapsed=0,0
    local ok,ping=pcall(function()return player:GetNetworkPing()end)
    fpsValue.Text=tostring(fps)
    pingValue.Text=ok and string.format("%.0f ms",ping*1000)or "—"
    clockValue.Text=os.date("%H:%M")
    watermarkText.Text=string.format("%s  ·  Hatred  ·  %d FPS  ·  %s",player.Name,fps,pingValue.Text)
end)


-- Window geometry is shared by dragging and the bottom-right resize handle.
-- BEGIN WINDOW GEOMETRY
local function fitWindow(x,y,width,height,viewportWidth,viewportHeight)
    local maxWidth=math.max(1,viewportWidth-32)
    local maxHeight=math.max(1,viewportHeight-32)
    width=math.clamp(width,math.min(640,maxWidth),maxWidth)
    height=math.clamp(height,math.min(480,maxHeight),maxHeight)
    x=math.clamp(x,16,math.max(16,viewportWidth-width-16))
    y=math.clamp(y,16,math.max(16,viewportHeight-height-16))
    return x,y,width,height
end
-- END WINDOW GEOMETRY
local motionMode,motionInput,motionStart,windowStart=nil,nil,nil,nil
local function viewport()
    local camera=workspace.CurrentCamera
    local size=camera and camera.ViewportSize or Vector2.new(1280,720)
    local topLeft,bottomRight=GuiService:GetGuiInset()
    return size
end
local windowTarget=nil
ui.rect=nil
local function applyWindow(x,y,w,h,immediate)
    local area=viewport()
    x,y,w,h=fitWindow(x,y,w,h,area.X,area.Y)
    windowTarget={x=x,y=y,w=w,h=h}
    if immediate or not smooth then
        ui.rect={x=x,y=y,w=w,h=h}
        main.Position=UDim2.fromOffset(x,y);main.Size=UDim2.fromOffset(w,h)
    end
end
local function snapWindow(center)
    local size=main.Size
    local area=viewport()
    local w,h=size.X.Offset,size.Y.Offset
    local p=main.Position
    local x=ui.rect and ui.rect.x or p.X.Scale*area.X+p.X.Offset
    local y=ui.rect and ui.rect.y or p.Y.Scale*area.Y+p.Y.Offset
    if center then x,y=(area.X-w)/2,(area.Y-h)/2 end
    applyWindow(x,y,w,h,true)
end
local function beginWindowMotion(input,mode)
    if input.UserInputType~=Enum.UserInputType.MouseButton1 and input.UserInputType~=Enum.UserInputType.Touch then return end
    snapWindow(false)
    motionMode,motionInput,motionStart=mode,input,input.Position
    windowStart={x=main.Position.X.Offset,y=main.Position.Y.Offset,w=main.Size.X.Offset,h=main.Size.Y.Offset}
end
connect(header.InputBegan,function(input)
    local p,s=close.AbsolutePosition,close.AbsoluteSize
    if input.Position.X>=p.X and input.Position.X<=p.X+s.X and input.Position.Y>=p.Y and input.Position.Y<=p.Y+s.Y then return end
    beginWindowMotion(input,"drag")
end)
connect(resizeHandle.InputBegan,function(input)beginWindowMotion(input,"resize")end)
connect(UIS.InputChanged,function(input)
    if not motionMode then return end
    if input.UserInputType~=Enum.UserInputType.MouseMovement and input~=motionInput then return end
    local delta=(input.Position-motionStart)/math.max(uiScale.Scale,0.01)
    if motionMode=="resize" then
        local area=viewport()
        local cx,cy=windowStart.x+windowStart.w/2,windowStart.y+windowStart.h/2
        local maxW=math.max(1,2*math.min(cx-16,area.X-cx-16))
        local maxH=math.max(1,2*math.min(cy-16,area.Y-cy-16))
        local w=math.clamp(windowStart.w+2*delta.X,math.min(640,maxW),maxW)
        local h=math.clamp(windowStart.h+2*delta.Y,math.min(480,maxH),maxH)
        applyWindow(cx-w/2,cy-h/2,w,h)
    else applyWindow(windowStart.x+delta.X,windowStart.y+delta.Y,windowStart.w,windowStart.h) end
end)
local function stopWindowMotion()motionMode,motionInput,motionStart,windowStart=nil,nil,nil,nil end
connect(UIS.InputEnded,function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input==motionInput then stopWindowMotion()end
end)
connect(UIS.WindowFocusReleased,function()
    stopWindowMotion()
    snapWindow(false)
end)
connect(main:GetPropertyChangedSignal("Visible"),stopWindowMotion)
connect(UIS.InputBegan,function(input,processed)
    if (input.KeyCode~=Enum.KeyCode.LeftControl and input.KeyCode~=Enum.KeyCode.RightControl)
        or processed or UIS:GetFocusedTextBox() then return end
    stopWindowMotion();setWindowOpen(not windowOpen)
end)
-- One render loop follows the latest rectangle without restarting tweens.
connect(RunService.RenderStepped,function(dt)
    if not buildReady then return end
    if not startupReady then
        startupElapsed+=math.max(0,dt)
        if startupPhase=="loading" then
            loaderStatus.Text="Загрузка Hatred…"
            if startupElapsed>=0.4 and ui.introSound and not ui.introSound.IsLoaded then
                ui.tryLocalIntro()
            end
            loaderFill.Size=UDim2.new(0,0,1,0)
            if startupElapsed>=0.15 and ui.introSound and ui.introSound.IsLoaded then
                ui.playIntro()
                startupPhase,startupElapsed="intro",0
            elseif startupElapsed>=4 then
                -- An unavailable/private audio asset must never trap the interface.
                ui.introFinished=true;ui.stopIntro()
                ui.introDuration=0.5
                startupPhase,startupElapsed="intro",0
                warn("[Hatred] Intro audio unavailable; opening without sound")
            end
        elseif startupPhase=="intro" then
            local duration=ui.introPlayed and math.min(ui.loaderDuration,ui.introDuration)or 0.5
            local progress=math.clamp(startupElapsed/duration,0,1)
            loaderStatus.Text="Загрузка Hatred…"
            loaderFill.Size=UDim2.new(progress,0,1,0)
            if progress>=1 then
                -- First sentence ends in the loader. Let the same sound continue
                -- naturally while the main UI opens for the second sentence.
                ui.introFinished=true
                startupPhase,startupElapsed="handoff",0
                loaderStatus.Text="Загрузка Hatred…"
                loaderFill.Size=UDim2.fromScale(1,1)
            end
        else
            loaderOpacity=math.max(0,1-startupElapsed/0.16)
            if loaderOpacity==0 then
                loader.Visible=false
                startupReady,windowOpen=true,true
            end
        end
    end
    openAmount=smooth and approach(openAmount,windowOpen and 1 or 0,dt,22)
        or (windowOpen and 1 or 0)
    pageAmount=smooth and approach(pageAmount,1,dt,26) or 1
    main.Visible=startupReady and (windowOpen or openAmount>0)
    mainOpacity=openAmount
    uiScale.Scale=1
    contentOpacity=pageAmount
    content.Position=UDim2.fromOffset(219,(selected==0 and 60 or 84)+6*(1-pageAmount))
    if windowTarget then
        local p,s=main.Position,main.Size
        if ui.rect then p=UDim2.fromOffset(ui.rect.x,ui.rect.y) end
        local speed=motionMode=="drag" and 32 or 24
        local function follow(v,t)return smooth and approach(v,t,dt,speed,0.05) or t end
        local x,y=follow(p.X.Offset,windowTarget.x),follow(p.Y.Offset,windowTarget.y)
        local w,h=follow(s.X.Offset,windowTarget.w),follow(s.Y.Offset,windowTarget.h)
        local area=viewport()
        x,y,w,h=fitWindow(x,y,w,h,area.X,area.Y)
        ui.rect={x=x,y=y,w=w,h=h}
        local scale=uiScale.Scale
        main.Position=UDim2.fromOffset(x+w*(1-scale)/2,y+h*(1-scale)/2)
        main.Size=UDim2.fromOffset(w,h)
        resizeHandle.Position=UDim2.fromOffset(x+w-20,y+h-20)
        resizeHandle.Visible=main.Visible and openAmount>0.95
        ui.shadow.Position=main.Position
        ui.shadow.Size=UDim2.fromOffset(w*scale,h*scale)
        ui.shadow.Visible=main.Visible and openAmount>0.1
    end
    ui.resizeAlpha=smooth and approach(ui.resizeAlpha,
        (ui.resizeHover or motionMode=="resize") and 1 or 0,dt,20) or
        ((ui.resizeHover or motionMode=="resize") and 1 or 0)
    setTransparency(ui.resizeStroke,"Transparency",1-ui.resizeAlpha*0.9*openAmount)
    drawOpacity()
end)
local viewportConnection=nil
local function bindViewport()
    disconnectTracked(viewportConnection);viewportConnection=nil
    local camera=workspace.CurrentCamera
    if camera then viewportConnection=connect(camera:GetPropertyChangedSignal("ViewportSize"),function()
        snapWindow(false);ui.clampFloating(watermark);ui.clampFloating(reopen)
    end) end
    snapWindow(false)
end
connect(workspace:GetPropertyChangedSignal("CurrentCamera"),bindViewport)
bindViewport()
table.insert(cleanupCallbacks,function()
    disconnectTracked(viewportConnection);viewportConnection=nil
end)

do
    local options = {
        enabled = false,
        closeSpam = false,
        curves = false,
        compensatePing = true,
        pingFloorMs = 55,
        leadMs = 140,
        closeRange = 24,
        cps = 100,
        radiusStuds = 9,
        holdMs = 18,
        inputBackend = "Auto",
    }
    local records, folderConnections = {}, {}
    local folder, disposed, windowFocused = nil, false, false
    -- Injection may happen while Real or another app owns focus.
    -- If focus cannot be established, start with Roblox-scoped input only.
    if typeof(isrbxactive)=="function" then
        local ok,active=pcall(isrbxactive)
        if ok and type(active)=="boolean" then windowFocused=active end
    end
    local sent, retargets = 0, 0
    local lastInput, retryInputAt = -math.huge, 0
    local nextInputAt = -math.huge
    local advanceDeadline
    local ping, pingAt, frameTime = 0.055, -math.huge, 1 / 60
    local lastDraw, lastRateAt, rateStartCount, rate = -math.huge, 0, 0, 0
    local held, releaseGeneration = nil, 0
    local heldUntil, keyReadyAt = -math.huge, 0
    local backends, backendName, inputError = nil, "not tested", ""
    local lastCharacter, deathConnection = nil, nil
    local lastSnapshot, deathSnapshot = "No samples", ""
    local lastAttemptAt, lastAttemptSnapshot = -math.huge, "No automatic input yet"
    local persistentDeath = "No death sample yet"
    local firstAttemptAt, firstAttemptSnapshot = -math.huge, "No first attempt yet"
    local frameError = nil
    local heldTrace, logRelease = nil, nil
    local requestCombatCheck
    local inputEcho = {down=0,up=0,processed=0}
    local lastProbe, deathCount = nil, 0
    inputEcho.gameState = "Not sampled"
    inputEcho.readGameState = function(character,humanoid,ball)
        local values={}
        for _,scope in ipairs({{"char",character},{"hum",humanoid},{"ball",ball}})do
            local object=scope[2]
            if object then
                local ok,attributes=pcall(function()return object:GetAttributes()end)
                if ok and type(attributes)=="table" then
                    for name,value in pairs(attributes)do
                        local key=string.lower(tostring(name))
                        local kind=type(value)
                        if (key:find("parry",1,true) or key:find("block",1,true) or key:find("cooldown",1,true))
                            and (kind=="number" or kind=="boolean" or kind=="string") then
                            table.insert(values,{priority=key:find("parry",1,true) and 0
                                or key:find("cooldown",1,true) and 1 or 2,
                                text=scope[1].."."..tostring(name):sub(1,48).."="..tostring(value):sub(1,48)})
                        end
                    end
                end
            end
        end
        table.sort(values,function(a,b)
            return a.priority<b.priority or a.priority==b.priority and a.text<b.text
        end)
        while #values>8 do table.remove(values)end
        for i,value in ipairs(values)do values[i]=value.text end
        return #values>0 and table.concat(values,", ") or "No exposed parry/block/cooldown attributes"
    end

    local basic = section(pages[1], "AUTOMATIC PARRY", 0, 0, 504, 148)
    local activity = section(pages[1], "ACTIVITY", 0, 160, 504, 76)
    local advancedShown = false
    local tracePanel
    local advancedBody = create("Frame", {
        Name="AdvancedOptions", Size=UDim2.new(1,0,0,854), Position=UDim2.fromOffset(0,294),
        BackgroundTransparency=1, Visible=false,
    },pages[1])
    local function refreshCombatCanvas()
        if ui and ui.refreshCombatCanvas then
            ui.refreshCombatCanvas()
            return
        end
        pages[1].CanvasSize=UDim2.fromOffset(0,advancedShown and
            (tracePanel and tracePanel.Visible and 1714 or 1420) or 300)
    end
    local advancedButton=create("TextButton", {
        Size=UDim2.new(1,-4,0,34),Position=UDim2.fromOffset(0,248),
        BackgroundColor3=C.panel,BorderSizePixel=0,Text="",
        Font=Enum.Font.GothamMedium,TextSize=11,TextColor3=C.dim,AutoButtonColor=false,
    },pages[1])
    corner(advancedButton,7);stroke(advancedButton,C.line)
    text(advancedButton,"Advanced settings",UDim2.new(1,-50,1,0),UDim2.fromOffset(12,0),11,C.dim)
    local advancedSign=text(advancedButton,"+",UDim2.fromOffset(22,34),UDim2.new(1,-32,0,0),16,C.accent)
    advancedSign.TextXAlignment=Enum.TextXAlignment.Center
    connect(advancedButton.Activated,function()
        advancedShown=not advancedShown
        advancedBody.Visible=advancedShown
        advancedSign.Text=advancedShown and "−" or "+"
        refreshCombatCanvas()
    end)
    refreshCombatCanvas()
    local left = section(advancedBody, "PREDICTION / INPUT", 0, 0, 246, 310)
    local right = section(advancedBody, "CLOSE EXCHANGES", 258, 0, 246, 310)
    local status = text(activity, "Disabled", UDim2.new(1, -24, 0, 22),
        UDim2.fromOffset(12, 26), 11, C.text)
    local detail = text(activity, "", UDim2.new(1, -24, 0, 18),
        UDim2.fromOffset(12, 49), 10, C.dim)
    local counters = text(right, "Inputs sent: 0", UDim2.new(1, -20, 0, 52),
        UDim2.fromOffset(10, 198), 10, C.dim)
    status.TextWrapped, detail.TextWrapped, counters.TextWrapped = true, true, true
    local diagnosticCard=section(advancedBody,"LOCAL DIAGNOSTICS",0,364,504,176)

    local diagnostics = text(diagnosticCard, "", UDim2.new(1,-24,0,132),
        UDim2.fromOffset(12,30), 10, C.dim)
    diagnostics.Name = "ParryDiagnostics"
    diagnostics.TextWrapped = true
    diagnostics.BackgroundTransparency = 1
    diagnostics.BackgroundColor3 = C.panel
    diagnostics.TextYAlignment = Enum.TextYAlignment.Top
    inputEcho.latencyText="Latency not sampled"
    inputEcho.sampleLatency=function()
        local network=inputEcho.networkRtt or options.pingFloorMs/1000
        local ok,value=pcall(function()return player:GetNetworkPing()end)
        if ok and type(value)=="number" and value==value and value>=0 and value<math.huge then
            network=math.clamp(value,0,0.5)
        end
        inputEcho.networkRtt=network
        local data
        local read,textValue=pcall(function()
            return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValueString()
        end)
        if read and type(textValue)=="string" then
            local numeric=textValue:match("^%s*([%d%.,]+)%s*[mM][sS]%s*$")
                or textValue:match("^%s*([%d%.,]+)%s*$")
            local ms=numeric and tonumber((numeric:gsub(",",".")))
            if ms and ms>=0 and ms<=2000 then data=ms/1000 end
        end
        local effective=math.clamp(math.max(network,data or 0,options.pingFloorMs/1000),0,0.5)
        inputEcho.dataRtt,inputEcho.effectiveRtt=data,effective
        inputEcho.latencyText=string.format("RTT network %.0fms | data %s | used %.0fms",
            network*1000,data and string.format("%.0fms",data*1000)or "unavailable",effective*1000)
        return effective
    end
    local function drawDiagnostics()
        diagnostics.Text = "V5.7.22 | Automatic input samples, not server confirmations\nFirst: "
            .. firstAttemptSnapshot .. "\nLast: " .. lastAttemptSnapshot
            .. "\nDeaths observed: " .. tostring(deathCount) .. " | F events: "
            .. tostring(inputEcho.down) .. "/" .. tostring(inputEcho.up)
            .. " | UI processed: " .. tostring(inputEcho.processed)
            .. "\nGame state (local attributes): " .. inputEcho.gameState
            .. string.format("\nObserved activation allowance: %.0fms",(inputEcho.responseBudget or 0)*1000)
            .. "\n" .. inputEcho.latencyText .. (windowFocused and " | foreground" or " | background")
            .. "\nDeath sample: " .. persistentDeath
    end
    drawDiagnostics()

    local function show(message, extra, force)
        local now = os.clock()
        if disposed or (not force and now - lastDraw < 0.1) then return end
        lastDraw = now
        status.Text, detail.Text = message, extra or ""
        counters.Text = string.format("Inputs sent: %d | %.0f/s\nRetargets: %d | %s",
            sent, rate, retargets, backendName)
    end

    local function releaseInput()
        if not held then return true end
        local releasedBackend = held.name
        local ok, err = pcall(held.send, false)
        if logRelease then logRelease(ok and "input-up" or "release-failed", releasedBackend .. " " .. tostring(err or "")) end
        if ok then
            held, heldTrace = nil, nil
            keyReadyAt = os.clock() + 0.002
            releaseGeneration = releaseGeneration + 1
            if requestCombatCheck then requestCombatCheck(0.002,"key-released") end
        else
            inputError = "Key release failed: " .. tostring(err)
        end
        return ok
    end

    local function buildBackends()
        backends = {}
        if typeof(keypress) == "function" and typeof(keyrelease) == "function" then
            table.insert(backends, {name = "Keyboard", send = function(down)
                if down then keypress(0x46) else keyrelease(0x46) end
            end})
        end
        local ok, vim = pcall(function() return game:GetService("VirtualInputManager") end)
        if ok and vim then
            table.insert(backends, {name = "VIM", send = function(down)
                vim:SendKeyEvent(down, Enum.KeyCode.F, false, game)
            end})
        end
        -- This API can be unavailable, including outside supported test contexts.
        local created, virtual = pcall(function() return UIS:CreateVirtualInput() end)
        if created and virtual then
            table.insert(backends, {name = "VirtualInput", send = function(down)
                virtual:SendKey(down, Enum.KeyCode.F, false)
            end})
        end
    end

    local function dispatch(now, trace, pulseMs)
        local pulse=pulseMs==0 and 0 or math.clamp((pulseMs or options.holdMs)/1000,0.004,0.04)
        if now < retryInputAt then return false, false end
        if held then
            if now < heldUntil then return false, false end
            if not releaseInput() then
                retryInputAt = now + 0.25
                return false, true
            end
        end
        if now < keyReadyAt then return false, false end
        if not backends then buildBackends() end
        for _, backend in ipairs(backends) do
            -- OS keypress would type F into the other foreground app.
            -- In the background use only input scoped to the Roblox client.
            if (windowFocused and (options.inputBackend == "Auto" or options.inputBackend == backend.name)
                    or not windowFocused and backend.name~="Keyboard")
                and now >= (backend.blockedUntil or 0) then
                -- Set the probe before sending: some input APIs emit InputBegan
                -- synchronously. An echo confirms a client event, not a parry.
                local probe={at=os.clock(),backend=backend.name,trace=trace,down=false,up=false,clash=pulseMs~=nil,tap=pulseMs==0}
                lastProbe=probe
                local ok, err = pcall(backend.send, true)
                if ok then
                    held, backendName = backend, backend.name
                    heldUntil = os.clock() + pulse
                    if pulse==0 and not probe.down then heldUntil=os.clock()+0.008 end
                    releaseGeneration = releaseGeneration + 1
                    local generation = releaseGeneration
                    if heldUntil>os.clock() then
                        task.delay(math.max(0,heldUntil-os.clock()),function()
                            if not disposed and generation==releaseGeneration then releaseInput() end
                        end)
                    end
                    task.delay(0.05,function()
                        if not disposed and trace and not probe.down then
                            logRelease("no-client-F-echo",probe.backend,trace)
                        end
                    end)
                    lastInput, sent, inputError = now, sent + 1, ""
                    nextInputAt = advanceDeadline(nextInputAt, now, options.cps)
                    return true
                end
                pcall(backend.send, false)
                backend.blockedUntil = now + 1
                inputError = tostring(err)
            end
        end
        backendName = "unavailable"
        if not windowFocused then inputError="Background input unavailable: no working Roblox-scoped input API"
        elseif #backends == 0 then inputError = "No supported F-key input API"
        elseif options.inputBackend ~= "Auto" then
            inputError = options.inputBackend .. ": " .. (inputError ~= "" and inputError or "API unavailable")
        end
        local earliestRetry = math.huge
        for _, backend in ipairs(backends) do
            earliestRetry = math.min(earliestRetry, backend.blockedUntil or now + 0.75)
        end
        retryInputAt = #backends > 0 and math.max(now + 0.05, earliestRetry) or now + 0.75
        return false, true
    end

    local function disconnectList(list)
        for _, connection in ipairs(list) do connection:Disconnect() end
        table.clear(list)
    end

    -- BEGIN AUTO PARRY CORE (also executed by the regression harness)
    local function finiteNumber(value)
        return type(value) == "number" and value == value and math.abs(value) < math.huge
    end

    local function finiteVector(value)
        return typeof(value) == "Vector3" and finiteNumber(value.X)
            and finiteNumber(value.Y) and finiteNumber(value.Z)
    end

    -- Observe block activation separately from the later deflection event.
    -- A changed owner/count can include ball flight time and is not input latency.
    inputEcho.readParryState=function(character)
        local ok,value=pcall(function()return character:GetAttribute("Parrying")end)
        if ok and type(value)=="boolean" then return value end
    end
    inputEcho.activationInfo="No activation sample"
    inputEcho.observeActivation=function(now,character,value)
        if inputEcho.responseBudgetAt and (now-inputEcho.responseBudgetAt>15 or now<inputEcho.responseBudgetAt) then
            inputEcho.responseBudget,inputEcho.responseBudgetAt,inputEcho.activationSamples=nil,nil,{}
        end
        local pending=inputEcho.pendingActivation
        if not pending then return end
        local age=now-pending.at
        local function event(reason)
            local trace=pending.trace
            table.insert(trace.lines,string.format("+%.1fms %s",(now-trace.started)*1000,reason))
            if #trace.lines>96 then table.remove(trace.lines,1);trace.dropped+=1 end
        end
        if character~=pending.character or age<0 then
            inputEcho.pendingActivation=nil;inputEcho.activationInfo="Activation sample discarded";return
        end
        if age>0.3 then
            event("no-block-activation observed within 300ms")
            inputEcho.pendingActivation=nil;inputEcho.activationInfo="No Parrying=true observed within 300ms";return
        end
        if pending.trace.endedAt and pending.trace.endedAt<now then
            event("activation-sample-discarded ownership ended before isolated activation")
            inputEcho.pendingActivation=nil;inputEcho.activationInfo="No isolated activation before ownership ended";return
        end
        if value~=true or not pending.probe or not pending.probe.down then return end
        inputEcho.pendingActivation=nil
        event(string.format("block-activation observed delay=%.1fms (client attribute, not server timestamp)",age*1000))
        inputEcho.activationInfo=string.format("Parrying=true after %.0fms",age*1000)
        local samples=inputEcho.activationSamples or {};inputEcho.activationSamples=samples
        for i=#samples,1,-1 do if now-samples[i].at>15 or now<samples[i].at then table.remove(samples,i)end end
        table.insert(samples,{at=now,delay=age})
        while #samples>5 do table.remove(samples,1)end
        if #samples<2 then return end
        local sorted={};for _,sample in ipairs(samples)do table.insert(sorted,sample.delay)end;table.sort(sorted)
        if sorted[#sorted]-sorted[1]>0.06 then return end
        local middle=(#sorted+1)*0.5
        inputEcho.responseBudget=math.clamp((sorted[math.floor(middle)]+sorted[math.ceil(middle)])*0.5,0,0.15)
        inputEcho.responseBudgetAt=now
    end
    -- A bounded journal per target epoch. It records local observations only.
    local journal, journalSerial, observedTrace, frozenTrace = {}, 0, nil, ""
    local function traceEvent(record, now, reason, detail)
        local trace = record and record.trace
        if not trace then return end
        local line = string.format("+%.1fms %s %s", (now - trace.started) * 1000, reason, detail or "")
        table.insert(trace.lines, line)
        if #trace.lines > 96 then table.remove(trace.lines, 1); trace.dropped += 1 end
    end
    local function startTrace(record, now, reason)
        journalSerial += 1
        local trace = {id=journalSerial, started=now, target=tostring(record.target),
            own=record.target==player.Name or record.target==player.UserId or record.target==tostring(player.UserId),
            lines={}, dropped=0, sampledAt=-math.huge}
        record.trace = trace
        -- Unrelated arena exchanges must not evict the local flight journal.
        if trace.own then
            table.insert(journal, trace)
            if #journal > 12 then table.remove(journal, 1) end
        end
        traceEvent(record, now, reason, "target=" .. trace.target
            .. " real=" .. tostring(record.ball:GetAttribute("realBall")))
    end
    local function renderTrace()
        local lines = {"V5.7.22 LOCAL FLIGHT TRACE | inputs are not server confirmations"}
        local count = 0
        for i = #journal, 1, -1 do
            local trace = journal[i]
            if trace.own then
                count += 1
                table.insert(lines, string.format("\nFlight %d | target=%s | dropped=%d", trace.id, trace.target, trace.dropped))
                table.insert(lines, "First input: " .. (trace.firstInput or "none"))
                table.insert(lines, "Last input: " .. (trace.lastInput or "none"))
                -- Show the failure and last input before older trajectory samples.
                for n=#trace.lines,1,-1 do table.insert(lines,trace.lines[n])end
                if count == 3 then break end
            end
        end
        if count == 0 then table.insert(lines, "No verified local target observed yet") end
        return table.concat(lines, "\n")
    end
    local function motionText(v)
        if not finiteVector(v) then return "invalid" end
        return string.format("(%.0f,%.0f,%.0f)", v.X, v.Y, v.Z)
    end

    local function resetFlight(record)
        record.attempts, record.awaySince = 0, nil
        record.dashTurnHits,record.dashTurnAt,record.dashTrailSerial=nil,nil,nil
        record.speedSamples,record.speedAcceleration,record.speedVector,record.speedAt={},0,nil,nil
        record.speedAccelerationAt,record.overheadTurnHits,record.overheadTurnAt=nil,nil,nil
        record.firstSentDistance,record.firstSentAt,record.firstSentBodyDistance=nil,nil,nil
        record.returnOrigin=nil
        record.lastDistance, record.rangePeak, record.rangeAwayAt, record.rangeFloor = nil, nil, nil, nil
        record.previousVelocity, record.acceleration = Vector3.zero, Vector3.zero
        record.velocityAt = nil
        record.lastApproachAt = nil
    end

    local function resetMotion(record, position, now)
        record.speedSamples,record.speedAcceleration,record.speedVector,record.speedAt={},0,nil,nil
        record.speedAccelerationAt,record.overheadTurnHits,record.overheadTurnAt=nil,nil,nil
        record.motionAt = nil
        record.contactUntil,record.contactRoot=nil,nil
        record.returnOrigin=nil
        record.lastDistance, record.rangePeak, record.rangeAwayAt, record.rangeFloor = nil, nil, nil, nil
        record.position, record.sampledAt, record.checkedAt = position, now, now
        record.measured, record.movedAt = Vector3.zero, -math.huge
        record.previousVelocity, record.acceleration = Vector3.zero, Vector3.zero
        record.velocityAt = nil
        record.lastApproachAt = nil
        -- A sampling discontinuity alone must not rearm an attempted flight.
    end

    local function removeBall(ball)
        local record = records[ball]
        if record then
            if heldTrace == record.trace then releaseInput() end
            if record.trace.own then record.trace.endedAt=os.clock() end
            traceEvent(record, os.clock(), "tracking-ended")
            record.targetConnection:Disconnect()
            record.realConnection:Disconnect()
            if record.positionConnection then record.positionConnection:Disconnect() end
            if record.velocityConnection then record.velocityConnection:Disconnect() end
            records[ball] = nil
        end
    end

    local function resetTracking()
        inputEcho.pendingActivation=nil
        parrySphere.active,parrySphere.root=false,nil
        disconnectList(folderConnections)
        for ball in pairs(records) do removeBall(ball) end
        folder = nil
    end

    local function targetsUs(target)
        local kind=type(target)
        if kind~="string" and kind~="number" then return nil end
        if target==0 or target=="0" or kind=="string" and target:match("^%s*$") then return nil end
        return target == player.Name or target == player.UserId
            or target == tostring(player.UserId)
    end

    local function addBall(ball)
        if not ball:IsA("BasePart") or records[ball] then return end
        local now = os.clock()
        local record = {
            ball = ball, target = ball:GetAttribute("target"),
            position = ball.Position, sampledAt = now, checkedAt = now,
            movedAt = -math.huge, sampleInterval = 1 / 60,
            measured = Vector3.zero, previousVelocity = Vector3.zero,
            acceleration = Vector3.zero, attempts = 0, lastSent = -math.huge,
            changedAt = now,
        }
        record.lastKnownOwner=targetsUs(record.target)
        record.ownAcquiredAt=record.lastKnownOwner and now or nil
        record.lastOpponent=record.lastKnownOwner==false and record.target or nil
        records[ball] = record
        startTrace(record, now, "ball-added")
        record.realConnection = ball:GetAttributeChangedSignal("realBall"):Connect(function()
            traceEvent(record, os.clock(), "realBall-changed", tostring(ball:GetAttribute("realBall")))
            if ball:GetAttribute("realBall") == false and heldTrace == record.trace then releaseInput() end
            if ball:GetAttribute("realBall") == true and record.trace.own and requestCombatCheck then
                requestCombatCheck(0,"real-ball-acquired")
            end
        end)
        local function motionChanged()
            record.motionAt=nil
            if requestCombatCheck and ball:GetAttribute("realBall")~=false
                and (record.trace.own or record.contactUntil and os.clock()<=record.contactUntil) then
                requestCombatCheck(0,"ball-motion-changed")
            end
        end
        pcall(function()
            record.positionConnection=ball:GetPropertyChangedSignal("Position"):Connect(motionChanged)
            record.velocityConnection=ball:GetPropertyChangedSignal("AssemblyLinearVelocity"):Connect(motionChanged)
        end)
        record.targetConnection = ball:GetAttributeChangedSignal("target"):Connect(function()
            local target = ball:GetAttribute("target")
            if target == record.target then return end
            retargets += 1
            record.target, record.changedAt = target, os.clock()
            local previousTrace=record.trace
            local owner=targetsUs(target)
            local continuing=owner==nil or owner==record.lastKnownOwner
            if owner~=nil then record.lastKnownOwner=owner end
            if owner==false then record.lastOpponent=target end
            if owner==true and not continuing then
                local interval=record.ownAcquiredAt and record.changedAt-record.ownAcquiredAt or math.huge
                record.rapidUntil=interval>0 and interval<=0.18 and record.changedAt+0.12 or nil
                record.ownAcquiredAt=record.changedAt
            end
            if continuing then
                -- Missing replication and Name/UserId aliases do not prove a
                -- deflection. Keep the spent input and first-input history.
                traceEvent(record,record.changedAt,owner==nil and "target-unknown" or "target-restored",
                    "target="..tostring(target).." attempts="..tostring(record.attempts))
                if owner==nil and heldTrace==previousTrace then releaseInput() end
            else
                if previousTrace.own then previousTrace.endedAt=record.changedAt end
                traceEvent(record,record.changedAt,"target-ended","next="..tostring(target))
                -- A verified change of owner starts a new flight.
                local position=ball.Position
                if finiteVector(position) and (position-record.position).Magnitude>0.005 then
                    record.position,record.sampledAt=position,record.changedAt
                end
                record.checkedAt,record.motionAt=record.changedAt,nil
                record.measured,record.movedAt=Vector3.zero,-math.huge
                resetFlight(record)
                startTrace(record,record.changedAt,"target-changed")
                if heldTrace==previousTrace then releaseInput() end
            end
            if owner==true then
                if not continuing then record.gotTargetAt=record.changedAt end
                if requestCombatCheck then requestCombatCheck(0,"target-acquired") end
            elseif owner==false then record.gotTargetAt=nil end
        end)
        -- ChildAdded can deliver a ball with its target already assigned.
        -- Give discovery the same close acquisition path as target changes.
        if record.trace.own then
            record.gotTargetAt = now
            if requestCombatCheck then requestCombatCheck(0,"ball-acquired") end
        end
    end

    local function syncFolder()
        local current = workspace:FindFirstChild("Balls")
        if current == folder then return end
        resetTracking()
        folder = current
        if not folder then return end
        for _, ball in ipairs(folder:GetChildren()) do addBall(ball) end
        table.insert(folderConnections, folder.ChildAdded:Connect(addBall))
        table.insert(folderConnections, folder.ChildRemoved:Connect(removeBall))
    end

    local function physicsVelocity(ball)
        -- Assembly velocity is actual motion; zoomies is a desired velocity.
        local actual = ball.AssemblyLinearVelocity
        if finiteVector(actual) and actual.Magnitude > 2 then return actual, true end
        local actuator = ball:FindFirstChild("zoomies")
        if actuator and actuator:IsA("LinearVelocity") and actuator.Enabled
            and actuator.VelocityConstraintMode == Enum.VelocityConstraintMode.Vector then
            local candidate = actuator.VectorVelocity
            if actuator.RelativeTo ~= Enum.ActuatorRelativeTo.World then
                local attachment = actuator.RelativeTo == Enum.ActuatorRelativeTo.Attachment0
                    and actuator.Attachment0 or actuator.Attachment1
                if not attachment then return Vector3.zero, false end
                candidate = attachment.WorldCFrame:VectorToWorldSpace(candidate)
            end
            if finiteVector(candidate) and candidate.Magnitude > 2 then return candidate, false end
        end
        return finiteVector(actual) and actual or Vector3.zero, true
    end

    local function computeVelocity(record, now)
        local position = record.ball.Position
        if not finiteVector(position) then return Vector3.zero, true end
        local physical, actual = physicsVelocity(record.ball)
        local source = actual and "assembly" or "actuator"
        local function selected(value, name)
            record.velocitySource = name
            return value, false
        end
        if now - record.checkedAt > 0.25 then
            resetMotion(record, position, now)
            return Vector3.zero, true
        end
        record.checkedAt = now
        local elapsed = now - record.sampledAt
        local displacement = position - record.position
        local fresh = false
        -- A freeze can leave a moving LinearVelocity command behind. Read
        -- observed assembly motion independently of the actuator fallback.
        local observed=record.ball.AssemblyLinearVelocity
        local observedZero=finiteVector(observed)and observed.Magnitude<=2
        if observedZero and record.lastPhysicsSpeed and record.lastPhysicsSpeed>2 then
            record.zeroCandidateAt=now
        elseif not observedZero or displacement.Magnitude>0.005 then
            record.zeroCandidateAt=nil
        end
        if observedZero and record.zeroCandidateAt
            and now-record.zeroCandidateAt<=math.max(0.04,record.sampleInterval*2)
            and displacement.Magnitude<=0.005 then
            record.stoppedAt=record.stoppedAt or record.zeroCandidateAt
        end
        record.lastPhysicsSpeed=finiteVector(observed)and observed.Magnitude or 0
        if record.stoppedAt then
            if actual and physical.Magnitude>2 then
                local duration=now-record.stoppedAt
                record.stoppedAt,record.zeroCandidateAt=nil,nil
                resetMotion(record,position,now)
                if duration>=0.055 then
                    resetFlight(record)
                    traceEvent(record,now,"resumed-flight",string.format("pause=%.0fms",duration*1000))
                end
                return selected(physical,"resumed-assembly")
            elseif displacement.Magnitude<=0.005 then
                return selected(Vector3.zero,"observed-stop")
            else
                record.stoppedAt,record.zeroCandidateAt=nil,nil
            end
        end
        if elapsed >= 0.001 and displacement.Magnitude > 0.005 then
            local reference = math.max(physical.Magnitude, record.measured.Magnitude)
            if displacement.Magnitude > math.max(250, reference * math.min(elapsed, 0.25) * 4 + 8) then
                resetMotion(record, position, now)
                record.velocitySource = "teleport-resample"
                return Vector3.zero, true
            end
            if elapsed > 0.25 then
                -- A stationary anchor cannot measure this first moving segment.
                -- Fresh pose movement plus actual assembly velocity can still
                -- supply an immediate estimate; desired actuator speed cannot.
                resetMotion(record, position, now)
                if actual and physical.Magnitude > 2 and displacement:Dot(physical) > 0 then
                    record.velocitySource = "assembly-after-stationary"
                    return selected(physical, record.velocitySource or source)
                end
                record.velocitySource = "stationary-resample"
                return Vector3.zero, true
            end
            local raw = displacement / elapsed
            local previous = record.measured
            local aligned = previous.Magnitude > 2 and raw.Magnitude > 2
                and previous.Unit:Dot(raw.Unit) > 0.9
            -- Never smooth away an abrupt speed increase or a direction reversal.
            local ratio = previous.Magnitude > 2 and raw.Magnitude / previous.Magnitude or 0
            local smoothSample = aligned and ratio > 0.75 and ratio < 1.25
                and now - record.changedAt > 0.1
            record.measured = smoothSample
                and previous:Lerp(raw, 1 - math.exp(-45 * elapsed)) or raw
            record.sampleInterval = record.sampleInterval
                + (math.clamp(elapsed, 1 / 240, 0.1) - record.sampleInterval) * 0.25
            record.position, record.sampledAt, record.movedAt = position, now, now
            fresh = true
        end
        -- Do NOT advance sampledAt on unchanged positions. Otherwise a 20 Hz
        -- position stream observed at 120 FPS appears up to six times too fast.
        local age = now - record.movedAt
        local usable = record.measured.Magnitude > 2 and age <= 0.12
        if now - record.sampledAt > 0.15 then return selected(Vector3.zero, "stale-position") end
        if usable then
            local measured = record.measured
            if physical.Magnitude <= 2 then return selected(measured, "measured") end
            local alignment = physical.Unit:Dot(measured.Unit)
            if alignment < 0.65 then
                -- A fresh displacement can expose stale replicated velocity.
                -- Do not oscillate back on the very next unchanged frame.
                if fresh or age <= math.min(record.sampleInterval, 0.05) then
                    return selected(measured, "measured")
                end
                return selected(physical, record.velocitySource or source)
            end
            local ratio = physical.Magnitude / measured.Magnitude
            if ratio > 2 or ratio < 0.5 then return selected(actual and physical or measured, actual and source or "measured") end
            return selected(physical:Lerp(measured, 0.2), source .. "+measured")
        end
        return selected(physical, record.velocitySource or source)
    end

    local function velocityOf(record, now)
        -- All balls are sampled before eligibility selection. An estimate in
        -- the same Heartbeat must consume that same sample, not mutate it twice.
        if record.motionAt == now then return record.motionVelocity, record.motionBad end
        record.velocitySource = nil
        local velocity, bad = computeVelocity(record, now)
        record.motionAt, record.motionVelocity, record.motionBad = now, velocity, bad
        record.velocitySource = record.velocitySource or (bad and "resample"
            or record.measured.Magnitude > 2 and now-record.movedAt <= 0.12 and "measured/physics"
            or "physics")
        return velocity, bad
    end

    local function hitTime(offset, velocity, radius)
        local c = offset:Dot(offset) - radius * radius
        if c <= 0 then return 0 end
        local a, b = velocity:Dot(velocity), offset:Dot(velocity)
        if a < 0.0001 or b >= 0 then return math.huge end
        local discriminant = b * b - a * c
        if discriminant < 0 then return math.huge end
        -- Equivalent quadratic root, without cancellation near the boundary.
        return c / (-b + math.sqrt(discriminant))
    end

    inputEcho.sampleSpeedIncrease=function(record,now)
        local physical=record.ball.AssemblyLinearVelocity
        if not finiteVector(physical) or physical.Magnitude<20 then
            record.speedSamples,record.speedAcceleration,record.speedVector,record.speedAt={},0,nil,nil
            return 0
        end
        local previous,at=record.speedVector,record.speedAt
        if not at then record.speedVector,record.speedAt=physical,now;return 0 end
        local elapsed=now-at
        if elapsed<0 or elapsed>0.1 then
            record.speedSamples,record.speedAcceleration={},0
            record.speedVector,record.speedAt=physical,now;return 0
        end
        if elapsed>=0.006 and (physical-previous).Magnitude>0.1 then
            local gain=(physical.Magnitude-previous.Magnitude)/elapsed
            local aligned=previous.Magnitude>=20 and physical.Unit:Dot(previous.Unit)>=0.9
            local ratio=physical.Magnitude/previous.Magnitude
            local samples=record.speedSamples or {};record.speedSamples=samples
            if aligned and gain>50 and ratio<1.6 then
                table.insert(samples,math.min(gain,physical.Magnitude*8,2500))
                while #samples>3 do table.remove(samples,1)end
                if #samples>=2 then
                    local sorted=table.clone(samples);table.sort(sorted)
                    record.speedAcceleration=sorted[math.ceil(#sorted/2)]
                    record.speedAccelerationAt=now
                end
            else record.speedSamples,record.speedAcceleration={},0 end
            record.speedVector,record.speedAt=physical,now
        end
        return record.speedAccelerationAt and now-record.speedAccelerationAt<=0.05 and record.speedAcceleration or 0
    end
    inputEcho.bodyShapes=inputEcho.bodyShapes or setmetatable({},{__mode="k"})
    inputEcho.bodyExtents=function(root)
        local upper,lower,valid,hasFeet,headReach,legReach=0,0,false,false,0,0
        local function read(name)
            local ok,value=pcall(function()return root.Parent and root.Parent:FindFirstChild(name)end)
            if ok and value and value~=root and finiteVector(value.Position) and finiteVector(value.Size) then return value end
        end
        for _,name in ipairs({"Head","Torso","UpperTorso","LowerTorso","LeftFoot","RightFoot",
            "Left Leg","Right Leg","LeftUpperLeg","RightUpperLeg","LeftLowerLeg","RightLowerLeg"})do
            local part=read(name)
            if part then
                valid=true
                local delta=part.Position-root.Position
                local half=part.Size.Y*0.5
                local ok,frame=pcall(function()return part.CFrame end)
                if ok and frame and finiteVector(frame.RightVector) and finiteVector(frame.UpVector) and finiteVector(frame.LookVector)then
                    half=(math.abs(frame.RightVector.Y)*part.Size.X+math.abs(frame.UpVector.Y)*part.Size.Y
                        +math.abs(frame.LookVector.Y)*part.Size.Z)*0.5
                end
                upper=math.max(upper,delta.Y+half);lower=math.max(lower,-delta.Y+half)
                if name=="Head"then headReach=math.clamp(delta.Magnitude+part.Size.Y*0.5,0,4)
                elseif name:find("Leg",1,true)or name:find("Foot",1,true)then
                    hasFeet=true;legReach=math.max(legReach,math.clamp(delta.Magnitude+part.Size.Y*0.5,0,4))
                end
            end
        end
        if not valid then inputEcho.bodyShapes[root]=nil;return 0,0 end
        upper=math.max(upper,headReach)
        lower=math.max(lower,hasFeet and legReach or headReach)
        if not hasFeet then upper=math.max(upper,headReach);lower=math.max(lower,headReach)end
        upper,lower=math.clamp(upper,0,4),math.clamp(lower,0,4)
        local shape=inputEcho.bodyShapes[root]
        if shape and shape.size==root.Size then
            upper,lower=math.max(upper,shape.upper),math.max(lower,shape.lower)
        end
        -- Flipping/posing an avatar must not collapse its defensive capsule.
        inputEcho.bodyShapes[root]={upper=upper,lower=lower,size=root.Size}
        return upper,lower
    end
    inputEcho.bodyHeight=function(root)
        local upper,lower=inputEcho.bodyExtents(root)
        return math.max(upper,lower)
    end
    inputEcho.updateRootTrail=function(root,now,position,velocity,previous)
        local trail=inputEcho.rootTrail
        local elapsed=previous and now-previous.at or 0
        local jump=previous and (position-previous.position).Magnitude or 0
        if not trail or trail.root~=root or elapsed<0 or elapsed>0.15
            or jump>math.max(12,velocity.Magnitude*math.max(0,elapsed)*3+4) then
            inputEcho.trailSerial=(inputEcho.trailSerial or 0)+1
            trail={root=root,samples={},dashUntil=-math.huge,serial=inputEcho.trailSerial}
            inputEcho.rootTrail=trail
        end
        for i=#trail.samples,1,-1 do if now-trail.samples[i].at>0.12 then table.remove(trail.samples,i)end end
        local horizontal=Vector3.new(velocity.X,0,velocity.Z).Magnitude
        if horizontal>=70 then trail.dashUntil=now+0.12 end
        if velocity.Y>=25 then
            if not trail.jumpOriginY or previous and velocity.Y-(previous.velocity and previous.velocity.Y or 0)>15 then
                trail.jumpOriginY=previous and previous.position.Y or position.Y
            end
            trail.jumpRise=math.max(0,position.Y-trail.jumpOriginY)
        elseif velocity.Y<=0 then trail.jumpOriginY,trail.jumpRise=nil,0 end
        local last=trail.samples[#trail.samples]
        if not last or now-last.at>=0.002 then table.insert(trail.samples,{at=now,position=position})end
        while #trail.samples>32 do table.remove(trail.samples,1)end
    end
    inputEcho.rootVelocity=function(root,now)
        local physical=root.AssemblyLinearVelocity
        local previous=inputEcho.rootSample
        local position=root.Position
        if previous and previous.root==root and previous.at==now
            and previous.position==position and previous.physical==physical then return previous.velocity end
        local selected=physical
        if previous and previous.root==root then
            local elapsed=now-previous.at
            local delta=position-previous.position
            if elapsed>=0.001 and elapsed<=0.1 and delta.Magnitude>0.005 then
                -- A blink is a new pose, not a velocity to extrapolate.
                local limit=math.max(12,physical.Magnitude*elapsed*3+4)
                if delta.Magnitude<=limit then
                    local measured=delta/elapsed
                    -- CFrame-driven dashes can leave AssemblyLinearVelocity at zero.
                    -- Use only fresh motion, never an old dash after it stops.
                    if physical.Magnitude<=2 and measured.Magnitude>=15 then selected=measured
                    elseif physical.Magnitude>2 and measured.Magnitude>=15
                        and physical.Unit:Dot(measured.Unit)<0.5 then selected=measured end
                end
            end
        end
        inputEcho.updateRootTrail(root,now,position,selected,previous)
        inputEcho.rootSample={root=root,at=now,position=position,physical=physical,velocity=selected}
        return selected
    end
    inputEcho.capsuleTime=function(offset,velocity,radius,height)
        if not height or height<=0 then return hitTime(offset,velocity,radius) end
        local up=Vector3.new(0,height,0)
        local result=math.min(hitTime(offset-up,velocity,radius),hitTime(offset+up,velocity,radius))
        -- Intersection of the infinite radial cylinder and the vertical slab.
        local a=velocity.X*velocity.X+velocity.Z*velocity.Z
        local b=offset.X*velocity.X+offset.Z*velocity.Z
        local c=offset.X*offset.X+offset.Z*offset.Z-radius*radius
        local enter,leave=0,math.huge
        if a<1e-8 then
            if c>0 then return result end
        else
            local discriminant=b*b-a*c
            if discriminant<0 then return result end
            local square=math.sqrt(discriminant)
            leave=(-b+square)/a
            enter=c>0 and b<0 and c/(-b+square) or (-b-square)/a
        end
        if math.abs(velocity.Y)<1e-8 then
            if math.abs(offset.Y)>height then return result end
        else
            local lower=(-height-offset.Y)/velocity.Y
            local upper=(height-offset.Y)/velocity.Y
            enter=math.max(enter,math.min(lower,upper))
            leave=math.min(leave,math.max(lower,upper))
        end
        enter=math.max(0,enter)
        return enter<=leave and math.min(result,enter) or result
    end

    local function curvedHitTime(offset, relative, acceleration, radius, horizon,bodyHeight)
        local point, count = offset, 12
        local step = horizon / count
        for i = 1, count do
            local t = i * step
            local nextPoint = offset + relative * t + acceleration * (0.5 * t * t)
            local entry = inputEcho.capsuleTime(point,(nextPoint-point)/step,radius,bodyHeight)
            if entry <= step then return (i - 1) * step + entry end
            point = nextPoint
        end
        return math.huge
    end

    local function estimate(record, root, now, dt, lead)
        local velocity, discontinuity = velocityOf(record, now)
        if not finiteVector(root.Position) or not finiteVector(root.AssemblyLinearVelocity) then return nil end
        if discontinuity then
            if record.velocitySource=="teleport-resample" and targetsUs(record.target)==true
                and (record.ball.Position-root.Position).Magnitude<=options.closeRange then
                local actual,credible=physicsVelocity(record.ball)
                if not credible or actual.Magnitude<2 then return nil end
                velocity=actual
            else return nil end
        end
        local speedIncrease=inputEcho.sampleSpeedIncrease(record,now)
        local playerVelocity=inputEcho.rootVelocity(root,now)
        local relative = velocity - playerVelocity
        local speed = relative.Magnitude
        local offset = record.ball.Position - root.Position
        local distance = offset.Magnitude
        local closing = distance > 0.001 and -offset:Dot(relative) / distance or speed
        local radius = math.clamp(math.max(record.ball.Size.X, record.ball.Size.Y,
            record.ball.Size.Z) * 0.5, 0.25, 5)
            + math.clamp(math.max(root.Size.X, root.Size.Z) * 0.5, 1, 3) + 2.5
        -- This is a tunable prediction boundary, not a claimed server hitbox.
        -- Live V5.3 death samples commonly remained outside the old 4.5-stud sphere.
        radius = math.max(radius, options.radiusStuds or 0)

        local reversalThreshold = math.max(2, speed * 0.12)
        -- A velocity sign change without travel is not a new return.
        -- Only target changes or the measured excursion below rearm input.

        if record.attempts>0 and not record.returnOrigin then record.returnOrigin=root.Position end
        local returnDistance=(record.ball.Position-(record.returnOrigin or root.Position)).Magnitude
        -- Sum spatial evidence over the continuous observation interval.
        -- Small steps can form a genuine excursion; player motion cannot,
        -- because returnDistance uses the frozen first-input origin.
        -- A fast return can cover the entire close duel between frames.
        -- Frame duration must not require a larger excursion than that duel.
        local rangeStep=math.clamp(speed*math.min(dt,0.05)*0.1,2,4)
        if record.attempts>0 and record.lastDistance
            and now-(record.distanceAt or now)<=0.12 then
            record.rangeFloor=math.min(record.rangeFloor or record.lastDistance,returnDistance)
            if not record.rangePeak and returnDistance-record.rangeFloor>=rangeStep then
                record.rangePeak,record.rangeAwayAt=returnDistance,now
                traceEvent(record,now,"observed-outgoing",string.format("distance=%.1f",distance))
                -- A real outward excursion ends this held pulse early. The
                -- next return still must obey key-up gap and configured CPS.
                if heldTrace and heldTrace==record.trace then releaseInput() end
            elseif record.rangePeak and returnDistance>record.rangePeak then
                record.rangePeak,record.rangeAwayAt=returnDistance,now
            elseif record.rangePeak and record.rangePeak-returnDistance>=rangeStep
                and now-record.rangeAwayAt<=0.12 and closing>reversalThreshold then
                resetFlight(record)
                traceEvent(record,now,"range-rearmed",string.format("distance=%.1f",distance))
            elseif record.rangeAwayAt and now-record.rangeAwayAt>0.12 then
                record.rangePeak,record.rangeAwayAt,record.rangeFloor=nil,nil,returnDistance
            end
        else
            record.rangePeak,record.rangeAwayAt,record.rangeFloor=nil,nil,returnDistance
        end
        record.lastDistance,record.distanceAt=returnDistance,now

        -- Only observed incoming motion renews the short replication grace.
        -- A grace input must never extend its own lifetime.
        if speed >= 2 and closing > math.max(2, speed * 0.5) then
            record.lastApproachAt = now
        end
        local previous = record.previousVelocity
        local elapsed = record.velocityAt and now - record.velocityAt or dt
        local acceleration = record.acceleration * math.exp(-20 * math.max(elapsed, 0))
        if previous.Magnitude > 5 and velocity.Magnitude > 5 and elapsed >= 0.001 then
            local alignment = math.clamp(previous.Unit:Dot(velocity.Unit), -1, 1)
            local turnRate = math.acos(alignment) / elapsed
            if alignment > 0.35 and turnRate > 0.15 then
                local change = (velocity - previous) / elapsed
                -- Predict turning rather than inventing a bend from speed alone.
                change = change - velocity.Unit * change:Dot(velocity.Unit)
                local limit = math.max(100, velocity.Magnitude * 12)
                if change.Magnitude > limit then change = change.Unit * limit end
                acceleration = record.acceleration:Lerp(change, 1 - math.exp(-35 * elapsed))
            elseif alignment <= 0.35 then
                acceleration = Vector3.zero
            end
        end
        record.previousVelocity, record.acceleration, record.velocityAt = velocity, acceleration, now
        local poseAge=record.movedAt and now-record.movedAt<=0.12
            and math.clamp(now-record.sampledAt,0,math.min(0.075,
                math.max(record.sampleInterval or 1/60,1/60)*1.5)) or 0
        local predictionWindow=lead+poseAge
        local upper,lower=inputEcho.bodyExtents(root)
        local bodyHeight,bodyCenter=(upper+lower)*0.5,(upper-lower)*0.5
        local bodyOrigin=offset-Vector3.new(0,bodyCenter,0)
        local bodyOffset=bodyOrigin-Vector3.new(0,math.clamp(bodyOrigin.Y,-bodyHeight,bodyHeight),0)
        local worldClosing=distance>0.001 and -offset:Dot(velocity)/distance or velocity.Magnitude
        local footContact=offset.Y<0 and bodyOffset.Magnitude<=radius+0.5
            and velocity.Magnitude>=2 and worldClosing>math.max(2,velocity.Magnitude*0.1)
        local eta,mode=inputEcho.capsuleTime(bodyOrigin,relative,radius,bodyHeight),"Prediction"
        local curveActive = options.curves and closing > 1
            and acceleration.Magnitude > math.max(5, velocity.Magnitude * 0.15)
        if curveActive then
            eta = curvedHitTime(bodyOrigin,relative,acceleration,radius,predictionWindow,bodyHeight)
            mode = "Curve prediction"
        end

        -- A verified homing target can miss the straight root-centred sphere.
        -- Use the entire reaction window here, not a fixed 60 ms tail.
        -- closeRange bounds fresh close-target assistance, not distant prediction.
        local guardRange = radius + 2 + math.max(0, closing) * predictionWindow
        local nearGuard = distance <= guardRange and closing > math.max(2, speed * 0.5)
        -- A radial fallback must not undo a measured curve that bends away.
        if nearGuard and eta > predictionWindow and (not curveActive or distance <= radius + 0.75) then
            eta = math.max(0, distance - radius - 1) / closing
            mode = "Near-target fallback"
        end
        -- Track a confirmed homing turn above the body before the apex.
        -- Requiring an entire radius of vertical clearance excluded oblique
        -- descending shots while they were already approaching the torso.
        if record.attempts==0 and targetsUs(record.target)==true and not record.stoppedAt
            and offset.Y>upper+0.5 and velocity.Magnitude>=20 and previous.Magnitude>=20 then
            local length=bodyOrigin.Magnitude
            local cosine=length>0 and -bodyOrigin:Dot(velocity)/(length*velocity.Magnitude) or 0
            local before=length>0 and -bodyOrigin:Dot(previous)/(length*previous.Magnitude) or 0
            if cosine>=0.45 and cosine-before>=0.003 then
                if now-(record.overheadTurnAt or -math.huge)>=0.006 then
                    record.overheadTurnHits=now-(record.overheadTurnAt or -math.huge)<=0.06 and (record.overheadTurnHits or 0)+1 or 1
                    record.overheadTurnAt=now
                end
            elseif now-(record.overheadTurnAt or -math.huge)>0.06 then record.overheadTurnHits=0 end
            local radialAcceleration=speedIncrease*math.max(0,cosine)
            if (record.overheadTurnHits or 0)>=2 and radialAcceleration>1
                and now-(record.overheadTurnAt or -math.huge)<=0.06
                and velocity.Y< -2 and record.ball.AssemblyLinearVelocity.Y< -2
                and closing>math.max(2,velocity.Magnitude*0.35) then
                local gap=math.max(0,bodyOffset.Magnitude-radius-1)
                local accelerated=2*gap/(closing+math.sqrt(closing*closing+2*radialAcceleration*gap))
                if accelerated<=predictionWindow and accelerated<eta then
                    eta,mode=accelerated,"Overhead acceleration guard"
                end
            end
        end
        local jumpProjection=0
        local jumpTrail=inputEcho.rootTrail
        local horizontalOffset=Vector3.new(offset.X,0,offset.Z)
        local horizontalRelative=Vector3.new(relative.X,0,relative.Z)
        local ballHorizontal=Vector3.new(velocity.X,0,velocity.Z).Magnitude
        local playerHorizontal=Vector3.new(playerVelocity.X,0,playerVelocity.Z).Magnitude
        if record.attempts==0 and targetsUs(record.target)==true and not record.stoppedAt
            and jumpTrail and jumpTrail.root==root and (jumpTrail.jumpRise or 0)>=0.5
            and playerVelocity.Y>=25 and playerHorizontal<70 and velocity.Y>2 and ballHorizontal>=20
            and offset.Y< -lower and -offset.Y<=(jumpTrail.jumpRise or 0)+lower+radius then
            local length=horizontalOffset.Magnitude
            local approach=length>0.001 and -horizontalOffset:Dot(horizontalRelative)/length or 0
            if approach>math.max(2,ballHorizontal*0.35)then
                -- Do not treat upward local movement as guaranteed evasion
                -- of a homing target. Account for inbound pose transport once.
                local inbound=options.compensatePing and math.min((inputEcho.effectiveRtt or (options.pingFloorMs or 55)/1000)*0.5,0.05)or 0
                local horizontalEta=math.max(0,length-radius-1)/approach
                if horizontalEta<=predictionWindow+inbound and horizontalEta-inbound<eta then
                    eta,mode,closing=math.max(0,horizontalEta-inbound),"Jump approach guard",approach
                    jumpProjection=math.max(0,-offset.Y-lower)
                end
            end
        end
        local dashLag,dashDistance=0,0
        local turnEta,turnLag,turnDistance,turnApproach=math.huge,0,0,0
        local trail=inputEcho.rootTrail
        if options.compensatePing and record.attempts==0 and targetsUs(record.target)==true
            and not record.stoppedAt and trail and trail.root==root and now<=trail.dashUntil
            and velocity.Magnitude>=2 then
            local observed=inputEcho.responseBudgetAt and now-inputEcho.responseBudgetAt<=15
                and now>=inputEcho.responseBudgetAt and inputEcho.responseBudget or 0
            local lagWindow=math.min(0.1,math.max((inputEcho.effectiveRtt or (options.pingFloorMs or 55)/1000)*0.5,observed or 0))
            if record.dashTrailSerial~=trail.serial then
                record.dashTrailSerial=trail.serial;record.dashTurnHits,record.dashTurnAt=nil,nil
            end
            -- A fast local dash pose can be ahead of its replicated pose.
            -- Test only the short observed trail, with the original capsule.
            -- This never rearms an already attempted flight or enables spam.
            for _,sample in ipairs(trail.samples)do
                local age=now-sample.at
                local separation=(root.Position-sample.position).Magnitude
                if age>=0.008 and age<=lagWindow+0.000001 and separation>=0.5 and separation<=24 then
                    local historical=record.ball.Position-sample.position-Vector3.new(0,bodyCenter,0)
                    local length=historical.Magnitude
                    local approach=length>0.001 and -historical:Dot(velocity)/length or velocity.Magnitude
                    if approach>math.max(2,velocity.Magnitude*0.2)then
                        local candidate=curveActive and curvedHitTime(historical,velocity,acceleration,radius,predictionWindow,bodyHeight)
                            or inputEcho.capsuleTime(historical,velocity,radius,bodyHeight)
                        if candidate<=predictionWindow and candidate<eta then
                            eta,mode,closing=candidate,"Dash trail guard",approach
                            dashLag,dashDistance=age,separation
                        end
                        if candidate>predictionWindow and previous.Magnitude>=2 and length>0.001
                            and acceleration.Magnitude>velocity.Magnitude*0.5 then
                            local alignment=approach/velocity.Magnitude
                            local before=-historical:Dot(previous)/(length*previous.Magnitude)
                            local radial=math.max(0,length-radius-1)/approach
                            if alignment>=0.45 and alignment-before>=0.003
                                and radial<=predictionWindow and radial<turnEta then
                                turnEta,turnLag,turnDistance,turnApproach=radial,age,separation,approach
                            end
                        end
                    end
                end
            end
            if turnEta<math.huge then
                if now-(record.dashTurnAt or -math.huge)>=0.006 then
                    record.dashTurnHits=now-(record.dashTurnAt or -math.huge)<=0.06 and (record.dashTurnHits or 0)+1 or 1
                    record.dashTurnAt=now
                end
                if (record.dashTurnHits or 0)>=2 and turnEta<eta then
                    eta,mode,closing=turnEta,"Dash homing guard",turnApproach
                    dashLag,dashDistance=turnLag,turnDistance
                end
            elseif now-(record.dashTurnAt or -math.huge)>0.06 then record.dashTurnHits=0 end
        end
        -- Broad phase: a sphere expanded by relative travel during the SAME
        -- reaction window. Do not feed this radius back into hitTime: that
        -- would apply the anticipation twice. Curves add a travel bound.
        if eta<math.huge then eta=math.max(0,eta-poseAge) end
        local sphereRadius=radius+bodyHeight+math.abs(bodyCenter)+1+speed*predictionWindow+dashDistance+jumpProjection
            +(mode=="Overhead acceleration guard" and 0.5*speedIncrease*predictionWindow*predictionWindow or 0)
            +(curveActive and 0.5*acceleration.Magnitude*predictionWindow*predictionWindow or 0)
        return {distance = distance, eta = eta, speed = speed, closing = closing,
            mode = mode, radius = radius, velocity = velocity,sphereRadius=sphereRadius,poseAge=poseAge,
            stopped=record.stoppedAt~=nil,bodyHeight=bodyHeight,bodyDistance=bodyOffset.Magnitude,
            overhead=upper>0 and offset.Y>upper,underfoot=offset.Y<0,footContact=footContact,
            bodyCenter=bodyCenter,bodyUpper=upper,bodyLower=lower,playerVelocity=playerVelocity,
            dashTrailLag=dashLag,dashTrailDistance=dashDistance,speedIncrease=speedIncrease,
            jumpRise=jumpTrail and jumpTrail.jumpRise or 0,jumpProjection=jumpProjection}
    end

    local function canSend(record, data, now, lead)
        if data.stopped then return false,"observed-ball-stop" end
        if data.prearm and options.closeSpam and targetsUs(record.target)==false
            and record.contactUntil and now<=record.contactUntil then return true,"Contact prearm" end
        -- Do not spend the next block while the first deflection is still
        -- being replicated. A new target leg or observed return rearms this.
        if record.attempts>0 then
            -- A shot first attempted at long range never turns into a repeat
            -- merely because that SAME shot has now reached the close zone.
            if options.closeSpam and data.clash and targetsUs(record.target)==true
                and record.firstSentDistance
                and (record.firstSentBodyDistance or record.firstSentDistance)<=options.closeRange
                and record.firstSentAt and now-record.firstSentAt>=0
                and (now-record.firstSentAt<=0.12
                    or data.contact and record.contactUntil and now<=record.contactUntil)
                and finiteNumber(data.speed) and data.speed>=2
                and finiteNumber(data.eta) and data.eta<=math.min(lead,0.07)
                and (data.bodyDistance or data.distance)<=options.closeRange
                and (data.closing>math.max(2,data.speed*0.1)
                    or data.footContact==true
                    or data.overhead and data.bodyDistance<=data.radius+0.5
                        and data.closing>=-math.max(2,data.speed*0.05)
                    -- Running/jumping can reverse root-centred closing while
                    -- the moving ball still overlaps the body's contact zone.
                    or data.contact and data.bodyDistance and data.bodyDistance<=data.radius+0.5
                        and record.contactUntil and now<=record.contactUntil
                        and finiteVector(data.velocity) and data.velocity.Magnitude>=2)
                then return true,"Close clash spam" end
            return false,"awaiting-new-return"
        end
        -- During a very close return the target attribute can arrive before the
        -- new velocity. Allow one acquisition attempt in the existing boundary;
        -- normal trajectory and outward-motion rules apply to other samples.
        if options.closeSpam and record.attempts==0 and record.gotTargetAt
            and now-record.gotTargetAt>=0 and now-record.gotTargetAt<=0.05
            and targetsUs(record.target)==true and finiteNumber(data.distance)
            and finiteNumber(data.radius) and finiteNumber(data.speed)
            -- Target replication may precede the incoming velocity/pose.
            -- Allow one fresh-target input within a short speed margin;
            -- the configured close range remains a hard upper bound.
            and data.distance<=math.min(options.closeRange,data.radius+0.75
                + math.max(0,data.speed)*math.min(lead,0.06)) then
            return true,"Close target acquired"
        end
        if not finiteNumber(data.speed) then return false, "speed-unavailable" end
        if data.speed < 2 then return false,"speed-unavailable" end
        if data.sphereRadius and (not finiteNumber(data.sphereRadius)
            or data.distance>data.sphereRadius) then return false,"outside-dynamic-sphere" end
        if data.eta > lead then return false, "eta-outside-window" end
        if data.closing < -math.max(2, data.speed * 0.05) and not data.footContact then return false, "moving-away" end
        -- At an existing overlap, lateral motion must not suppress the input.
        if data.closing <= 1 and (data.bodyDistance or data.distance) > data.radius + 0.75 then return false, "not-approaching" end
        -- Fast approach can reach the player before the spatial close range
        -- is replicated. Use a short arrival-time gate as well as distance.
        local close = options.closeSpam and (data.distance <= options.closeRange
            or data.eta <= math.min(lead,0.08))
        return true,(data.mode=="Dash trail guard" or data.mode=="Dash homing guard" or data.mode=="Overhead acceleration guard" or data.mode=="Jump approach guard") and data.mode or close and "Close return" or data.mode
    end

    local function timingWindow(dt, smoothedFrame, networkPing, deadline, now)
        -- Use the larger available network/data RTT as a bounded allowance.
        -- This is not a timestamp of the ball or a server collision estimate.
        local observed=inputEcho.responseBudgetAt and now-inputEcho.responseBudgetAt<=15
            and now>=inputEcho.responseBudgetAt and inputEcho.responseBudget or 0
        -- Observed activation is a client signal, not pure network latency.
        -- Use it as a bounded allowance without summing it with RTT again.
        local network = options.compensatePing and math.max(math.min(networkPing*0.5,0.1),math.min(observed or 0,0.15)) or 0
        local frame = math.clamp(math.max(dt, smoothedFrame), 1 / 240, 0.08)
        local inputWait = math.clamp(deadline - now, 0, 1 / options.cps)
        return math.clamp(options.leadMs / 1000 + network + frame + inputWait, 0.025, 0.3)
    end

    advanceDeadline = function(deadline, now, cps)
        local following = deadline + 1 / cps
        -- Keep phase across FPS/CPS mismatches; discard backlog after a pause.
        return following > now and following or now + 1 / cps
    end
    -- END AUTO PARRY CORE


    inputEcho.opponents={at=-math.huge,items={}}
    inputEcho.closeContext=function(record,root,data,now)
        if not options.closeSpam or (data.bodyDistance or data.distance)>options.closeRange then return false end
        -- Use the same vertical body geometry as incoming-ball prediction.
        -- Jumping changes vertical separation, not the horizontal close range.
        local function nearby(other,limit)
            local delta=other.Position-root.Position
            local height=inputEcho.bodyHeight(root)+inputEcho.bodyHeight(other)
            local vertical=math.max(0,math.abs(delta.Y)-height)
            return Vector3.new(delta.X,vertical,delta.Z).Magnitude<=limit
        end
        -- Repeated verified owner changes provide a fallback for training bots
        -- whose model is not exposed in the usual character folders.
        local rapid=record.rapidUntil~=nil and now<=record.rapidUntil
        if record.lastOpponent==nil then return rapid end
        local isBot=type(record.lastOpponent)=="string" and record.lastOpponent:upper():match("^BOT")~=nil
        local cache=inputEcho.opponents
        if now-cache.at>=0.05 or cache.target~=record.lastOpponent
            or isBot and rapid and now-(inputEcho.npcActorsAt or -math.huge)>=1 then
            cache.at,cache.target,cache.items=now,record.lastOpponent,{}
            local seen={}
            local function add(model,otherPlayer)
                if not model or model==player.Character or seen[model] then return end
                seen[model]=true
                local ok,r,h=pcall(function()
                    return model:FindFirstChild("HumanoidRootPart"),model:FindFirstChildOfClass("Humanoid")
                end)
                if ok and r and h then
                    table.insert(cache.items,{model=model,root=r,humanoid=h,player=otherPlayer})
                end
            end
            local ok,others=pcall(function()return Players:GetPlayers()end)
            if ok and type(others)=="table" then
                for _,other in ipairs(others)do if other~=player then add(other.Character,other)end end
            end
            local alive=workspace:FindFirstChild("Alive")
            if alive then for _,model in ipairs(alive:GetChildren())do add(model)end end
            add(workspace:FindFirstChild(tostring(record.lastOpponent)))
            if isBot and rapid then
                if now-(inputEcho.npcActorsAt or -math.huge)>=1 then
                    inputEcho.npcActorsAt,inputEcho.npcActors=now,{}
                    pcall(function()
                        for _,object in ipairs(workspace:GetDescendants())do
                            if object:IsA("Humanoid") and object.Parent then
                                table.insert(inputEcho.npcActors,object.Parent)
                            end
                        end
                    end)
                end
                for _,model in ipairs(inputEcho.npcActors or {})do add(model)end
            end
        end
        local known=false
        for _,item in ipairs(cache.items)do
            local other=item.player
            local matches=item.model.Name==tostring(record.lastOpponent)
                or other and (record.lastOpponent==other.Name or record.lastOpponent==other.UserId
                    or record.lastOpponent==tostring(other.UserId))
            if matches then
                known=true
                if item.root~=root and item.root.Parent~=nil and item.humanoid.Health>0
                    and finiteVector(item.root.Position)
                    and nearby(item.root,options.closeRange) then
                    data.opponentRoot=item.root
                    data.opponentDistance=(item.root.Position-root.Position).Magnitude
                    return true
                end
            end
        end
        if not known and isBot and rapid then
            local only=nil
            for _,item in ipairs(cache.items)do
                if not item.player and item.root~=root and item.root.Parent~=nil and item.humanoid.Health>0
                    and finiteVector(item.root.Position)
                    and nearby(item.root,math.min(options.closeRange,12)) then
                    if only then only=false;break end
                    only=item
                end
            end
            if only then
                data.opponentRoot=only.root
                data.opponentDistance=(only.root.Position-root.Position).Magnitude
                data.inferredBot=true
                return true
            end
        end
        -- A known opponent leaving or dying overrides the temporal fallback.
        return not known and rapid
    end

    inputEcho.enrichContact=function(record,root,data,now)
        data.clash=inputEcho.closeContext(record,root,data,now)
        local contactRange=math.min(options.closeRange,12)
        local opponentDistance=data.opponentDistance
        if data.opponentRoot and (data.bodyHeight or 0)>0 then
            local delta=data.opponentRoot.Position-root.Position
            local vertical=math.max(0,math.abs(delta.Y)-data.bodyHeight-inputEcho.bodyHeight(data.opponentRoot))
            opponentDistance=Vector3.new(delta.X,vertical,delta.Z).Magnitude
        end
        data.contact=data.clash and (data.bodyDistance or data.distance)<=contactRange
            and (opponentDistance==nil or opponentDistance<=contactRange)
        data.targetAtEvaluation=record.target
        data.prearm=false
        -- Only a previously armed, geometrically verified duel may send
        -- between ownership updates. Repeated inputs never renew this lease.
        if targetsUs(record.target)==false and data.contact and not data.stopped
            and record.contactUntil and now<=record.contactUntil
            and record.contactProbe and record.contactProbe.down
            and record.contactRoot~=nil and record.contactRoot==data.opponentRoot
            and finiteNumber(data.speed) and data.speed>=2
            and now-record.sampledAt<=math.min(0.075,
                math.max(record.sampleInterval or 1/60,1/60)*2+0.002) then
            local segment=data.opponentRoot.Position-root.Position
            local length2=segment:Dot(segment)
            local offset=record.ball.Position-root.Position
            local fraction=length2>0.001 and math.clamp(offset:Dot(segment)/length2,0,1) or 0
            local missOffset=offset-segment*fraction
            local height=data.bodyHeight or 0
            local miss=(missOffset-Vector3.new(0,math.clamp(missOffset.Y,-height,height),0)).Magnitude
            data.prearm=miss<=data.radius+1
        end
        if data.stopped then record.contactUntil,record.contactRoot=nil,nil end
    end

    logRelease = function(reason, detail, trace)
        trace=trace or heldTrace
        if trace then traceEvent({trace=trace},os.clock(),reason,detail) end
    end
    local function observeF(input,processed,down)
        if input.KeyCode~=Enum.KeyCode.F then return end
        inputEcho[down and "down" or "up"]+=1
        if processed then inputEcho.processed+=1 end
        local probe=lastProbe
        if probe and os.clock()-probe.at<=0.25 then
            probe[down and "down" or "up"]=true
            if down and probe.tap and held and heldTrace==probe.trace then
                local generation=releaseGeneration
                task.defer(function()
                    if not disposed and lastProbe==probe and generation==releaseGeneration then releaseInput() end
                end)
            end
            logRelease(down and "client-F-down" or "client-F-up",
                string.format("%s UI=%s lag=%.1fms",probe.backend,tostring(processed),
                    (os.clock()-probe.at)*1000),probe.trace)
        end
    end
    connect(UIS.InputBegan,function(input,processed)observeF(input,processed,true)end)
    connect(UIS.InputEnded,function(input,processed)observeF(input,processed,false)end)

    local function trackCharacter(character)
        if lastCharacter == character then return end
        if deathConnection then deathConnection:Disconnect(); deathConnection = nil end
        lastCharacter = character
        resetTracking()
        releaseInput()
    end

    ui.inputFocused=function()return windowFocused end
    ui.autoPlayContext=function()
        local character=player.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local alive=workspace:FindFirstChild("Alive")
        local active=false
        if character and alive then pcall(function()active=character:IsDescendantOf(alive)end)end
        local opponent,incoming=nil,false
        local distance=math.huge
        for _,record in pairs(records)do
            if targetsUs(record.target)==true then incoming=true end
            if record.lastOpponent and root then
                local d=(record.ball.Position-root.Position).Magnitude
                if d<distance then distance,opponent=d,record.lastOpponent end
            end
        end
        return {enabled=options.enabled,opponent=opponent,incoming=incoming,activeRound=active or incoming}
    end
    toggle(basic, "Auto Parry", 34, false, function(value)
        options.enabled = value
        sessionText.Text = value and "Auto Parry enabled  ·  F key" or "Auto Parry is off"
        frameError = nil
        resetTracking()
        releaseInput()
        show(value and "Waiting for ball..." or "Disabled", "F-key inputs; server result unconfirmed", true)
    end)
    toggle(left, "Curve prediction", 34, options.curves, function(value) options.curves = value end)
    slider(basic, "Reaction lead (ms)", 78, 25, 160, options.leadMs,
        function(value) options.leadMs = value end)
    toggle(left, "Ping compensation", 76, true,
        function(value) options.compensatePing = value end)
    toggle(right, "Auto spam in close clashes", 34, options.closeSpam, function(value) options.closeSpam = value end)
    slider(right, "Close range (studs)", 76, 8, 45, options.closeRange,
        function(value) options.closeRange = value end)
    slider(right, "Max inputs / second", 138, 10, 100, options.cps,
        function(value)
            options.cps = value
            nextInputAt = lastInput + 1 / value
        end)

    slider(left, "Prediction radius (studs)", 118, 4, 16, options.radiusStuds,
        function(value) options.radiusStuds = value end)
    slider(left, "Normal F hold (ms)", 180, 8, 40, options.holdMs,
        function(value) options.holdMs = value end)

    local backendButton = create("TextButton", {
        Size = UDim2.new(1,-20,0,28), Position = UDim2.fromOffset(10,244),
        BackgroundColor3=C.card, BorderSizePixel=0, Text="Input API: Auto",
        Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=C.text,
    }, left)
    corner(backendButton, 6)
    local backendModes, backendIndex = {"Auto", "Keyboard", "VIM", "VirtualInput"}, 1
    connect(backendButton.Activated, function()
        if not releaseInput() then show("Key release failed",inputError,true); return end
        backendIndex = backendIndex % #backendModes + 1
        options.inputBackend = backendModes[backendIndex]
        retryInputAt, inputError, backends = 0, "", nil
        backendButton.Text = "Input API: " .. options.inputBackend
    end)
    local traceButton = create("TextButton", {
        Size = UDim2.new(1,-4,0,30), Position = UDim2.fromOffset(0,322),
        BackgroundColor3=C.card, BorderSizePixel=0, Text="Flight trace / close",
        Font=Enum.Font.GothamMedium, TextSize=12, TextColor3=C.text,
    }, advancedBody)
    corner(traceButton, 6)
    tracePanel = create("ScrollingFrame", {
        Size=UDim2.new(1,-4,0,280), Position=UDim2.fromOffset(0,554),
        CanvasSize=UDim2.fromOffset(0,0), AutomaticCanvasSize=Enum.AutomaticSize.Y, ScrollBarThickness=4,
        ScrollBarImageColor3=C.accentDim, ScrollingDirection=Enum.ScrollingDirection.Y,
        BackgroundColor3=C.panel, BorderSizePixel=0, Visible=false,
    },advancedBody)
    corner(tracePanel,7)
    -- A read-only TextBox still captures keyboard focus in Roblox. A label
    -- keeps inspecting the journal from consuming F or pausing combat.
    local traceBox = create("TextLabel", {
        Size=UDim2.new(1,-16,0,0), AutomaticSize=Enum.AutomaticSize.Y, Position=UDim2.fromOffset(4,4),
        BackgroundTransparency=1, Text="", TextWrapped=true, TextSize=12, Font=Enum.Font.GothamMedium,
        TextColor3=C.text, TextXAlignment=Enum.TextXAlignment.Left,
        TextYAlignment=Enum.TextYAlignment.Top,
    },tracePanel)
    local copyDeathButton=create("TextButton",{
        Name="CopyDeathReport",Size=UDim2.fromOffset(128,22),Position=UDim2.new(1,-136,0,-2),
        BackgroundColor3=C.card,BorderSizePixel=0,Text="Copy death report",TextSize=10,
        TextColor3=C.text,Font=Enum.Font.GothamMedium,AutoButtonColor=false,
    },diagnosticCard)
    corner(copyDeathButton,5)
    connect(copyDeathButton.Activated,function()
        local report="Hatred jump trace | "..inputEcho.latencyText
            ..string.format(" | activation allowance %.0fms | samples %d\n",(inputEcho.responseBudget or 0)*1000,#(inputEcho.activationSamples or {}))
            .."Activation: "..inputEcho.activationInfo.."\nDeath: "..persistentDeath.."\n"
            ..(frozenTrace~="" and frozenTrace or renderTrace())
        local ok=typeof(setclipboard)=="function" and pcall(setclipboard,report)
        show(ok and "Death report copied" or "Clipboard unavailable",
            ok and "Paste the report into this chat" or "Open Flight trace to read the report",true)
    end)
    connect(traceButton.Activated,function()
        tracePanel.Visible = not tracePanel.Visible
        if tracePanel.Visible then
            tracePanel.CanvasPosition = Vector2.zero
            traceBox.Text = frozenTrace ~= "" and frozenTrace or renderTrace()
            -- Wrapped text and its scroll extent adapt to every window width.
        end
        refreshCombatCanvas()
    end)

    local testButton = create("TextButton", {
        Size = UDim2.new(1, -20, 0, 30), Position = UDim2.fromOffset(10, 250),
        BackgroundColor3 = C.card, BorderSizePixel = 0, Text = "Test F (one input)",
        Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = C.text,
        AutoButtonColor = false,
    }, right)
    corner(testButton, 6)
    local lastInputLabel = text(right, "Last auto input: none", UDim2.new(1, -20, 0, 20),
        UDim2.fromOffset(10, 284), 10, C.dim)
    connect(testButton.Activated, function()
        if not windowFocused or UIS:GetFocusedTextBox() then return end
        local now = os.clock()
        if held or now < nextInputAt or now < keyReadyAt then return end
        local ok = dispatch(now)
        show(ok and "F input dispatched" or "Input unavailable",
            ok and "Check the game response manually" or inputError, true)
    end)

    connect(player.CharacterAdded, trackCharacter)
    connect(UIS.WindowFocusReleased, function()
        windowFocused=false
        releaseInput()
        -- Keep the spent-flight guard and contact context across Alt+Tab.
        show("Background mode", "Roblox-scoped input only", true)
        if requestCombatCheck then requestCombatCheck(0,"focus-released")end
    end)
    connect(UIS.WindowFocused,function()
        windowFocused=true
        releaseInput()
        if requestCombatCheck then requestCombatCheck(0,"focus-restored")end
    end)
    connect(UIS.InputBegan,function(input)
        -- Our synthetic F events must never be treated as focus evidence.
        if input.KeyCode~=Enum.KeyCode.F and
            (input.UserInputType==Enum.UserInputType.MouseButton1
                or input.UserInputType==Enum.UserInputType.MouseButton2
                or input.UserInputType==Enum.UserInputType.Keyboard) then
            windowFocused=true
        end
    end)
    local function stepCombat(dt)
        parrySphere.active=false
        if disposed then return end
        local now = os.clock()
        if held and now >= heldUntil and not releaseInput() then
            show("Key release failed", inputError)
            return
        end
        if now - lastRateAt >= 0.5 then
            rate = (sent - rateStartCount) / math.max(now - lastRateAt, 0.001)
            lastRateAt, rateStartCount = now, sent
        end
        if not options.enabled then return end
        if frameError then
            show("Combat paused by error", frameError)
            return
        end
        trackCharacter(player.Character)
        local character = player.Character
        local root = character and character:FindFirstChild("HumanoidRootPart")
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if not root or not humanoid or humanoid.Health <= 0 then
            releaseInput()
            resetTracking()
            show("Waiting for respawn", deathSnapshot)
            return
        end
        inputEcho.observeActivation(now,character,inputEcho.readParryState(character))
        if not deathConnection then
            deathConnection = humanoid.Died:Connect(function()
                deathCount+=1
                if inputEcho.pendingActivation then
                    local activation=inputEcho.pendingActivation
                    traceEvent({trace=activation.trace},os.clock(),"no-block-activation-observed-before-death",
                        string.format("F age %.0fms | Parrying=%s",(os.clock()-activation.at)*1000,
                            tostring(inputEcho.readParryState(character))))
                    inputEcho.activationInfo="No block activation observed before death"
                end
                inputEcho.pendingActivation=nil
                -- Re-read target ownership: Died can arrive between Heartbeats
                -- immediately after a target attribute changed.
                local now, trace, nearestDistance = os.clock(), nil, math.huge
                for ball, record in pairs(records) do
                    local distance = (ball.Position-root.Position).Magnitude
                    if targetsUs(record.target) and distance < nearestDistance then
                        trace, nearestDistance = record.trace, distance
                    end
                end
                local association="current target"
                if not trace then
                    -- Death can be delivered after target has moved to the bot.
                    -- Keep this labelled as a recent interval, not as proof of cause.
                    for i=#journal,1,-1 do
                        local recent=journal[i]
                        if recent.endedAt and now-recent.endedAt>=0 and now-recent.endedAt<=0.2 then
                            trace,association=recent,"recent ended target"
                            break
                        end
                    end
                end
                deathSnapshot = trace and ((trace.lastSample or "No sample").." | "..association)
                    or "No current target sample"
                persistentDeath = deathSnapshot .. (trace and string.format(" | flight %d",trace.id) or " | no current target")
                if trace and trace.lastAt then
                    persistentDeath ..= string.format(" | last F age %.0fms | first F age %.0fms",
                        (now-trace.lastAt)*1000, (now-trace.firstAt)*1000)
                else persistentDeath ..= " | no input for current target" end
                if trace then
                    table.insert(trace.lines, string.format("+%.1fms DEATH %s",(now-trace.started)*1000,persistentDeath))
                    if #trace.lines>96 then table.remove(trace.lines,1); trace.dropped+=1 end
                end
                local deathState=inputEcho.readGameState(character,humanoid,nil)
                inputEcho.gameState="At death: "..deathState
                if trace then traceEvent({trace=trace},now,"game-state-death",deathState)end
                drawDiagnostics()
                releaseInput()
                frozenTrace = renderTrace()
                if tracePanel.Visible then traceBox.Text=frozenTrace end
                show("Dead | last sample", deathSnapshot, true)
            end)
        end
        -- A folder name is not an authoritative round-membership signal.
        -- A living character and the ball's verified target gate inputs here.
        if UIS:GetFocusedTextBox() then
            releaseInput()
            resetTracking()
            show("Paused while typing in Roblox")
            return
        end
        syncFolder()
        if not folder then show("Waiting for workspace.Balls"); return end

        if now - pingAt >= 0.5 then
            pingAt = now
            ping=inputEcho.sampleLatency()
        end
        -- Deferred attribute/input checks are not new rendered frames.
        -- Feeding their dt=0 into this average shrinks the reaction allowance.
        if dt > 0 then
            frameTime = frameTime + (math.min(dt, 0.1) - frameTime) * 0.2
        end
        local pulseDeadline = held and heldUntil + 0.002 or keyReadyAt
        local lead = timingWindow(dt, frameTime, ping, math.max(nextInputAt, pulseDeadline), now)

        local realCount, fallbackCount, fallback = 0, 0, nil
        for ball, record in pairs(records) do
            velocityOf(record, now)
            local real = ball:GetAttribute("realBall")
            if real == true then realCount = realCount + 1 end
            if real == nil and record.target ~= nil then
                fallbackCount, fallback = fallbackCount + 1, ball
            end
        end
        local candidate, candidateData, candidateMode, nearest, nearestData = nil, nil, nil, nil, nil
        local unknown, seen, resampling, observedTarget = false, false, false, nil
        observedTrace = nil
        local observedDistance = math.huge
        for ball, record in pairs(records) do
            local eligible = ball:GetAttribute("realBall") == true
                or (realCount == 0 and fallbackCount == 1 and ball == fallback)
            local targeted = targetsUs(record.target)
            local distance = (ball.Position-root.Position).Magnitude
            if targeted and distance < observedDistance then
                observedTrace, observedDistance = record.trace, distance
            end
            local data = eligible and estimate(record, root, now, dt, lead) or nil
            if data then
                inputEcho.enrichContact(record,root,data,now)
                if heldTrace==record.trace and lastProbe
                    and (data.stopped or not data.clash and lastProbe.clash) then releaseInput() end
            end
            local ready, reason = false, not eligible and "ineligible-realBall" or "motion-resample"
            if data then ready, reason = canSend(record, data, now, lead) end
            if not targeted then
                reason=data and data.prearm and "contact-prearm" or targeted==nil and "target-missing" or "target-other"
            end
            if ready then reason = held and "pulse-held" or now<keyReadyAt and "key-up-gap"
                or now<nextInputAt and "cps-wait" or now<retryInputAt and "backend-backoff" or "ready" end
            local trace = record.trace
            trace.lastSample = string.format("%.1f studs | ETA %.0fms | window %.0fms | %s",
                distance, data and data.eta*1000 or -1, lead*1000, reason)
            trace.lastGeometry=string.format("dy=%.2f body=%.2f upper=%.2f lower=%.2f rootVy=%.1f selectedRoot=%s ballVy=%.1f foot=%s overhead=%s contact=%s clash=%s lease=%.0fms",
                ball.Position.Y-root.Position.Y,data and data.bodyDistance or -1,
                data and data.bodyUpper or -1,data and data.bodyLower or -1,
                root.AssemblyLinearVelocity.Y,motionText(data and data.playerVelocity),ball.AssemblyLinearVelocity.Y,
                tostring(data and data.footContact),tostring(data and data.overhead),
                tostring(data and data.contact),tostring(data and data.clash),
                record.contactUntil and (record.contactUntil-now)*1000 or -1)
            trace.lastGeometry..=string.format(" dashLag=%.0fms dashTrail=%.1f",
                data and (data.dashTrailLag or 0)*1000 or 0,data and data.dashTrailDistance or 0)
            trace.lastGeometry..=string.format(" speedGain=%.0f",data and data.speedIncrease or 0)
            trace.lastGeometry..=string.format(" jumpRise=%.1f jumpProjection=%.1f",
                data and data.jumpRise or 0,data and data.jumpProjection or 0)
            trace.lastSample..=" | "..trace.lastGeometry
            local samplePeriod=data and (data.underfoot or data.overhead or math.abs(data.playerVelocity.Y)>10) and 0.01 or 0.05
            if now-trace.sampledAt >= samplePeriod or trace.reason ~= reason then
                traceEvent(record,now,"body-motion",trace.lastGeometry)
                trace.sampledAt, trace.reason = now, reason
                traceEvent(record, now, reason, string.format(
                    "d=%.1f eta=%.0f win=%.0f close=%.0f r=%.1f #%d src=%s asm=%s measured=%s selected=%s age=%.0fms held=%s due=%.0fms",
                    distance, data and data.eta*1000 or -1, lead*1000, data and data.closing or 0,
                    data and data.radius or 0, record.attempts, record.velocitySource,
                    motionText(ball.AssemblyLinearVelocity), motionText(record.measured),
                    motionText(record.motionVelocity), (now-record.sampledAt)*1000,
                    tostring(held~=nil), math.max(nextInputAt,keyReadyAt,held and heldUntil or 0)*1000-now*1000))
            end
            if eligible then
                seen = true
                observedTarget = record.target
                unknown = unknown or targeted == nil
                resampling = resampling or (targeted == true and not data)
                if data and (targeted or data.prearm) then
                    if not nearestData or data.eta < nearestData.eta then
                        nearest, nearestData = record, data
                    end
                    local ready, mode = canSend(record, data, now, lead)
                    if ready and (not candidateData or data.eta < candidateData.eta) then
                        candidate, candidateData, candidateMode = record, data, mode
                    end
                end
            end
        end

        if nearestData then
            parrySphere.root,parrySphere.radius=root,nearestData.sphereRadius
            parrySphere.active,parrySphere.spent=true,nearest.attempts>0
            parrySphere.clash=candidate==nearest and nearestData.clash or false
            local etaText = nearestData.eta < math.huge
                and string.format("%.0fms", nearestData.eta * 1000) or "miss / away"
            lastSnapshot = string.format("%.1f studs | ETA %s | window %.0fms",
                nearestData.distance, etaText, lead * 1000)
        end
        -- One down/up pair at a time; FPS bounds the achievable input rate.
        if candidate and not held and now >= keyReadyAt and now + 0.000001 >= nextInputAt then
            local selectedTrace=candidate.trace
            if candidate.attempts==0 then
                inputEcho.pendingState=inputEcho.readGameState(character,humanoid,candidate.ball)
                candidate.activationBefore=inputEcho.readParryState(character)
            end
            local dispatched, newFailure = dispatch(now,selectedTrace,candidateData.contact and 0 or candidateData.clash and 8 or nil)
            if dispatched then
                heldTrace=selectedTrace
                -- Focus can change synchronously inside an OS input call.
                if not windowFocused and held and held.name=="Keyboard" then releaseInput()end
                if disposed or not options.enabled or UIS:GetFocusedTextBox()
                    or humanoid.Health<=0 or records[candidate.ball]~=candidate
                    or candidate.trace~=selectedTrace
                    or not (targetsUs(candidate.target) or candidateData.prearm
                        and candidate.target==candidateData.targetAtEvaluation)
                    or candidate.ball:GetAttribute("realBall")==false then
                    traceEvent({trace=selectedTrace},os.clock(),"target-changed-during-input")
                    releaseInput()
                    return
                end
                candidate.attempts = candidate.attempts + 1
                if candidate.attempts==1 then
                    candidate.firstSentDistance,candidate.firstSentAt=candidateData.distance,now
                    candidate.firstSentBodyDistance=candidateData.bodyDistance or candidateData.distance
                end
                candidate.lastSent = now
                -- Freeze the return reference at the first input. Running or
                -- jumping alone must never look like the ball went out/back.
                if candidate.attempts==1 then
                    candidate.returnOrigin=root.Position
                    candidate.lastDistance,candidate.distanceAt=candidateData.distance,now
                    candidate.rangePeak,candidate.rangeAwayAt=nil,nil
                    candidate.rangeFloor=candidateData.distance
                end
                if candidate==nearest then parrySphere.spent=true end
                local trace = candidate.trace
                heldTrace = trace
                local entry = string.format("+%.1fms %s %s d=%.1f eta=%.0f window=%.0f #%d",
                    (now-trace.started)*1000, backendName, candidateMode, candidateData.distance,
                    candidateData.eta*1000, lead*1000, candidate.attempts)
                trace.firstInput, trace.firstAt = trace.firstInput or entry, trace.firstAt or now
                trace.lastInput, trace.lastAt = entry, now
                traceEvent(candidate, now, "input-down", entry)
                if candidateData.contact then
                    -- Down/up are delivered in one resumption; do not wait
                    -- for an 8 ms timer that may resume a whole frame later.
                    if lastProbe and lastProbe.down then releaseInput() end
                    if not candidateData.prearm and candidate.attempts==1 and candidateData.opponentRoot then
                        candidate.contactRoot=candidateData.opponentRoot
                        candidate.contactProbe=lastProbe
                        candidate.contactUntil=now+math.clamp(ping+2*frameTime
                            +math.min(0.16,2*candidateData.opponentDistance/math.max(candidateData.speed,30)),0.055,0.3)
                    end
                end
                if candidate.attempts==1 then
                    if not candidateData.clash and candidate.activationBefore==false then
                        inputEcho.pendingActivation={at=now,character=character,trace=trace,probe=lastProbe}
                        inputEcho.activationInfo="Waiting for Parrying=true after first F"
                    end
                    inputEcho.gameState="Before F: "..inputEcho.pendingState
                    traceEvent(candidate,now,"game-state-before",inputEcho.gameState)
                    local stateBall,stateTrace,stateProbe=candidate.ball,trace,lastProbe
                    task.delay(0.05,function()
                        if disposed or not options.enabled or player.Character~=character
                            or humanoid.Health<=0 then return end
                        -- A successful-looking ownership change must not erase
                        -- the post-input sample. It is still local telemetry.
                        local snapshot="After F: "..inputEcho.readGameState(character,humanoid,
                            records[stateBall] and stateBall or nil)
                        traceEvent({trace=stateTrace},os.clock(),"game-state-after",snapshot)
                        if lastProbe==stateProbe then inputEcho.gameState=snapshot;drawDiagnostics() end
                    end)
                end
                lastAttemptAt = now
                lastAttemptSnapshot = string.format("%s | %s | %.1f studs | ETA %.0fms / window %.0fms | r%.1f | v%.0f | #%d",
                    backendName, candidateMode, candidateData.distance,
                    candidateData.eta * 1000, lead * 1000, candidateData.radius,
                    candidateData.speed, candidate.attempts)
                if candidate.attempts == 1 then
                    firstAttemptAt, firstAttemptSnapshot = now, lastAttemptSnapshot
                end
                drawDiagnostics()
                lastInputLabel.Text = string.format("Last auto: %.1f studs | #%d",
                    candidateData.distance, candidate.attempts)
                show(candidateMode .. " | input sent", lastSnapshot)
            else
                traceEvent(candidate, now, "input-failed", inputError)
                show("Input unavailable", inputError, newFailure)
            end
        elseif candidate then
            if options.closeSpam and (candidateData.distance<=options.closeRange
                or candidateData.eta<=math.min(lead,0.08)) and requestCombatCheck then
                local due=math.max(nextInputAt,keyReadyAt,retryInputAt,held and heldUntil or 0)
                requestCombatCheck(math.max(0.0005,due-now),"close-input-ready")
            end
            show(held and "F pulse active" or "Input interval / rate limited", lastSnapshot)
        elseif nearest then
            local reason = nearestData.speed < 2 and "Measuring ball speed"
                or nearestData.closing < -math.max(2, nearestData.speed * 0.05) and "Ball moving away"
                or nearestData.eta == math.huge and "Path misses predicted radius"
                or nearestData.eta > lead and "Waiting | ETA exceeds window"
                or nearest.attempts > 0 and "Flight already attempted"
                or "Tracking incoming ball"
            show(reason, lastSnapshot)
        elseif resampling then
            show("Resampling ball motion", "Target matches; waiting for a fresh sample")
        elseif unknown then
            show("Missing target attribute", "Waiting for a verifiable target")
        elseif seen then
            show("Ball targets another player", "target=" .. tostring(observedTarget)
                .. " | you=" .. player.Name)
        else
            show("No identifiable real ball", "Expected realBall=true, or one target-marked ball")
        end
    end

    local stepping,pendingAt=false,math.huge
    local wakeAt,wakeGeneration=math.huge,0
    local function runCombat(dt)
        if stepping then pendingAt=math.min(pendingAt,os.clock());return end
        stepping=true
        local ok, err = xpcall(function() stepCombat(dt) end, debug.traceback)
        stepping=false
        if not ok and not disposed then
            frameError = tostring(err):match("[^\n]+") or tostring(err)
            releaseInput()
            show("Combat paused by error", frameError, true)
            warn("[Hatred] Combat error; toggle Auto Parry off/on to retry:\n" .. tostring(err))
        end
        if pendingAt<math.huge then
            local due=pendingAt
            pendingAt=math.huge
            if requestCombatCheck then requestCombatCheck(math.max(0,due-os.clock()),"deferred-check") end
        end
    end
    requestCombatCheck=function(delay,reason)
        if disposed or not options.enabled or frameError then return end
        local due=os.clock()+math.max(0,delay)
        if stepping then pendingAt=math.min(pendingAt,due);return end
        if due>=wakeAt-0.000001 then return end
        wakeAt,wakeGeneration=due,wakeGeneration+1
        local generation=wakeGeneration
        local function check()
            if disposed or generation~=wakeGeneration then return end
            wakeAt=math.huge
            if not options.enabled or frameError then return end
            runCombat(0)
        end
        -- delay(0) also waits for Heartbeat in Roblox. Attribute acquisition
        -- must resume at the end of this resumption cycle instead.
        if delay<=0 then task.defer(check) else task.delay(delay,check) end
    end
    connect(RunService.Heartbeat,runCombat)
    -- Sample poses that arrive after Heartbeat before the next rendered frame.
    -- dt=0 deliberately preserves the measured Heartbeat timing allowance.
    connect(RunService.RenderStepped,function()runCombat(0)end)

    -- Parent cleanup runs these hooks BEFORE disconnecting Destroying handlers.
    table.insert(cleanupCallbacks, function()
        if disposed then return end
        disposed, options.enabled = true, false
        releaseGeneration = releaseGeneration + 1
        if not releaseInput() and not releaseInput() then
            warn("[Hatred] " .. inputError)
        end
        resetTracking()
        if deathConnection then deathConnection:Disconnect(); deathConnection = nil end
    end)
end

--------------------------------------------------
-- MOVEMENT
-- Adapt presentation of the original combat widgets; no input/timing changes.
do
    local page=pages[1]
    local advanced=page:FindFirstChild("AdvancedOptions")
    local advancedButton,traceButton,tracePanel
    for _,object in ipairs(page:GetDescendants())do
        if object.ClassName=="TextButton"then
            local value=object.Text
            if value=="" and object.Parent==page then advancedButton=object
            elseif value=="Flight trace / close"then traceButton=object
            elseif value=="Input API: Auto"then
                object.Position=UDim2.fromOffset(0,326);object.Size=UDim2.new(1,0,0,54)
                object.AutoButtonColor=false;stroke(object,C.line)
            elseif value=="Test F (one input)"then
                object.Position=UDim2.fromOffset(0,306);object.Size=UDim2.new(1,0,0,42)
                stroke(object,C.line)
            end
        elseif object.ClassName=="ScrollingFrame"and object~=page then tracePanel=object
        elseif object.ClassName=="TextLabel"then
            if object.Text:find("Inputs sent:",1,true)==1 then
                object.Position=UDim2.fromOffset(14,258);object.Size=UDim2.new(1,-28,0,40)
            elseif object.Text=="Last auto input: none"then object.Position=UDim2.fromOffset(14,354)
            elseif object.Name=="ParryDiagnostics"then
                object.Position=UDim2.fromOffset(14,29);object.Size=UDim2.new(1,-28,0,166)
            end
        end
    end
    if advanced and advancedButton then
        advanced.Position=UDim2.fromOffset(0,306);advanced.Size=UDim2.new(1,0,0,1408)
        advancedButton.Position=UDim2.fromOffset(0,252);advancedButton.Size=UDim2.new(1,0,0,36)
        if traceButton then traceButton.Position=UDim2.fromOffset(0,1060);traceButton.Size=UDim2.new(1,0,0,42)end
        if tracePanel then tracePanel.Position=UDim2.fromOffset(0,1114);tracePanel.Size=UDim2.new(1,0,0,280)end
        -- One source of canvas bounds: measure visible cards after layout.
        -- Old fixed bounds belonged to the former two-column presentation.
        local function bottomOf(object,parentHeight)
            local height=object.Size.Y.Scale*parentHeight+object.Size.Y.Offset
            local anchor=object.AnchorPoint and object.AnchorPoint.Y or 0
            return object.Position.Y.Scale*parentHeight+object.Position.Y.Offset
                +(1-anchor)*height
        end
        ui.refreshCombatCanvas=function()
            local height=page.AbsoluteSize.Y
            local bottom=0
            for _,object in ipairs(page:GetChildren())do
                if object~=advanced and object.Visible~=false and object.Position and object.Size then
                    bottom=math.max(bottom,bottomOf(object,height))
                end
            end
            if advanced.Visible then
                local advancedHeight=advanced.Size.Y.Scale*height+advanced.Size.Y.Offset
                local top=advanced.Position.Y.Scale*height+advanced.Position.Y.Offset
                for _,object in ipairs(advanced:GetChildren())do
                    if object.Visible~=false and object.Position and object.Size then
                        bottom=math.max(bottom,top+bottomOf(object,advancedHeight))
                    end
                end
            end
            page.CanvasSize=UDim2.fromOffset(0,math.ceil(bottom+14))
        end
        connect(advanced:GetPropertyChangedSignal("Visible"),ui.refreshCombatCanvas)
        if tracePanel then connect(tracePanel:GetPropertyChangedSignal("Visible"),ui.refreshCombatCanvas)end
        connect(page:GetPropertyChangedSignal("AbsoluteSize"),ui.refreshCombatCanvas)
        ui.refreshCombatCanvas()
    end
    -- Session text stays above the first control card.
    local activity=ui.sections.ACTIVITY
    for _,object in ipairs(activity:GetChildren())do
        if object.ClassName=="TextLabel"and object.Text~="SESSION"then
            object.Position=UDim2.fromOffset(4,object.Text=="Disabled"and 21 or 39)
            object.Size=UDim2.new(1,-8,0,17);object.TextSize=10
        end
    end
end



--------------------------------------------------
local visuals=section(pages[3],"APPEARANCE",0,0,504,260)
toggle(visuals,"Show watermark",34,false,function(value)watermark.Visible=value end)
toggle(visuals,"Smooth transitions",78,true,function(value)smooth=value end)
slider(visuals,"Window transparency",124,0,35,0,function(value)setTransparency(main,"BackgroundTransparency",value/100) end)

do
    local card=section(pages[3],"PARRY ZONE",0,278,504,175)
    local sphere=create("SphereHandleAdornment",{
        Name="DynamicParrySphere",Radius=9,Transparency=0.92,
        Color3=C.accent,AlwaysOnTop=false,ZIndex=0,Visible=false,
    },gui)
    -- Render the inner face too when supported (camera may be inside the zone).
    pcall(function()sphere.DoubleSided=true end)
    local label=text(card,"Enable Auto Parry to show its tracking zone.",
        UDim2.new(1,-24,0,45),UDim2.fromOffset(12,111),10,C.dim)
    label.TextWrapped=true
    toggle(card,"Dynamic parry sphere",34,parrySphere.shown,function(value)
        parrySphere.shown=value
        if not value then sphere.Visible=false;sphere.Adornee=nil end
    end)
    connect(RunService.RenderStepped,function()
        local root=parrySphere.root
        sphere.Visible=parrySphere.shown and parrySphere.active
            and root~=nil and root.Parent~=nil and not cleaningUp
        if sphere.Visible then
            -- The adornment follows the root directly, including jumps. Its
            -- displayed radius is the current broad-phase calculation.
            sphere.Adornee=root
            sphere.Radius=parrySphere.radius
            sphere.Color3=parrySphere.clash and C.green or parrySphere.spent and C.accentDim or C.accent
            label.Text=string.format("Radius %.1f studs | %s\nTrajectory and target checks also apply.",
                parrySphere.radius,parrySphere.clash and "Close clash" or parrySphere.spent and "Waiting for a new return" or "Tracking")
        else
            sphere.Adornee=nil
            label.Text=parrySphere.shown and "Enable Auto Parry; waiting for your incoming ball."
                or "Sphere hidden; Auto Parry calculations stay active."
        end
    end)
end
pages[3].CanvasSize=UDim2.fromOffset(0,470)


local utilities=section(pages[7],"WINDOW TOOLS",0,0,504,152)
local reset=button(utilities,"Center window",UDim2.fromOffset(12,38),UDim2.new(1,-24,0,34))
connect(reset.Activated,function()snapWindow(true)end)
local unload=button(utilities,"Unload Hatred",UDim2.fromOffset(12,86),UDim2.new(1,-24,0,34))
connect(unload.Activated,function()gui:Destroy()end)
pages[7].CanvasSize=UDim2.fromOffset(0,168)

-- BEGIN AUTO PLAY
do
    local bot={enabled=false,aggression=45,smoothness=65,direction=Vector3.zero,
        status="Disabled",nextScan=0,actors={},manualUntil=0,orbit=1,lastRoot=nil}
    ui.autoPlay=bot
    bot.lobbyEnabled=true;bot.autoVote=true;bot.autoMaps=true
    local card=section(pages[7],"AUTO PLAY",0,174,504,596)
    toggle(card,"Auto Play",30,false,function(value)
        bot.enabled=value;bot.direction=Vector3.zero
        if value and ui.setToggle then ui.setToggle("Auto Parry",true)end
        if not value and bot.humanoid then pcall(function()bot.humanoid:Move(Vector3.zero,false)end)end
        bot.status=value and "Waiting for an opponent"or "Disabled"
    end)
    slider(card,"Aggressiveness",104,0,100,bot.aggression,function(v)bot.aggression=v end)
    slider(card,"Movement smoothness",178,0,100,bot.smoothness,function(v)bot.smoothness=v end)
    toggle(card,"Lobby activity",252,true,function(v)bot.lobbyEnabled=v end)
    toggle(card,"Vote for 1v1",326,true,function(v)bot.autoVote=v end)
    toggle(card,"Choose a map",400,true,function(v)bot.autoMaps=v end)
    local info=text(card,"",UDim2.new(1,-28,0,105),UDim2.fromOffset(14,477),10,C.dim)
    info.TextWrapped=true
    local function flat(v)return Vector3.new(v.X,0,v.Z)end
    local function finite(v)return typeof(v)=="Vector3"and v.X==v.X and v.Y==v.Y and v.Z==v.Z and v.Magnitude<1e7 end
    bot.desiredDistance=function(aggression)return 28-23*math.clamp(aggression/100,0,1)end
    bot.smoothDirection=function(old,wanted,dt,amount)
        local rate=24-20*math.clamp(amount/100,0,1)
        return old:Lerp(wanted,1-math.exp(-rate*math.clamp(dt,0,0.05)))
    end
    local function actor(model)
        if not model or model==player.Character then return end
        local ok,r,h=pcall(function()return model:FindFirstChild("HumanoidRootPart"),model:FindFirstChildOfClass("Humanoid")end)
        if ok and r and h and h.Health>0 and finite(r.Position)then return {model=model,root=r,humanoid=h}end
    end
    local function scan(now,context)
        if now<bot.nextScan then return end
        bot.nextScan=now+0.5;bot.actors={};local seen={}
        local function add(model)
            if seen[model]then return end
            if model then seen[model]=true end
            local item=actor(model);if item then table.insert(bot.actors,item)end
        end
        local ok,others=pcall(function()return Players:GetPlayers()end)
        if ok then for _,other in ipairs(others)do add(other.Character)end end
        local alive=workspace:FindFirstChild("Alive")
        if alive then for _,model in ipairs(alive:GetChildren())do add(model)end end
        if context and context.opponent then add(workspace:FindFirstChild(tostring(context.opponent)))end
    end
    local function nearest(root)
        local best,distance=nil,math.huge
        for _,item in ipairs(bot.actors)do
            if item.root.Parent and item.humanoid.Health>0 then
                local delta=item.root.Position-root.Position
                local length=flat(delta).Magnitude
                if math.abs(delta.Y)<=24 and length<distance then best,distance=item,length end
            end
        end
        return best,distance
    end
    bot.safeDirection=function(root,wanted)
        local ok,result,jump=pcall(function()
            local params=RaycastParams.new()
            params.FilterType=Enum.RaycastFilterType.Exclude
            params.FilterDescendantsInstances={player.Character}
            params.RespectCanCollide=true
            local support=workspace:Raycast(root.Position,Vector3.new(0,-12,0),params)
            if not support then return Vector3.zero,false end
            local step=math.clamp((bot.humanoid and bot.humanoid.WalkSpeed or 16)*0.25,4,8)
            local chosen,score,doJump=Vector3.zero,-math.huge,false
            for _,angle in ipairs({0,0.55,-0.55,1.1,-1.1,1.65,-1.65,math.pi})do
                local cs,sn=math.cos(angle),math.sin(angle)
                local direction=Vector3.new(wanted.X*cs-wanted.Z*sn,0,wanted.X*sn+wanted.Z*cs)
                local point=root.Position+direction*step
                local floor=workspace:Raycast(point+Vector3.new(0,2,0),Vector3.new(0,-16,0),params)
                local wall=workspace:Raycast(root.Position,direction*(step+1),params)
                local canJump=false
                if wall then
                    local above=workspace:Raycast(root.Position+Vector3.new(0,3.5,0),direction*(step+1),params)
                    canJump=above==nil and bot.humanoid and bot.humanoid.FloorMaterial~=Enum.Material.Air
                end
                if floor and floor.Normal.Y>=0.5 and floor.Position.Y>=support.Position.Y-4
                    and floor.Position.Y<=support.Position.Y+3.5 and (not wall or canJump)then
                    local rank=direction:Dot(wanted)-(canJump and 0.3 or 0)
                    if rank>score then chosen,score,doJump=direction,rank,canJump end
                    if score>=0.999 then return chosen,doJump end
                end
            end
            return chosen,doJump
        end)
        -- Unknown terrain is a stop, never permission to walk over an edge.
        return ok and result or Vector3.zero,ok and jump or false
    end
    local function stop(reason)
        bot.direction=Vector3.zero;bot.status=reason
        if bot.humanoid then pcall(function()bot.humanoid:Move(Vector3.zero,false)end)end
        bot.inRound=false
    end
    bot.lobbyStep=function(root,humanoid,now,dt)
        if bot.inRound or bot.lobbyRoot~=root or not bot.lobbyAnchor
            or (root.Position-bot.lobbyAnchor).Magnitude>30 then
            bot.lobbyRoot=root;bot.lobbyAnchor=root.Position;bot.lobbyStarted=now;bot.nextEmote=now+14
        end
        bot.inRound=false
        if not bot.lobbyEnabled then stop("Lobby activity disabled");return end
        local phase=(now-(bot.lobbyStarted or now))%20
        local safe=Vector3.zero
        if phase<14 then
            local angle=(now-(bot.lobbyStarted or now))*0.32
            local goal=bot.lobbyAnchor+Vector3.new(math.cos(angle)*5,0,math.sin(angle)*5)
            local delta=flat(goal-root.Position)
            if delta.Magnitude>1 then safe=bot.safeDirection(root,delta.Unit)end
            if now-(bot.lastJump or -math.huge)>5 and humanoid.FloorMaterial~=Enum.Material.Air then
                humanoid.Jump=true;bot.lastJump=now
            end
        elseif now>=(bot.nextEmote or now)then
            bot.nextEmote=now+20
            pcall(function()
                local equipped=humanoid:GetAppliedDescription():GetEquippedEmotes()
                if #equipped>0 then humanoid:PlayEmote(equipped[1].Name)end
            end)
        end
        if safe.Magnitude<0.01 then bot.direction=Vector3.zero
        else
            bot.direction=bot.smoothDirection(bot.direction,safe,dt,bot.smoothness)
            if bot.direction.Magnitude>0.01 then
                local checked=bot.safeDirection(root,bot.direction.Unit)
                if checked:Dot(bot.direction.Unit)<0.95 then bot.direction=safe end
            end
        end
        humanoid:Move(bot.direction,false)
        bot.status="Lobby: movement / owned emotes / voting"
    end
    bot.step=function(dt)
        if cleaningUp then return end
        if not bot.enabled then return end
        local now=os.clock()
        local character=player.Character
        local root=character and character:FindFirstChild("HumanoidRootPart")
        local humanoid=character and character:FindFirstChildOfClass("Humanoid")
        if bot.lastRoot~=root then
            if bot.humanoid then pcall(function()bot.humanoid:Move(Vector3.zero,false)end)end
            bot.direction=Vector3.zero;bot.lastRoot=root;bot.nextScan=0
        end
        bot.humanoid=humanoid
        if not root or not humanoid or humanoid.Health<=0 then stop("Waiting for respawn");return end
        if UIS:GetFocusedTextBox()or now<bot.manualUntil then stop("Manual control / typing");return end
        local context=ui.autoPlayContext and ui.autoPlayContext()
        if not context or not context.enabled then stop("Enable Auto Parry to continue");return end
        scan(now,context)
        local other,distance=nearest(root)
        local alive=workspace:FindFirstChild("Alive")
        local active=alive and character:IsDescendantOf(alive) or context.incoming
        if not other or not active then
            bot.lobbyStep(root,humanoid,now,dt);return
        end
        bot.inRound=true
        local delta=flat(other.root.Position-root.Position)
        if delta.Magnitude<0.01 then stop("Opponent overlaps your position");return end
        local toward=delta.Unit;local side=Vector3.new(-toward.Z,0,toward.X)*bot.orbit
        local desired=bot.desiredDistance(bot.aggression)
        local radial=math.clamp((distance-desired)/6,-1,1)
        local orbitStrength=distance<=desired+8 and (0.25+bot.aggression/200)or 0.08
        local wanted=toward*radial+side*orbitStrength
        wanted=wanted.Magnitude>0.01 and wanted.Unit or Vector3.zero
        local safe,jump=bot.safeDirection(root,wanted)
        local blended=bot.smoothDirection(bot.direction,safe,dt,bot.smoothness)
        -- Recheck the interpolated heading: smoothing must not cut across an edge.
        if safe.Magnitude<0.01 then blended=Vector3.zero
        elseif blended.Magnitude>0.01 then
            local checked=bot.safeDirection(root,blended.Unit)
            if checked:Dot(blended.Unit)<0.95 then blended=safe end
        end
        bot.direction=blended
        humanoid:Move(blended,false)
        if jump and now-(bot.lastJump or -math.huge)>0.8 then humanoid.Jump=true;bot.lastJump=now end
        bot.status=safe.Magnitude>0 and string.format("Tracking %s | %.1f studs | goal %.1f",other.model.Name,distance,desired)
            or "Stopped: obstacle or unsafe edge"
        if now>(bot.nextOrbit or 0)then
            bot.nextOrbit=now+6-bot.aggression/25;bot.orbit=-bot.orbit
        end
    end
    connect(UIS.InputBegan,function(input,processed)
        local key=input.KeyCode
        if bot.enabled and not processed and (key==Enum.KeyCode.W or key==Enum.KeyCode.A
            or key==Enum.KeyCode.S or key==Enum.KeyCode.D or key==Enum.KeyCode.Space)then
            bot.manualUntil=os.clock()+2
        end
    end)
    local bound=false;local binding="HatredAutoPlayMovement"
    local function tick(dt)
        local ok,err=pcall(bot.step,dt)
        if not ok then
            local message="Movement error: "..tostring(err):sub(1,90)
            stop(message);bot.enabled=false
            if ui.setToggle then ui.setToggle("Auto Play",false)end
            bot.status=message
        end
    end
    pcall(function()
        RunService:BindToRenderStep(binding,Enum.RenderPriority.Character.Value+1,tick);bound=true
    end)
    if not bound then connect(RunService.RenderStepped,tick)end
    local drawn=0
    connect(RunService.Heartbeat,function()
        if os.clock()-drawn<0.2 then return end;drawn=os.clock()
        info.Text=bot.status.."\nAuto Play enables Auto Parry. WASD / Space pauses movement for 2 seconds.\nHigher aggression approaches closer; smoothness changes steering response."
    end)
    table.insert(cleanupCallbacks,function()
        bot.enabled=false
        if bound then pcall(function()RunService:UnbindFromRenderStep(binding)end)end
        stop("Unloaded")
    end)
end
-- END AUTO PLAY

-- BEGIN MENU AUTOMATION
do
    local menu={enabled=false,status="Disabled",attempts=0,nextAction=0,nextScan=0,index=0,
        categories={"Playtime rewards","Christmas calendar","Battle Pass rewards","Battle Pass daily login"},
        selected={true,true,true,true},buttons={},clicked=setmetatable({},{__mode="k"}),
        votes=setmetatable({},{__mode="k"}),mapVotes=setmetatable({},{__mode="k"}),route=nil}
    ui.menuAutomation=menu
    local aliases={
        {"playtime rewards","playtime","time rewards","награды за время","время в игре"},
        {"christmas calendar","advent calendar","christmas","calendar","рождественский календарь","календарь"},
        {"battle pass","battlepass","season pass","батл пасс","батл пас","боевой пропуск","пропуск"},
        {"daily login","daily rewards","daily reward","ежедневный вход","ежедневные награды","ежедневные"},
    }
    local function normal(value)
        local s=tostring(value or ""):gsub("<[^>]->",""):gsub("(%l)(%u)","%1 %2")
        local ok,result=pcall(function()
            local chars={}
            for _,code in utf8.codes(s)do
                if code>=1040 and code<=1071 then code+=32 elseif code==1025 then code=1105 end
                table.insert(chars,utf8.char(code))
            end
            return table.concat(chars)
        end)
        s=string.lower(ok and result or s)
        return (s:gsub("[%p%c]"," "):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$",""))
    end
    menu.normal=normal
    local function isA(object,name)
        local ok,result=pcall(function()return object:IsA(name)end);return ok and result
    end
    local function ownGui(object)
        return object==gui or object:IsDescendantOf(gui)
    end
    local function texts(object,deep)
        local values={normal(object.Name)}
        if isA(object,"TextButton")or isA(object,"TextLabel")then table.insert(values,normal(object.Text))end
        if deep then
            for i,child in ipairs(object:GetDescendants())do
                if i>80 then break end
                if isA(child,"TextLabel")or isA(child,"TextButton")then table.insert(values,normal(child.Text))end
            end
        end
        return values
    end
    local function exact(values,words)
        for _,value in ipairs(values)do for _,word in ipairs(words)do if value==normal(word)then return true end end end
        return false
    end
    local function contains(values,words)
        for _,value in ipairs(values)do for _,word in ipairs(words)do
            if value:find(normal(word),1,true)then return true end
        end end
        return false
    end
    local function shown(object)
        if ownGui(object)or not object.Parent then return false end
        local current=object
        while current do
            if isA(current,"GuiObject")and current.Visible==false then return false end
            if isA(current,"ScreenGui")and current.Enabled==false then return false end
            current=current.Parent
        end
        return object.AbsoluteSize.X>4 and object.AbsoluteSize.Y>4
    end
    local function visible(object)
        return shown(object)and object.Active~=false and object.Interactable~=false
    end
    local function context(object)
        local all={};local current=object
        for depth=1,7 do
            if not current or isA(current,"PlayerGui")then break end
            -- Read full text only within the button/card, not the entire menu.
            for _,value in ipairs(texts(current,depth<=2))do table.insert(all,value)end
            current=current.Parent
        end
        return all
    end
    menu.classify=function(values)
        for _,id in ipairs({4,2,1,3})do if contains(values,aliases[id])then return id end end
    end
    menu.eligible=function(label,values,id)
        if not exact({label},{"claim","claim reward","collect","collect reward","claim all","collect all",
            "забрать","получить","забрать награду","получить награду","забрать все","забрать всё"})then return false end
        if contains(values,{"purchase","buy","robux","premium","not ready","already claimed",
            "купить","премиум","недоступно","уже получено"})
            or exact(values,{"locked","claimed","получено"})then return false end
        -- A pass can contain paid and free tracks. Require a marked free card.
        if id==3 and not contains(values,{"free","бесплатно","бесплатная"})then return false end
        return true
    end
    local card=section(pages[7],"REWARDS",0,788,504,466)
    toggle(card,"Auto collect rewards",30,false,function(v)
        menu.enabled=v;menu.nextAction=0;menu.route=nil;menu.status=v and "Waiting for visible reward menus"or "Disabled"
    end)
    for i,name in ipairs(menu.categories)do
        toggle(card,name,30+i*74,true,function(v)menu.selected[i]=v end)
    end
    local info=text(card,"",UDim2.new(1,-28,0,60),UDim2.fromOffset(14,403),10,C.dim);info.TextWrapped=true
    pages[7].CanvasSize=UDim2.fromOffset(0,1270)
    local function available()
        local ok,active=pcall(function()
            if ui.inputFocused then return ui.inputFocused()end
            return isrbxactive()
        end)
        return ok and active==true and UIS:GetFocusedTextBox()==nil
    end
    menu.scan=function(now)
        if now<menu.nextScan then return end
        menu.nextScan=now+1;menu.buttons={}
        for panel in pairs(menu.mapVotes)do if not shown(panel)then menu.mapVotes[panel]=nil end end
        local pg=player:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        for _,object in ipairs(pg:GetDescendants())do
            if (isA(object,"TextButton")or isA(object,"ImageButton"))and not ownGui(object)then
                table.insert(menu.buttons,object)
                if not visible(object)then menu.votes[object]=nil end
            end
        end
    end
    menu.click=function(object,now)
        if not available()or now<menu.nextAction or not visible(object)
            or now-(menu.clicked[object]or -math.huge)<15 then return false end
        local ok,err=pcall(function()
            local pg=player:FindFirstChildOfClass("PlayerGui")
            local point=object.AbsolutePosition+object.AbsoluteSize/2
            local top=pg:GetGuiObjectsAtPosition(point.X,point.Y)
            -- Do not click through our own UI or another game's modal.
            local first=top[1]
            if not first or ownGui(first)or not(first==object or first:IsDescendantOf(object))then error("Button is covered")end
            local screen=object:FindFirstAncestorWhichIsA("ScreenGui")
            if screen and not screen.IgnoreGuiInset then
                local inset=game:GetService("GuiService"):GetGuiInset();point+=inset
            end
            local virtual=game:GetService("VirtualInputManager")
            local down,downError=pcall(function()virtual:SendMouseButtonEvent(point.X,point.Y,0,true,game,0)end)
            local up,upError=pcall(function()virtual:SendMouseButtonEvent(point.X,point.Y,0,false,game,0)end)
            if not down then error(downError)end
            if not up then error(upError)end
        end)
        menu.nextAction=now+(ok and 1.5 or 3)
        if ok then menu.clicked[object]=now;menu.attempts+=1;menu.status="Clicked: "..tostring(object.Name)
        else menu.status=tostring(err):sub(1,110)end
        return ok
    end
    local function vote(now)
        local bot=ui.autoPlay
        if not bot or not bot.enabled or bot.inRound then return false end
        for _,object in ipairs(menu.buttons)do
            if visible(object)then
                local values=texts(object,true);local ancestry=context(object)
                if bot.autoVote and not menu.votes[object]
                    and contains(ancestry,{"vote","voting","голосован","выбор режима"})
                    and exact(values,{"1v1","1 v 1","1 vs 1","1 на 1","1x1","1 х 1"})then
                    if menu.click(object,now)then menu.votes[object]=true;return true end
                end
                if bot.autoMaps and contains(ancestry,{"mapvote","map vote","mapvoting","map voting","выбор карты","голосование за карту"})
                    and not contains(values,{"close","cancel","skip","reroll","buy","закрыть","отмена","купить"})
                    and (exact(values,{"vote","голосовать","выбрать"})or contains(texts(object,false),{"map","карта"})
                        or isA(object,"ImageButton")and #values>1)then
                    local panel=object.Parent
                    local node=object.Parent
                    while node and not isA(node,"PlayerGui")do
                        if contains({normal(node.Name)},{"mapvote","map vote","mapvoting","map voting","выбор карты"})then panel=node;break end
                        node=node.Parent
                    end
                    if not menu.mapVotes[panel]and menu.click(object,now)then menu.mapVotes[panel]=true;return true end
                end
            end
        end
        return false
    end
    menu.step=function(now)
        if cleaningUp then return end
        local bot=ui.autoPlay
        if not menu.enabled and not(bot and bot.enabled and (bot.autoVote or bot.autoMaps))then return end
        if bot and (bot.inRound or now<bot.manualUntil)then return end
        if not available()then menu.status="Waiting for Roblox focus";return end
        if now<menu.nextAction then return end
        menu.scan(now)
        if vote(now)then return end
        if not menu.enabled then return end
        local contextState=ui.autoPlayContext and ui.autoPlayContext()
        if contextState and contextState.activeRound then menu.status="Rewards queued until the round ends";return end
        for _,object in ipairs(menu.buttons)do
            if visible(object)then
                local values=texts(object,true);local ancestry=context(object)
                local id=menu.classify(ancestry)
                if id and menu.selected[id]then
                    for _,label in ipairs(values)do
                        if menu.eligible(label,ancestry,id)and menu.click(object,now)then return end
                    end
                end
            end
        end
        if menu.route and now-(menu.openedAt or now)>=5 then
            for _,object in ipairs(menu.buttons)do
                if visible(object)and exact(texts(object,true),{"close","x","back","закрыть","назад"})then
                    local id=menu.classify(context(object))
                    if id==menu.route or menu.route==4 and id==3 then
                        if menu.click(object,now)then menu.route=nil;menu.nextRoute=now+1.5;return end
                    end
                end
            end
        end
        -- Try one visible navigation button; never invent remotes or hidden rewards.
        if now<(menu.nextRoute or 0)then return end
        menu.nextRoute=now+8
        for _=1,4 do
            menu.index=menu.index%4+1
            if menu.selected[menu.index]then
                local id=menu.index
                for _,object in ipairs(menu.buttons)do
                    if visible(object)and exact(texts(object,true),aliases[id])then
                        if menu.click(object,now)then menu.route=id;menu.openedAt=now;return end
                    end
                end
                if id==4 then
                    for _,object in ipairs(menu.buttons)do
                        if visible(object)and exact(texts(object,true),aliases[3])then
                            if menu.click(object,now)then menu.route=4;menu.openedAt=now;return end
                        end
                    end
                end
            end
        end
        menu.status="No eligible visible reward button found"
    end
    local last=0
    connect(RunService.Heartbeat,function()
        local now=os.clock();if now-last<0.5 then return end;last=now
        local ok,err=pcall(menu.step,now)
        if not ok then menu.status="Menu error: "..tostring(err):sub(1,90);menu.nextAction=now+5 end
        info.Text=menu.status.."\nClicks attempted: "..menu.attempts.." (not server confirmations).\nCollection waits for the lobby and visible supported buttons."
    end)
    table.insert(cleanupCallbacks,function()menu.enabled=false;menu.buttons={};menu.route=nil end)
end
-- END MENU AUTOMATION


do
    for _,index in ipairs({4,5})do
        local card=section(pages[index],string.upper(tabs[index].name),0,0,504,105)
        text(card,"No tools in this category yet.",UDim2.new(1,-24,0,44),UDim2.fromOffset(12,34),12,C.dim)
        pages[index].CanvasSize=UDim2.fromOffset(0,120)
    end
    local card=section(pages[8],"CUSTOMIZATION",0,0,504,112)
    text(card,"Hatred · by sunrile",UDim2.new(1,-24,0,25),UDim2.fromOffset(12,34),13)
    text(card,"Appearance controls are available in Visuals.",UDim2.new(1,-24,0,25),UDim2.fromOffset(12,65),11,C.dim)
    pages[8].CanvasSize=UDim2.fromOffset(0,128)
end

local settings=section(pages[6],"WINDOW",0,0,504,160)
local restore=button(settings,"Restore default size",UDim2.fromOffset(12,36),UDim2.new(1,-24,0,34))
connect(restore.Activated,function()
    main.Size=UDim2.fromOffset(640,480);snapWindow(true)
end)
local settingsInfo=text(settings,"Left Ctrl hides and reopens Hatred.\nDrag the outer rounded corner to resize around the center. Right Ctrl also works.",
    UDim2.new(1,-24,0,66),UDim2.fromOffset(12,81),11,C.dim)
settingsInfo.TextWrapped=true
pages[6].CanvasSize=UDim2.fromOffset(0,176)
selectPage(0)
mainOpacity=0
uiScale.Scale=1
pendingAssets+=1
ui.spawnTask(function()
    pcall(function()ContentProvider:PreloadAsync(ui.assets)end)
    pendingAssets-=1
end)
registerOpacity(main,"window")
registerOpacity(content,"content")
registerOpacity(loader,"loader")
registerOpacity(resizeHandle,"window")
registerOpacity(ui.shadow,"window")
drawOpacity()
-- Audio setup must not prevent the interface from becoming ready.
do
    local ok,err=pcall(ui.prepareIntro)
    if not ok then
        ui.introFinished=true;ui.stopIntro()
        warn("[Hatred] Audio initialization skipped: "..tostring(err))
    end
end
buildReady=true
table.insert(cleanupCallbacks,function()table.clear(fadeEntries)end)

]==]

local compiler=loadstring
if type(compiler)~="function"then
    report("В исполнителе недоступен loadstring. Открой файл через Execute в клиентском исполнителе.")
    return
end
local compiled,compileError=compiler(payload,"Hatred_Full")
if not compiled then report(compileError);return end
local beforeRun=parent:FindFirstChild("Hatred")
local ok,runError=xpcall(compiled,debug.traceback)
if not ok then
    local failedGui=parent:FindFirstChild("Hatred")
    if failedGui and failedGui~=beforeRun then pcall(function()failedGui:Destroy()end)end
    report(runError);return
end
status:Destroy()

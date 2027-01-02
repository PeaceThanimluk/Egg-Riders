-- Egg Riders Stud HUD | real v0.5.0 actions via the existing client adapter
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local UIS=game:GetService("UserInputService")
local player=Players.LocalPlayer
local playerGui=player:WaitForChild("PlayerGui")
local gui=playerGui:WaitForChild("EggRidersHUD",30) or playerGui:WaitForChild("EggRidersHUD")
local modules=RS:WaitForChild("Modules")
local ui=modules:WaitForChild("UI")
local uiKit=ui:WaitForChild("Kit")
local uiHUD=ui:WaitForChild("HUD")
local uiScreens=ui:WaitForChild("Screens")
local uiCutscenes=ui:WaitForChild("Cutscenes")
local uiManagers=ui:WaitForChild("Managers")
local netDir=modules:WaitForChild("Net")
local worldDir=modules:WaitForChild("World")
local worldRenderers=worldDir:WaitForChild("Renderers")
local worldInteractables=worldDir:WaitForChild("Interactables")
local fxDir=modules:WaitForChild("FX")
local D=require(uiKit:WaitForChild("Draw"))
local WindowManager=require(uiManagers:WaitForChild("WindowManager"))
local InventoryDrag=require(uiManagers:WaitForChild("InventoryDrag"))
local FingerTap=require(uiManagers:WaitForChild("FingerTap"))
local panels=require(uiScreens:WaitForChild("CollectionPanels"))
local GrowingEgg=require(uiScreens:WaitForChild("GrowingEgg"))
local PetsDrawer=require(uiScreens:WaitForChild("PetsDrawer"))
local BackpackPanel=require(uiScreens:WaitForChild("BackpackPanel"))
local HatchResult=require(uiScreens:WaitForChild("HatchResult"))
local hatchShow=require(uiCutscenes:WaitForChild("HatchShow"))
local TutorialPanel=require(uiScreens:WaitForChild("TutorialPanel"))
local RideButton=require(uiHUD:WaitForChild("RideButton"))
local BossHealthBar=require(uiHUD:WaitForChild("BossHealthBar"))
local Toast=require(uiHUD:WaitForChild("Toast"))
local Resources=require(uiHUD:WaitForChild("Resources"))
local Hotbar=require(uiHUD:WaitForChild("Hotbar"))
local SideMenus=require(uiHUD:WaitForChild("SideMenus"))
local TrainingGain=require(uiHUD:WaitForChild("TrainingGain"))
local messages=require(ui:WaitForChild("Messages"))
local net=require(netDir:WaitForChild("NetworkAdapter"))
local state=require(ui:WaitForChild("State"):WaitForChild("PlayerState"))
local world=require(worldRenderers:WaitForChild("WorldVisuals"))
local theme=require(uiKit:WaitForChild("UITheme"))
local promptAnimator=require(uiHUD:WaitForChild("PromptAnimator"))
local zoneBanner=require(uiHUD:WaitForChild("ZoneBanner"))
local adminPanel=require(uiHUD:WaitForChild("AdminPanel"))
local topbarController=require(uiHUD:WaitForChild("TopbarController"))
local attackFX=require(fxDir:WaitForChild("AttackFX"))
local diceShow=require(uiCutscenes:WaitForChild("DiceShow"))
local charmShop=require(worldInteractables:WaitForChild("CharmShop"))
local neckCharms=require(worldRenderers:WaitForChild("Charms"):WaitForChild("NeckCharmVisuals"))
local A=Vector2.new
local box,tile,txt,button=D.box,D.tile,D.text,D.button
gui.ResetOnSpawn=false gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
gui.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
local root=box(gui,"StudHUD",0,0,0,0,1)
root.Size=UDim2.fromScale(1,1)
-- Layers, back to front. Every piece of UI goes into one of them; a ZIndex only matters inside its own layer.
local function layer(name,order)
    local f=box(root,name,0,0,0,0,order)
    f.Size=UDim2.fromScale(1,1)
    return f
end
local hud=layer("HUD",1)
local drawers=layer("Drawers",2)
local windowLayer=layer("Windows",3)
local overlays=layer("Overlays",4)
local cutscenes=layer("Cutscenes",5)
zoneBanner.Start(overlays)
promptAnimator.Start()
local groups={}
local function group(name,w,h,ax,ay,x,y)
    local g=box(hud,name,0,0,w,h,2)
    g.AnchorPoint=A(ax,ay) g.Position=UDim2.new(ax,x,ay,y)
    local scale=Instance.new("UIScale",g)
    groups[g]=scale
    return g
end
local windows,render,layout,refresh
local revealing,pendingHatch=false,nil
local toast=Toast.new(overlays)
local trainingGain=TrainingGain.new(hud)
-- Callers also pass true when something was refused. The toast shows both kinds the same way.
local function notify(msg)
    toast.show(msg)
end
local resources=Resources.new(hud)
groups[resources.group]=resources.scale
local sideMenus=SideMenus.new(hud,function(name) windows.open(name) end)
groups[sideMenus.menu]=sideMenus.menuScale
groups[sideMenus.sideBar]=sideMenus.sideBarScale
local function ride(pet)
    if not pet then return end
    if state.snap.Player.MountedPetId==pet.Id then net.DismountPet()
    elseif pet.InPen then notify("Take this pet out of the pen first",true)
    else state.selected=pet.Id net.MountPet(pet.Id) end
end
local function toggleMount()
    local pet=state.activePet()
    if pet and pet.InPen then windows.open("Pets") else ride(pet) end
end
local function toggleHoldPet(pet)
    if not pet then return end
    if state.snap.Player.HeldPetId==pet.Id then
        net.StowPet()
    else
        if state.snap.Player.CarriedEggId then notify("Place your egg before holding a pet",true) return end
        state.selected=pet.Id
        net.HoldPet(pet.Id)
    end
end
local biteReady=0
local function doAttack()
    local p=state.snap.Player
    local b=state.focusBoss()
    if not p.MountedPetId or p.Training or os.clock()<biteReady then return end
    biteReady=os.clock()+.65
    local ch=player.Character
    local hrp=ch and ch:FindFirstChild("HumanoidRootPart")
    if hrp then
        attackFX.hitbox(hrp,16,Color3.fromRGB(115,244,255),0.45)
    end
    local e=state.rivalEgg()
    if e then net.AttackCarrier(e.CarrierUserId,e.Id)
    elseif b.Status=="Alive" and state.bossDistance(b)<=16 then net.AttackBoss(b.Stage,b.Round)
    else world.Swing() end
end
local function placePetAt(position,isTouch)
    if not world.InsideOwnPen() then notify("Carry your pet into your pen first",true) return end
    local spot,fits=world.PenPointAt(position,isTouch)
    if spot and fits then net.PlaceHeld(spot) else notify("Click an empty spot inside your pen",true) end
end
local function hatch(item)
    local readyEgg=type(item)=="table" and item.Ready and item or state.readyEgg()
    if not readyEgg or pendingHatch or revealing then return end
    pendingHatch=readyEgg.Id
    net.HatchEgg(readyEgg.Id)
    task.delay(5,function() if pendingHatch==readyEgg.Id then pendingHatch=nil end end)
end
local rideUI=RideButton.new(hud,toggleMount)
local mount=rideUI.group
groups[mount]=rideUI.scale
local bossBar=BossHealthBar.new(hud)
groups[bossBar.group]=bossBar.scale
local shade=box(windowLayer,"Shade",0,0,0,0,10,"TextButton")
-- Reach past CoreUISafeInsets on all edges so the Topbar strip and mobile notches are dimmed too.
shade.AnchorPoint=A(.5,.5) shade.Position=UDim2.fromScale(.5,.5)
shade.Size=UDim2.new(1,400,1,400) shade.BackgroundColor3=Color3.new() shade.BackgroundTransparency=.45 shade.Visible=false
local win=tile(windowLayer,"PageWindow",0,0,586,377,"navy",11)
win.AnchorPoint=A(.5,.5) win.Position=UDim2.fromScale(.5,.5) win.Visible=false win.Active=true
local winScale=Instance.new("UIScale",win)
local header=tile(win,"Header",-3,-6,592,63,"blue",5)
local heading=txt(header,"Title","",19,6,467,43,"white",true)
local body=box(win,"Body",0,60,586,310,3)
local hotbar
local function renderHotbar(bounceId)
    local p=state.snap.Player
    local backpackOpen=windows.current()=="Backpack"
    local allowed=not revealing and not p.Training and not world.IsInTrainingMode() and not windows.coversHud()
    hotbar.render(p,state.selected,allowed,bounceId,backpackOpen)
end
windows=WindowManager.new({
    shade=shade,
    hud=hud,
    sideBar=sideMenus.sideBar,
    canOpen=function() return not revealing end,
    onChanged=function(name,previous)
        if name and not previous and name~="Hatch" then local pet=state.activePet() state.selected=pet and pet.Id end
        if name=="Backpack" then mount.Visible=false end
        renderHotbar()
        layout()
        if name then render() else refresh(state.snap) end
    end,
})
button(header,"Close","X",529,4,53,50,"red",windows.close)
shade.Activated:Connect(windows.close)
local settingsPanel=require(uiScreens:WaitForChild("SettingsPanel")).new(windowLayer,windows.close,require(uiKit:WaitForChild("Sfx")),world)
local shopPanel=require(uiScreens:WaitForChild("CharmShopPanel")).new(windowLayer,{buy=net.BuyNeckCharm,equip=net.EquipNeckCharm,close=windows.close})
local growingEggsPanel=GrowingEgg.new(drawers,{close=windows.close,hatch=hatch,growAll=function() net.GrowAllEggs() end,notify=notify})
local petsDrawer=PetsDrawer.new(drawers,{
    close=windows.close,
    notify=notify,
    getPlayer=function() return state.snap.Player end,
    select=function(petId) state.selected=petId end,
    setInPen=net.SetPetInPen,
    dismount=net.DismountPet,
})
local function holdFromHotbar(pet)
    toggleHoldPet(pet)
    refresh(state.snap)
end
local inventoryDrag
local backpackPanel=BackpackPanel.new(drawers,{
    onSelectPet=holdFromHotbar,
    onBeginDrag=function(pet,input)
        if inventoryDrag then inventoryDrag.beginFromBackpack(pet,input) end
    end,
    shouldIgnoreClick=function()
        return inventoryDrag ~= nil and inventoryDrag.shouldIgnoreClick()
    end,
})
windows.register("Pets",{kind="drawer",setVisible=petsDrawer.setVisible})
windows.register("Eggs",{kind="drawer",setVisible=growingEggsPanel.setVisible})
windows.register("Backpack",{kind="drawer",keepsSideButtons=true,setVisible=function(visible,instant)
    if not visible and inventoryDrag then inventoryDrag.cancel() end
    backpackPanel.setVisible(visible,instant)
    topbarController.setBackpackOpen(visible)
end})
windows.register("CharmShop",{kind="window",setVisible=shopPanel.setVisible})
windows.register("Settings",{kind="window",setVisible=function(visible)
    settingsPanel.window.Visible=visible
    topbarController.setSettingsOpen(visible)
end})
-- The Index and the hatch result are two pages of the same frame.
local page={kind="window",setVisible=function(visible) win.Visible=visible end}
windows.register("Index",page)
windows.register("Hatch",page)
hotbar=Hotbar.new(hud,holdFromHotbar,{
    onBeginDrag=function(slotIndex,pet,input)
        if inventoryDrag then inventoryDrag.beginFromHotbar(slotIndex,pet,input) end
    end,
    shouldIgnoreClick=function()
        return inventoryDrag ~= nil and inventoryDrag.shouldIgnoreClick()
    end,
})
inventoryDrag=InventoryDrag.new({
    overlay=overlays,
    isBackpackOpen=function() return windows.current()=="Backpack" end,
    getPlayer=function() return state.snap.Player end,
    hotbarSlotAt=function(x,y) return hotbar.slotIndexAtPoint(x,y) end,
    isOverBackpack=function(x,y) return backpackPanel.containsPoint(x,y) end,
    setHotbarDropHighlight=function(slotIndex) hotbar.setDropHighlight(slotIndex) end,
    setBackpackDropHighlight=function(active) backpackPanel.setDropHighlight(active) end,
    setBackpackScrolling=function(enabled) backpackPanel.setScrollingEnabled(enabled) end,
    onChanged=function()
        renderHotbar()
        if windows.current()=="Backpack" then render() end
    end,
})
local autoMountedForTraining=false
local function stopTraining()
    if state.snap.Player.Training and state.snap.Player.MountedPetId then
        net.TrainManual(state.snap.Player.MountedPetId)
        if autoMountedForTraining then
            autoMountedForTraining=false
            net.DismountPet()
        end
    end
end
local stopGroup=group("Training",224,56,.5,1,0,-12)
local leave=button(stopGroup,"Leave","LEAVE",0,0,224,56,"red",stopTraining)
stopGroup.Visible=false
world.SetNotifyCallback(notify)
-- Standing in the training circle: mount a pet if needed, then train. Returning false waits for a step out and back in.
world.SetTrainZoneCallback(function()
    local p=state.snap.Player
    if windows.current() or revealing then return end
    if p.CarriedEggId then notify("Place your egg before training",true) return false end
    if p.HeldPetId then notify("Put your pet down before training",true) return false end
    local pet=state.activePet()
    if not pet or pet.InPen or pet.HP<=0 then notify("No healthy pet in your bag to train",true) return false end
    state.selected=pet.Id
    autoMountedForTraining=(p.MountedPetId==nil)
    if p.MountedPetId~=pet.Id then net.MountPet(pet.Id) end
    net.TrainManual(pet.Id)
    notify("Auto training!  Press LEAVE to stop")
end)
world.SetTrainingStateCallback(function(inMode)
    stopGroup.Visible = inMode or (state.snap.Player.Training ~= nil)
end)
local lastKey=""
local function modalKey()
    local modal=windows.current()
    if modal=="Settings" or modal=="CharmShop" then return modal end
    local p=state.snap.Player local pet=state.petById(state.selected) or state.activePet()
    if modal=="Index" then return panels.key(modal,p) end
    if modal=="Eggs" then return GrowingEgg.key(p) end
    if modal=="Pets" then return PetsDrawer.key(p) end
    if modal=="Backpack" then return BackpackPanel.key(p) end
    return table.concat({modal or "",tostring(state.selected),#p.Pets,p.Food,p.Nest.Status,
        p.MountedPetId or "",p.HeldPetId or "",tostring(p.CarriedEggId),tostring(pet and pet.InPen),
        pet and pet.XP or 0,pet and pet.HP or 0,pet and pet.Training or 0,
        tostring(state.distanceTo(p.Nest.Position)<=14),tostring(state.penCount())},"/")
end
local pendingClaim
local function claimIndex(key)
    if pendingClaim then return end
    pendingClaim=key
    if not net.ClaimIndex(key) then
        pendingClaim=nil notify("Collection is still loading",true) return
    end
    task.delay(5,function() if pendingClaim==key then pendingClaim=nil end end)
end
local hatchActions={
    placeInFarm=function(pet)
        state.selected=pet.Id
        if state.snap.Player.MountedPetId==pet.Id then
            net.DismountPet()
            task.delay(.15,function() net.SetPetInPen(pet.Id,true) end)
        else
            net.SetPetInPen(pet.Id,true)
        end
        windows.close()
    end,
    hold=function(pet) state.selected=pet.Id windows.close() net.HoldPet(pet.Id) end,
    openPets=function() windows.open("Pets") end,
    hatchNext=hatch,
}
render=function()
    local modal=windows.current()
    if not modal then return end
    lastKey=modalKey()
    if modal=="Settings" or modal=="CharmShop" then return end
    body:ClearAllChildren()
    local data=state.snap.Player
    heading.Text=({Pets="My pets",Eggs="Growing Eggs",Backpack="Backpack",Index="Index",Settings="Settings",Hatch="New companion!"})[modal] or ""
    local gradient=header.Face:FindFirstChildOfClass("UIGradient")
    if gradient then
        gradient.Color=modal=="Index" and ColorSequence.new(D.color("FF8AFF"),D.color("C734FA"))
            or ColorSequence.new(D.color("26B5FF"),D.color("0076FA"))
    end
    if modal=="Index" then
        panels.index(body,data,render,claimIndex)
    elseif modal=="Eggs" then
        growingEggsPanel.render(data)
    elseif modal=="Pets" then
        petsDrawer.render(data,state.penCount())
    elseif modal=="Backpack" then
        backpackPanel.render(data)
    else
        HatchResult.render(body,state.petById(state.selected) or state.activePet(),data.Nest.Eggs,hatchActions)
    end
end
local function live()
    local p=state.snap.Player
    local b=state.focusBoss()
    if not b then return end
    local carrying=p.CarriedEggId~=nil
    local rider=p.MountedPetId~=nil
    local picked=state.activePet()
    local training=p.Training
    local showBossBar=b.Status=="Alive" and state.bossDistance(b)<60 and not training and not world.IsInTrainingMode()
    bossBar.update(b,showBossBar)
    mount.Visible=not carrying and not training and not world.IsInTrainingMode() and windows.current()~="Backpack" and (picked~=nil)
    local rideMode=rider and "unmount" or (picked and picked.InPen) and "pets" or "ride"
    rideUI.update(rideMode,picked,UIS.PreferredInput==Enum.PreferredInput.Touch)
    local hotbarLift=hotbar.group.Visible and (math.floor(hotbar.group.Size.Y.Offset*hotbar.scale.Scale)+18) or 14
    mount.Position=UDim2.new(.5,0,1,-hotbarLift)
    stopGroup.Visible=(training~=nil or world.IsInTrainingMode())
    if (training~=nil or world.IsInTrainingMode()) and windows.current()=="Backpack" then windows.close() end
    local modal=windows.current()
    if modal then
        if lastKey~=modalKey() then render() end
        if modal=="Eggs" then growingEggsPanel.tick(p) end
    end
end
-- With the drawers, so an open window still covers the admin button.
local syncAdmin=adminPanel.start(drawers,state.activePet,notify)
local tutorialPanel=TutorialPanel.new(overlays,function(species)
    net.ChooseStarterPet(species)
end)
topbarController.init({
    canOpen=function()
        return not revealing and not tutorialPanel.isOpen()
    end,
    onOpen=function()
        if windows.current()~="Settings" then windows.open("Settings") end
    end,
    onClose=function()
        if windows.current()=="Settings" then windows.close() end
    end,
    canOpenBackpack=function()
        return not revealing and not tutorialPanel.isOpen() and not state.snap.Player.Training and not world.IsInTrainingMode()
    end,
    onBackpackOpen=function()
        if windows.current()~="Backpack" then windows.open("Backpack") end
    end,
    onBackpackClose=function()
        if windows.current()=="Backpack" then windows.close() end
    end,
})
refresh=function(nextSnap)
    if nextSnap.Revision<state.snap.Revision then return end
    local deposited=state.snap.Player.CarriedEggId and not nextSnap.Player.CarriedEggId and #(nextSnap.Player.Nest.Eggs or {})>#(state.snap.Player.Nest.Eggs or {})
    local before=state.snap.Player
    state.snap=nextSnap
    if deposited then notify("Egg placed! Incubating...") end
    if nextSnap.Player.StagesCleared>before.StagesCleared then
        local cleared=nextSnap.Player.StagesCleared
        notify(cleared<#nextSnap.Bosses and string.format("STAGE %02d CLEARED!  The gate is opening",cleared) or string.format("STAGE %02d CLEARED!",cleared))
    end
    if before.HeldPetId and not nextSnap.Player.HeldPetId then
        for _,v in nextSnap.Player.Pets do
            if v.Id==before.HeldPetId and v.InPen then notify(theme.FormatPetName(v).." is farming +$"..v.IncomePerSecond.." / sec") end
        end
    end
    local p=state.snap.Player
    resources.update(p.Coins,p.Food)
    local pet=state.activePet()
    trainingGain.update(p.Training,pet)
    local newlyPickedId=hotbar.trackPickups(p.Pets)
    if newlyPickedId then state.selected=newlyPickedId end
    live()
    renderHotbar(newlyPickedId)
    world.Sync(state.snap)
    neckCharms.sync(state.snap.Riders)
    shopPanel.sync(p)
    syncAdmin(state.snap)
    tutorialPanel.sync(state.snap.Player.Tutorial)
end

layout=function()
    local w,h=root.AbsoluteSize.X,root.AbsoluteSize.Y
    if math.min(w,h)<1 then return end
    local touch=UIS.PreferredInput==Enum.PreferredInput.Touch
    local s=math.clamp(math.min(w/980,h/620),.64,1.16)
    for _,scale in groups do scale.Scale=s end
    local narrow=w<535 and h>=400
    local top=narrow and 74 or 6
    if w<535 then groups[bossBar.group].Scale=math.min(s,(w-24)/470) end
    bossBar.group.Position=UDim2.new(.5,0,0,top)
    local menuScale=math.min(s,math.max(.49,(h-12-106*s-(touch and 98 or 12))/104))
    groups[sideMenus.menu].Scale=menuScale
    -- All slots show while the Backpack is open, so they may shrink to leave the food and coins corner free.
    local hotbarScale=math.clamp(s,0.72,1.08)
    if windows.current()=="Backpack" then hotbarScale=math.clamp((w-280)/Hotbar.Width,0.45,hotbarScale) end
    hotbar.scale.Scale=hotbarScale
    -- The Backpack sits in the middle above the hotbar, its tabs stick out on the left.
    -- It fits beside Shop and Index, or on an upright phone under all the side buttons.
    local aboveHotbar=10+math.round(82*hotbarScale)
    local beside=(w*.5-22-176*menuScale)/(BackpackPanel.Width*.5+BackpackPanel.TabsWidth)
    local under=math.min((w-24)/(BackpackPanel.Width+2*BackpackPanel.TabsWidth),(h*.6-87*s-8-aboveHotbar)/BackpackPanel.Height)
    backpackPanel.scale.Scale=math.clamp(math.max(beside,under),0.4,.94*s)
    backpackPanel.group.Position=UDim2.new(.5,0,1,-aboveHotbar)
    local drawerScale=math.clamp(math.min((w-28)/680,(h-90)/520),.44,.80)
    petsDrawer.scale.Scale=drawerScale
    growingEggsPanel.scale.Scale=drawerScale
    tutorialPanel.scale.Scale=math.min((w-24)/700,(h-24)/490,1.08)
    if w<535 then
        groups[stopGroup].Scale=math.min(.58,s)
        groups[mount].Scale=math.min(.78,s)
    end
    settingsPanel.scale.Scale=math.min((w-22)/590,(h-20)/536,1.2)
    shopPanel.scale.Scale=math.min((w-24)/680,(h-36)/430,1.5)
    winScale.Scale=math.min((w-24)/600,(h-36)/392,1.16)
    local toastH=math.max(28,math.round(38*s))
    local toastY=top+math.ceil(16*s)
    if windows.coversHud() then
        local tall=windows.current()=="CharmShop" and shopPanel.window.Size.Y.Offset*shopPanel.scale.Scale or 390*winScale.Scale
        toastY=math.max(0,math.floor((h-tall)*.5-toastH-6))
        win.Position=UDim2.new(.5,0,.5,toastY==0 and 6 or 0)
    end
    toast.place(toastY,toastH)
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
UIS.InputBegan:Connect(function(input,processed)
    if processed or revealing or UIS:GetFocusedTextBox() then return end
    local code=input.KeyCode
    if tutorialPanel.isOpen() then return end
    if code==Enum.KeyCode.Backquote then
        if not state.snap.Player.Training and not world.IsInTrainingMode() then
            windows.open("Backpack")
        end
        return
    end
    if windows.current() then
        if code==Enum.KeyCode.P or code==Enum.KeyCode.ButtonB or code==Enum.KeyCode.X then windows.close() return end
        if windows.current()=="Backpack" and code.Value>=Enum.KeyCode.One.Value and code.Value<=Enum.KeyCode.Nine.Value then
            local idx=(code.Value-Enum.KeyCode.One.Value)+1
            local targetPet=hotbar.petAt(idx)
            if targetPet then holdFromHotbar(targetPet) end
        end
        return
    end
    if input.UserInputType==Enum.UserInputType.MouseButton1 then
        for _,element in playerGui:GetGuiObjectsAtPosition(input.Position.X,input.Position.Y) do
            if element:IsA("GuiButton") then return end
        end
        if state.snap.Player.HeldPetId then placePetAt(UIS:GetMouseLocation()) return end
        if not world.IsPointingAtOwnDummy(Vector2.new(input.Position.X,input.Position.Y)) then doAttack() end
    elseif code==Enum.KeyCode.P then windows.open("Pets")
    elseif code==Enum.KeyCode.R and mount.Visible then toggleMount()
    elseif code.Value>=Enum.KeyCode.One.Value and code.Value<=Enum.KeyCode.Nine.Value then
        local idx=(code.Value-Enum.KeyCode.One.Value)+1
        local targetPet=hotbar.petAt(idx)
        if targetPet then holdFromHotbar(targetPet) end
    end
end)
local typingEndedAt=0
UIS.TextBoxFocusReleased:Connect(function() typingEndedAt=os.clock() end)
-- What a mouse click does on a computer, a tap does on a phone.
FingerTap.new(function(position)
    if revealing or tutorialPanel.isOpen() then return end
    if windows.current()=="Backpack" then
        -- A tap on blank screen closes the Backpack. Two taps are not that:
        -- one on an empty hotbar slot, and one that hides the keyboard after typing in the search box.
        local onSlot=hotbar.slotIndexAtPoint(position.X,position.Y)~=nil
        local hidKeyboard=os.clock()-typingEndedAt<0.5
        if not onSlot and not hidKeyboard then windows.close() end
        return
    end
    if windows.current() then return end
    if state.snap.Player.HeldPetId then placePetAt(position,true) return end
    if not world.IsPointingAtOwnDummy(position) then doAttack() end
end)
net.On("StateChanged",refresh)
net.On("Notification",function(kind,msg) notify(msg,kind=="Warning") end)
net.On("PetHatched",function(pet)
    if pet.DevSample or pet.OriginStage==0 or revealing then return end
    revealing=true
    pendingHatch=nil
    task.defer(function()
        windows.hideAll()
        renderHotbar()
        -- The neck charm's dice come first. The server threw them when it hatched the egg.
        local roll=state.snap.Player.LastRoll
        if roll and roll.PetId==pet.Id then diceShow(cutscenes,roll) end
        hatchShow(cutscenes,pet,theme.FormatPetName(pet).."  •  "..(pet.WeightKg or 1).." kg",theme.FormatOdds(pet.Odds))
        state.selected=pet.Id
        revealing=false
        windows.open("Hatch")
    end)
end)
net.On("ActionResult",function(res)
    if res.Action=="ClaimIndex" then
        pendingClaim=nil
        if res.Ok then notify("+"..res.CoinsEarned.." coins   +"..res.FoodEarned.." food")
        else notify(res.Code=="INDEX_LOCKED" and "Pet locked" or res.Code=="ALREADY_CLAIMED" and "Already claimed" or res.Code,true) end
        return
    end
    if res.Action=="SellPet" and res.Ok then
        notify("Sold pet for +$"..theme.FormatNumber(res.CoinsEarned or 0))
        return
    end
    if not res.Ok then
        if res.Action=="StrikeDummy" and res.Code=="COOLDOWN" then return end
        if res.Action=="HatchEgg" then pendingHatch=nil end
        if res.Action=="ChooseStarterPet" then tutorialPanel.unlock() end
        if res.Action=="BuyNeckCharm" or res.Action=="EquipNeckCharm" then shopPanel.unlock() end
        if res.Action=="TrainManual" or res.Action=="TrainPet" then world.CancelPendingFirstStrike() end
        if res.Code~="UNCHANGED" then notify(messages.failed[res.Code] or res.Code,true) end
        return
    end
    local done=messages.done[res.Action]
    if done then notify(done) end
end)
-- Walking up to the plaza stall opens its window, walking away closes it.
charmShop.start(function()
    return player.Character and player.Character:FindFirstChild("HumanoidRootPart")
end,function()
    local p=state.snap.Player
    if windows.current() or revealing or tutorialPanel.isOpen() or p.CarriedEggId or p.Training then return false end
    windows.open("CharmShop")
    return true
end,function()
    if windows.current()=="CharmShop" then windows.close() end
end)
gui.Enabled=true
layout()
net.Init()
refresh(net.GetSnapshot())
while root.Parent do
    task.wait(.2)
    live()
end


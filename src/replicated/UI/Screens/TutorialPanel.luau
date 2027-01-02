-- Stud-styled Tutorial UI: Step 1 — Choose your animal!
-- Vertical layout: Title -> 3-column horizontal grid of square animal cards -> Confirm button.
local D = require(script.Parent.Parent:WaitForChild("Kit"):WaitForChild("Draw"))
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local U, A = UDim2.fromOffset, Vector2.new

local TutorialPanel = {}

local GOLD = D.color("FFD441")
local INK = D.color("161820")
local ROTATE_SPEED = 1.9 -- rad/s while hovering
local RETURN_SPEED = 8 -- exponential return rate when hover ends

function TutorialPanel.new(root, onChoose)
    local backdrop = D.box(root, "TutorialBackdrop", 0, 0, 0, 0, 40)
    -- Reach past CoreUISafeInsets on all edges while keeping TutorialWindow centered at (0.5, 0.5).
    backdrop.AnchorPoint = A(0.5, 0.5)
    backdrop.Position = UDim2.fromScale(0.5, 0.5)
    backdrop.Size = UDim2.new(1, 400, 1, 400)
    backdrop.BackgroundColor3 = Color3.new(0, 0, 0)
    backdrop.BackgroundTransparency = 0.48
    backdrop.Active = true
    backdrop.Visible = false

    local win = D.tile(backdrop, "TutorialWindow", 0, 0, 684, 412, "253351", 42)
    win.AnchorPoint = A(0.5, 0.5)
    win.Position = UDim2.fromScale(0.5, 0.5)
    win.Active = true
    local scale = Instance.new("UIScale", win)

    -- Header bar
    local head = D.tile(win, "Header", 0, 0, 684, 72, "gold", 3)
    local titleLabel = D.text(head, "Title", "Choose your animal!", 16, 10, 652, 46, "white")
    titleLabel.KitStroke.Thickness = 3

    -- Vertical content container
    local content = D.box(win, "Content", 22, 86, 640, 310, 4)

    -- Horizontal 3-column grid for the 3 square animal cards
    local grid = D.box(content, "AnimalGrid", 0, 4, 640, 224, 4)
    local listLayout = Instance.new("UIListLayout")
    listLayout.FillDirection = Enum.FillDirection.Horizontal
    listLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
    listLayout.VerticalAlignment = Enum.VerticalAlignment.Center
    listLayout.Padding = UDim.new(0, 18)
    listLayout.Parent = grid

    local selectedSpecies: string? = nil
    local submitting = false
    local cards = {}
    local renderedKey = ""
    local spinConn: RBXScriptConnection? = nil

    local function stopSpinLoop()
        if spinConn then
            spinConn:Disconnect()
            spinConn = nil
        end
    end

    local function resetAllModels()
        stopSpinLoop()
        for _, entry in cards do
            entry.hovered = false
            entry.angle = 0
            if entry.model and entry.model.Parent then
                entry.model:PivotTo(entry.basePivot)
            end
        end
    end

    local function ensureSpinLoop()
        if spinConn then return end
        spinConn = RunService.RenderStepped:Connect(function(dt)
            if not backdrop.Visible or not backdrop.Parent then
                resetAllModels()
                return
            end
            local anyActive = false
            local tau = math.pi * 2
            for _, entry in cards do
                local model = entry.model
                if model and model.Parent then
                    if entry.hovered then
                        entry.angle = (entry.angle + dt * ROTATE_SPEED) % tau
                        model:PivotTo(entry.basePivot * CFrame.Angles(0, entry.angle, 0))
                        anyActive = true
                    elseif entry.angle ~= 0 then
                        -- Shortest angular delta back to 0
                        local delta = entry.angle
                        if delta > math.pi then
                            delta -= tau
                        end
                        local nextDelta = delta * math.exp(-RETURN_SPEED * dt)
                        if math.abs(nextDelta) < 0.01 then
                            entry.angle = 0
                            model:PivotTo(entry.basePivot)
                        else
                            entry.angle = nextDelta % tau
                            model:PivotTo(entry.basePivot * CFrame.Angles(0, entry.angle, 0))
                            anyActive = true
                        end
                    end
                end
            end
            if not anyActive then
                stopSpinLoop()
            end
        end)
    end

    local confirmBtn, confirmLabel = nil, nil

    local function paintConfirm()
        if not confirmBtn or not confirmLabel then return end
        local ready = selectedSpecies ~= nil and not submitting
        confirmBtn.Face.BackgroundColor3 = ready and D.color("green") or D.color("515877")
        confirmBtn.BackgroundTransparency = 1
        if submitting then
            confirmLabel.Text = "CHOOSING..."
        elseif selectedSpecies then
            confirmLabel.Text = "CHOOSE " .. string.upper(selectedSpecies) .. "!"
        else
            confirmLabel.Text = "SELECT AN ANIMAL"
        end
    end

    local function paintSelection()
        for species, entry in cards do
            local isSel = (species == selectedSpecies)
            entry.stroke.Color = isSel and GOLD or INK
            entry.stroke.Thickness = isSel and 5 or 3
            entry.face.BackgroundColor3 = isSel and D.color("blue") or D.color("354765")
            entry.badge.Visible = isSel
            if D.Motion then
                TweenService:Create(entry.scale, TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    Scale = isSel and 1.05 or 1,
                }):Play()
            else
                entry.scale.Scale = isSel and 1.05 or 1
            end
        end
        paintConfirm()
    end

    confirmBtn, confirmLabel = D.button(content, "ConfirmButton", "SELECT AN ANIMAL", 170, 244, 300, 58, "515877", function()
        if not selectedSpecies or submitting then return end
        submitting = true
        paintConfirm()
        onChoose(selectedSpecies)
    end)

    local function rebuildCards(options)
        stopSpinLoop()
        for _, child in grid:GetChildren() do
            if not child:IsA("UIListLayout") then
                child:Destroy()
            end
        end
        table.clear(cards)
        selectedSpecies = nil
        submitting = false

        for i = 1, math.min(3, #options) do
            local opt = options[i]
            local card = D.tile(grid, "Card_" .. opt.Species, 0, 0, 198, 206, "354765", 5, function()
                if submitting then return end
                selectedSpecies = opt.Species
                paintSelection()
            end)
            card.LayoutOrder = i

            local cardScale = card:FindFirstChildOfClass("UIScale") or Instance.new("UIScale", card)
            local stroke = card:FindFirstChildOfClass("UIStroke")
            if not stroke then
                stroke = Instance.new("UIStroke")
                stroke.Color = INK
                stroke.Thickness = 3
                stroke.Parent = card
            end

            -- Selected pill badge
            local badge = D.tile(card, "SelectedBadge", 44, -12, 110, 24, "gold", 8)
            D.text(badge, "Label", "SELECTED", 4, 2, 102, 18, "white")
            badge.Visible = false

            -- 1. Animal 3D Preview (top of vertical card)
            local portrait = D.icon(card, "Pet:" .. opt.Species, 27, 14, 144, true)
            local previewModel = portrait:FindFirstChildOfClass("Model")
            local basePivot = previewModel and previewModel:GetPivot() or CFrame.identity

            -- 2. Animal Name (below image)
            D.text(card, "Name", opt.DisplayName or opt.Species, 10, 162, 178, 32, "white")

            local entry = {
                card = card,
                face = card.Face,
                stroke = stroke,
                scale = cardScale,
                badge = badge,
                model = previewModel,
                basePivot = basePivot,
                hovered = false,
                angle = 0,
            }
            cards[opt.Species] = entry

            card.MouseEnter:Connect(function()
                entry.hovered = true
                ensureSpinLoop()
            end)
            card.MouseLeave:Connect(function()
                entry.hovered = false
                if entry.angle ~= 0 then
                    ensureSpinLoop()
                end
            end)
        end
        paintSelection()
    end

    backdrop.Destroying:Connect(stopSpinLoop)

    local api = {
        window = win,
        backdrop = backdrop,
        scale = scale,
    }

    function api.isOpen()
        return backdrop.Visible
    end

    function api.unlock()
        submitting = false
        paintConfirm()
    end

    function api.sync(tutorialState)
        local shouldShow = tutorialState ~= nil
            and tutorialState.Active == true
            and not tutorialState.Completed
            and tutorialState.CurrentStepId == "ChooseStarterPet"
            and tutorialState.StarterOptions ~= nil
            and #tutorialState.StarterOptions > 0

        backdrop.Visible = shouldShow
        if not shouldShow then
            submitting = false
            resetAllModels()
            return
        end

        if tutorialState.Title then
            titleLabel.Text = tutorialState.Title
        end

        local parts = {}
        for _, opt in tutorialState.StarterOptions do
            table.insert(parts, opt.Species .. ":" .. (opt.DisplayName or opt.Species))
        end
        local key = table.concat(parts, "|")
        if key ~= renderedKey then
            renderedKey = key
            rebuildCards(tutorialState.StarterOptions)
        end
    end

    return api
end

return TutorialPanel

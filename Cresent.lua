--[[
    Cresent UI Library
    An optimized, ultra-smooth, draggable UI library supporting CoreGui and PlayerGui.
    Fully loadstring-compatible deployment with integrated __index dynamic gethooks.
--]]

local UILib = (function()
    local UserInputService = game:GetService("UserInputService")
    local TweenService = game:GetService("TweenService")
    local Players = game:GetService("Players")
    local CoreGui = game:GetService("CoreGui")

    local LocalPlayer = Players.LocalPlayer
    local DefaultParent = LocalPlayer:WaitForChild("PlayerGui")

    --=========================================================
    -- DESIGN SYSTEM CONFIGURATION
    --=========================================================
    local Theme = {
        Background = Color3.fromRGB(18, 18, 22),
        Panel = Color3.fromRGB(28, 28, 34),
        PanelLight = Color3.fromRGB(38, 38, 46),
        Accent = Color3.fromRGB(88, 101, 242),
        AccentHover = Color3.fromRGB(110, 122, 255),
        Text = Color3.fromRGB(240, 240, 245),
        SubText = Color3.fromRGB(150, 150, 165),
        Stroke = Color3.fromRGB(48, 48, 58),
        Success = Color3.fromRGB(75, 181, 115),
        Font = Enum.Font.Gotham,
        FontBold = Enum.Font.GothamBold,
    }

    --=========================================================
    -- ARCHITECTURAL ENGINE HELPERS
    --=========================================================
    local function create(class, props, children)
        local inst = Instance.new(class)
        for prop, value in pairs(props or {}) do
            inst[prop] = value
        end
        for _, child in ipairs(children or {}) do
            child.Parent = inst
        end
        return inst
    end

    local function corner(radius)
        return create("UICorner", { CornerRadius = UDim.new(0, radius or 8) })
    end

    local function stroke(color, thickness)
        return create("UIStroke", {
            Color = color or Theme.Stroke,
            Thickness = thickness or 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        })
    end

    local function tween(inst, props, time, style)
        TweenService:Create(inst, TweenInfo.new(time or 0.15, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
    end

    local function makeDraggable(frame, handle)
        handle = handle or frame
        local dragging, dragInput, dragStart, startPos

        local function update(input)
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(
                startPos.X.Scale, startPos.X.Offset + delta.X,
                startPos.Y.Scale, startPos.Y.Offset + delta.Y
            )
        end

        handle.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                dragStart = input.Position
                startPos = frame.Position
                input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                    end
                end)
            end
        end)

        handle.InputChanged:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                dragInput = input
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if input == dragInput and dragging then
                update(input)
            end
        end)
    end

    --=========================================================
    -- CORE LIBRARY IMPLEMENTATION
    --=========================================================
    local Library = {}
    Library.__index = Library

    function Library.new(config)
        config = config or {}
        local self = setmetatable({}, Library)
        self._visible = true
        self.Elements = {}
        
        local TargetParent = DefaultParent
        if config.UseCoreGui then
            local success, _ = pcall(function() return CoreGui.Name end)
            if success then TargetParent = CoreGui end
        end

        self.ScreenGui = create("ScreenGui", {
            Name = config.Name or "Cresent_Engine",
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            IgnoreGuiInset = true,
            Parent = TargetParent,
        })

        self.Main = create("Frame", {
            Name = "MainWindow",
            BackgroundColor3 = Theme.Background,
            Position = UDim2.new(0.5, -220, 0.5, -260),
            Size = UDim2.new(0, 440, 0, 520),
            ClipsDescendants = true,
            Parent = self.ScreenGui,
        }, { corner(12), stroke() })

        self.TitleBar = create("Frame", {
            Name = "TitleBar",
            BackgroundColor3 = Theme.Panel,
            Size = UDim2.new(1, 0, 0, 48),
            Parent = self.Main,
        }, { corner(12) })

        create("Frame", {
            BackgroundColor3 = Theme.Panel,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 1, -12),
            Size = UDim2.new(1, 0, 0, 12),
            Parent = self.TitleBar,
        })

        self.LogoImage = create("ImageLabel", {
            Name = "Logo",
            BackgroundTransparency = 1,
            Image = config.LogoId or "rbxassetid://0",
            Position = UDim2.new(0, 14, 0.5, -14),
            Size = UDim2.new(0, 28, 0, 28),
            Parent = self.TitleBar,
        }, { corner(6) })

        self.TitleLabel = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = config.Title or "Cresent Window",
            TextColor3 = Theme.Text,
            Font = Theme.FontBold,
            TextSize = 15,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 52, 0, 0),
            Size = UDim2.new(1, -95, 1, 0),
            Parent = self.TitleBar,
        })

        self.CloseButton = create("TextButton", {
            Text = "—",
            Font = Theme.FontBold,
            TextSize = 16,
            TextColor3 = Theme.SubText,
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -42, 0, 8),
            Size = UDim2.new(0, 32, 0, 32),
            Parent = self.TitleBar,
        })

        self.CloseButton.MouseButton1Click:Connect(function() self:Toggle() end)
        makeDraggable(self.Main, self.TitleBar)

        self.Container = create("ScrollingFrame", {
            Name = "ContainerLayout",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 12, 0, 60),
            Size = UDim2.new(1, -24, 1, -72),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            ScrollBarThickness = 3,
            ScrollBarImageColor3 = Theme.Accent,
            Parent = self.Main,
        })

        self.Layout = create("UIListLayout", {
            Padding = UDim.new(0, 8),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = self.Container,
        })

        self.FloatingButton = create("ImageButton", {
            Name = "HUDToggle",
            BackgroundColor3 = Theme.Panel,
            Image = config.LogoId or "rbxassetid://0",
            Position = UDim2.new(0, 25, 0, 25),
            Size = UDim2.new(0, 50, 0, 50),
            Visible = false,
            Parent = self.ScreenGui,
        }, { corner(25), stroke(Theme.Accent, 2) })

        makeDraggable(self.FloatingButton, self.FloatingButton)

        local floatDownPos
        self.FloatingButton.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                floatDownPos = input.Position
            end
        end)

        self.FloatingButton.InputEnded:Connect(function(input)
            if (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) and floatDownPos then
                if (input.Position - floatDownPos).Magnitude < 8 then
                    self:Toggle()
                end
            end
        end)

        if config.ToggleKey then
            UserInputService.InputBegan:Connect(function(input, gpe)
                if not gpe and input.KeyCode == config.ToggleKey then self:Toggle() end
            end)
        end

        local dynamicProxy = {}
        dynamicProxy.__index = function(tbl, key)
            if Library[key] then return Library[key] end
            if rawget(tbl, "Elements") and tbl.Elements[key] then
                return tbl.Elements[key]
            end
            return nil
        end
        setmetatable(self, dynamicProxy)

        return self
    end

    function Library:Toggle()
        self._visible = not self._visible
        self.Main.Visible = self._visible
        self.FloatingButton.Visible = not self._visible
    end

    local function newCard(parent, order)
        return create("Frame", {
            BackgroundColor3 = Theme.Panel,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = order or 0,
            Parent = parent,
        }, { corner(8), stroke(), create("UIPadding", {PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12)}) })
    end

    function Library:CreateButton(config)
        config = config or {}
        local card = newCard(self.Container)
        
        local btn = create("TextButton", {
            BackgroundColor3 = Theme.Accent,
            Text = config.Text or "Action Button",
            TextColor3 = Theme.Text,
            Font = Theme.FontBold,
            TextSize = 13,
            Size = UDim2.new(1, -24, 0, 36),
            Position = UDim2.new(0, 12, 0, 0),
            AutoButtonColor = false,
            Parent = card,
        }, { corner(6) })

        btn.MouseEnter:Connect(function() tween(btn, { BackgroundColor3 = Theme.AccentHover }) end)
        btn.MouseLeave:Connect(function() tween(btn, { BackgroundColor3 = Theme.Accent }) end)
        
        btn.MouseButton1Click:Connect(function()
            tween(btn, { BackgroundColor3 = Theme.Success }, 0.05)
            task.delay(0.1, function() tween(btn, { BackgroundColor3 = Theme.AccentHover }) end)
            if config.Callback then task.spawn(config.Callback) end
        end)

        if config.Name then self.Elements[config.Name] = btn end
        return btn
    end

    function Library:CreateToggle(config)
        config = config or {}
        local state = config.Default or false
        local card = newCard(self.Container)

        create("TextLabel", {
            BackgroundTransparency = 1,
            Text = config.Text or "Feature Toggle",
            TextColor3 = Theme.Text,
            Font = Theme.Font,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 14, 0, 0),
            Size = UDim2.new(1, -80, 0, 24),
            Parent = card,
        })

        local track = create("Frame", {
            BackgroundColor3 = state and Theme.Accent or Theme.PanelLight,
            Position = UDim2.new(1, -58, 0, 0),
            Size = UDim2.new(0, 44, 0, 24),
            Parent = card,
        }, { corner(12) })

        local knob = create("Frame", {
            BackgroundColor3 = Theme.Text,
            Position = state and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10),
            Size = UDim2.new(0, 20, 0, 20),
            Parent = track,
        }, { corner(10) })

        local clicker = create("TextButton", {
            BackgroundTransparency = 1,
            Text = "",
            Size = UDim2.new(1, 0, 1, 0),
            Parent = track,
        })

        local object = {
            Get = function() return state end,
            Set = function(newState)
                state = newState
                tween(track, { BackgroundColor3 = state and Theme.Accent or Theme.PanelLight })
                tween(knob, { Position = state and UDim2.new(1, -22, 0.5, -10) or UDim2.new(0, 2, 0.5, -10) })
                if config.Callback then task.spawn(config.Callback, state) end
            end
        }

        clicker.MouseButton1Click:Connect(function() object.Set(not state) end)
        
        if config.Name then self.Elements[config.Name] = object end
        return object
    end

    function Library:CreateSlider(config)
        config = config or {}
        local min, max = config.Min or 0, config.Max or 100
        local value = math.clamp(config.Default or min, min, max)
        local card = newCard(self.Container)

        local label = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = (config.Text or "Value Tracker") .. ": " .. tostring(value),
            TextColor3 = Theme.Text,
            Font = Theme.Font,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 14, 0, 0),
            Size = UDim2.new(1, -28, 0, 18),
            Parent = card,
        })

        local barBack = create("Frame", {
            BackgroundColor3 = Theme.PanelLight,
            Position = UDim2.new(0, 14, 0, 28),
            Size = UDim2.new(1, -28, 0, 8),
            Parent = card,
        }, { corner(4) })

        local barFill = create("Frame", {
            BackgroundColor3 = Theme.Accent,
            Size = UDim2.new((value - min) / (max - min), 0, 1, 0),
            Parent = barBack,
        }, { corner(4) })

        local knob = create("Frame", {
            BackgroundColor3 = Theme.Text,
            Position = UDim2.new((value - min) / (max - min), -6, 0.5, -6),
            Size = UDim2.new(0, 12, 0, 12),
            ZIndex = 2,
            Parent = barBack,
        }, { corner(6) })

        local dragging = false
        local function updateSlider(xPos)
            local relative = math.clamp((xPos - barBack.AbsolutePosition.X) / barBack.AbsoluteSize.X, 0, 1)
            value = math.floor(min + (max - min) * relative + 0.5)
            barFill.Size = UDim2.new(relative, 0, 1, 0)
            knob.Position = UDim2.new(relative, -6, 0.5, -6)
            label.Text = (config.Text or "Value Tracker") .. ": " .. tostring(value)
            if config.Callback then task.spawn(config.Callback, value) end
        end

        barBack.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = true
                updateSlider(input.Position.X)
            end
        end)

        UserInputService.InputChanged:Connect(function(input)
            if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
                updateSlider(input.Position.X)
            end
        end)

        UserInputService.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                dragging = false
            end
        end)

        local object = {
            Get = function() return value end,
            Set = function(v)
                value = math.clamp(v, min, max)
                local relative = (value - min) / (max - min)
                barFill.Size = UDim2.new(relative, 0, 1, 0)
                knob.Position = UDim2.new(relative, -6, 0.5, -6)
                label.Text = (config.Text or "Value Tracker") .. ": " .. tostring(value)
            end
        }

        if config.Name then self.Elements[config.Name] = object end
        return object
    end

    function Library:CreateInput(config)
        config = config or {}
        local multiline = config.Multiline or false
        local card = newCard(self.Container)

        create("TextLabel", {
            BackgroundTransparency = 1,
            Text = config.Text or "Input Field",
            TextColor3 = Theme.Text,
            Font = Theme.Font,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 14, 0, 0),
            Size = UDim2.new(1, -28, 0, 18),
            Parent = card,
        })

        local box = create("TextBox", {
            BackgroundColor3 = Theme.PanelLight,
            PlaceholderText = config.Placeholder or "Type here...",
            Text = config.Default or "",
            TextColor3 = Theme.Text,
            PlaceholderColor3 = Theme.SubText,
            Font = Theme.Font,
            TextSize = 13,
            ClearTextOnFocus = false,
            MultiLine = multiline,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = multiline and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
            TextWrapped = true,
            Position = UDim2.new(0, 14, 0, 24),
            Size = UDim2.new(1, -28, 0, multiline and 80 or 34),
            Parent = card,
        }, { corner(6), stroke(), create("UIPadding", {PaddingLeft = UDim.new(0,10), PaddingRight = UDim.new(0,10), PaddingTop = UDim.new(0,multiline and 8 or 0)}) })

        local object = {
            Get = function() return box.Text end,
            Set = function(t) box.Text = t end,
            Instance = box
        }

        box.FocusLost:Connect(function(enterPressed)
            if config.Callback then task.spawn(config.Callback, box.Text, enterPressed) end
        end)

        if config.Name then self.Elements[config.Name] = object end
        return object
    end

    function Library:CreateDropdown(config)
        config = config or {}
        local options = config.Options or {}
        local multi = config.Multi or false
        local selected = {}

        if multi and config.Default then
            for _, v in ipairs(config.Default) do selected[v] = true end
        elseif not multi then
            selected.value = config.Default
        end

        local card = newCard(self.Container)
        card.ClipsDescendants = true

        create("TextLabel", {
            BackgroundTransparency = 1,
            Text = config.Text or "Selection Menu",
            TextColor3 = Theme.Text,
            Font = Theme.Font,
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 14, 0, 0),
            Size = UDim2.new(1, -80, 0, 20),
            Parent = card,
        })

        local function currentLabel()
            if multi then
                local names = {}
                for name, on in pairs(selected) do if on then table.insert(names, name) end end
                return #names > 0 and table.concat(names, ", ") or "None Selected"
            else
                return selected.value or "Choose Option..."
            end
        end

        local headerBtn = create("TextButton", {
            BackgroundColor3 = Theme.PanelLight,
            Text = "",
            Position = UDim2.new(0, 14, 0, 26),
            Size = UDim2.new(1, -28, 0, 34),
            Parent = card,
        }, { corner(6), stroke() })

        local valueLabel = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = currentLabel(),
            TextColor3 = Theme.SubText,
            Font = Theme.Font,
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(1, -40, 1, 0),
            Parent = headerBtn,
        })

        local arrow = create("TextLabel", {
            BackgroundTransparency = 1,
            Text = "▼",
            TextColor3 = Theme.SubText,
            Font = Theme.Font,
            TextSize = 10,
            Position = UDim2.new(1, -24, 0, 0),
            Size = UDim2.new(0, 16, 1, 0),
            Parent = headerBtn,
        })

        local optionsHolder = create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 14, 0, 68),
            Size = UDim2.new(1, -28, 0, 0),
            Visible = false,
            Parent = card,
        }, {
            create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder })
        })

        local optionButtons = {}
        local open = false

        local function updateDropdownVisuals()
            for name, btn in pairs(optionButtons) do
                local active = multi and selected[name] or (not multi and selected.value == name)
                tween(btn, { BackgroundColor3 = active and Theme.Accent or Theme.PanelLight, TextColor3 = active and Theme.Text or Theme.SubText }, 0.1)
            end
            valueLabel.Text = currentLabel()
        end

        for i, optName in ipairs(options) do
            local optBtn = create("TextButton", {
                BackgroundColor3 = Theme.PanelLight,
                Text = tostring(optName),
                TextColor3 = Theme.SubText,
                Font = Theme.Font,
                TextSize = 12,
                Size = UDim2.new(1, 0, 0, 30),
                LayoutOrder = i,
                Parent = optionsHolder,
            }, { corner(5), create("UIPadding", {PaddingLeft = UDim.new(0, 12)}) })
            
            optBtn.TextXAlignment = Enum.TextXAlignment.Left
            optionButtons[optName] = optBtn

            optBtn.MouseButton1Click:Connect(function()
                if multi then
                    selected[optName] = not selected[optName]
                else
                    selected.value = optName
                    open = false
                    optionsHolder.Visible = false
                    optionsHolder.Size = UDim2.new(1, -28, 0, 0)
                    tween(arrow, { Rotation = 0 })
                end
                updateDropdownVisuals()
                if config.Callback then
                    if multi then
                        local names = {}
                        for name, on in pairs(selected) do if on then table.insert(names, name) end end
                        task.spawn(config.Callback, names)
                    else
                        task.spawn(config.Callback, selected.value)
                    end
                end
            end)
        end

        updateDropdownVisuals()

        headerBtn.MouseButton1Click:Connect(function()
            open = not open
            optionsHolder.Visible = open
            optionsHolder.Size = open and UDim2.new(1, -28, 0, (#options * 34)) or UDim2.new(1, -28, 0, 0)
            tween(arrow, { Rotation = open and 180 or 0 })
        end)

        local object = {
            Get = function() return multi and selected or selected.value end,
            Close = function()
                open = false
                optionsHolder.Visible = false
                optionsHolder.Size = UDim2.new(1, -28, 0, 0)
                tween(arrow, { Rotation = 0 })
            end,
        }

        if config.Name then self.Elements[config.Name] = object end
        return object
    end

    return Library
end)()

-- core.lua
-- Services, theme table, shared helpers, the window constructor, drag system,
-- and real tab switching. Returns a function that installs everything onto the
-- shared table handed in by loader.lua.

return function(shared)
    local Services = shared.Services
    local UIS         = Services.UIS
    local TS          = Services.TS
    local CoreGui     = Services.CoreGui

    local Cloud = shared.Cloud

    --------------------------------------------------------------------------
    -- Theme table (swappable). Cloud is the soft "sleepy cloud" default.
    --------------------------------------------------------------------------
    local themes = {
        Cloud = {
            BG              = Color3.fromRGB(232, 238, 248),
            Button          = Color3.fromRGB(214, 224, 242),
            ButtonHover     = Color3.fromRGB(224, 230, 248),
            ButtonActive    = Color3.fromRGB(196, 208, 236),
            Notification    = Color3.fromRGB(226, 232, 246),
            NotificationBar = Color3.fromRGB(168, 182, 224),
            Text            = Color3.fromRGB(92, 104, 148),
            TextDim         = Color3.fromRGB(122, 134, 176),
            Divider         = Color3.fromRGB(208, 218, 238),
            Accent          = Color3.fromRGB(160, 176, 224),
            AccentSoft      = Color3.fromRGB(188, 180, 236),
            OnAccent        = Color3.fromRGB(58, 68, 116),
            Sky             = Color3.fromRGB(246, 249, 254),
            Dusk            = Color3.fromRGB(226, 226, 245),
            Card            = Color3.fromRGB(255, 255, 255),
            Shadow          = Color3.fromRGB(52, 58, 88),
            Blush           = Color3.fromRGB(240, 204, 222),
        },
        Cherry = {
            BG              = Color3.fromRGB(255, 238, 242),
            Button          = Color3.fromRGB(255, 210, 221),
            ButtonHover     = Color3.fromRGB(255, 190, 205),
            ButtonActive    = Color3.fromRGB(240, 160, 180),
            Notification    = Color3.fromRGB(255, 220, 230),
            NotificationBar = Color3.fromRGB(220, 130, 155),
            Text            = Color3.fromRGB(180, 80, 110),
            TextDim         = Color3.fromRGB(196, 122, 148),
            Divider         = Color3.fromRGB(245, 200, 215),
            Accent          = Color3.fromRGB(236, 160, 184),
            AccentSoft      = Color3.fromRGB(246, 188, 190),
            OnAccent        = Color3.fromRGB(122, 42, 70),
            Sky             = Color3.fromRGB(255, 248, 250),
            Dusk            = Color3.fromRGB(252, 226, 236),
            Card            = Color3.fromRGB(255, 255, 255),
            Shadow          = Color3.fromRGB(150, 80, 105),
            Blush           = Color3.fromRGB(255, 196, 208),
        },
    }
    shared.themes = themes
    Cloud.themes  = themes

    -- Themes written before the newer keys existed still work: anything missing
    -- is mixed from the colours that are there.
    local function complete(theme)
        local white = Color3.new(1, 1, 1)
        local derived = {
            AccentSoft = theme.Accent:Lerp(white, 0.25),
            OnAccent   = theme.Text:Lerp(Color3.new(0, 0, 0), 0.3),
            Sky        = theme.BG:Lerp(white, 0.6),
            Dusk       = theme.BG:Lerp(theme.Accent, 0.12),
            Card       = theme.BG:Lerp(white, 0.9),
            Shadow     = theme.Text,
            Blush      = theme.Accent:Lerp(white, 0.4),
        }
        for key, color in pairs(derived) do
            if theme[key] == nil then theme[key] = color end
        end
        return theme
    end
    shared.complete = complete

    --------------------------------------------------------------------------
    -- Shared fonts + slow easing constant (the "sleepy" feel, reused everywhere)
    -- The blackletter is for titles. Anything small is set in soft round Nunito.
    --------------------------------------------------------------------------
    local font = Font.new("rbxasset://fonts/families/GrenzeGotisch.json", Enum.FontWeight.Regular)
    shared.font = font

    local NUNITO = "rbxasset://fonts/families/Nunito.json"
    local fonts = {
        title = font,
        body  = Font.new(NUNITO, Enum.FontWeight.SemiBold),
        bold  = Font.new(NUNITO, Enum.FontWeight.Bold),
        heavy = Font.new(NUNITO, Enum.FontWeight.ExtraBold),
    }
    shared.fonts = fonts

    local SLOW = 0.7
    local EASE = TweenInfo.new(SLOW, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    shared.SLOW = SLOW

    --------------------------------------------------------------------------
    -- create(class, props, children): the Instance.new factory.
    -- Applies props (Parent last), parents any children, returns the instance.
    --------------------------------------------------------------------------
    local function create(class, props, children)
        local obj = Instance.new(class)
        if props then
            for k, v in pairs(props) do
                if k ~= "Parent" then
                    obj[k] = v
                end
            end
        end
        if children then
            for _, child in ipairs(children) do
                child.Parent = obj
            end
        end
        if props and props.Parent then
            obj.Parent = props.Parent
        end
        return obj
    end
    shared.create = create

    --------------------------------------------------------------------------
    -- tween(obj, props, dur?, style?, dir?): plays and returns a tween.
    -- Defaults to the slow Quad/Out easing the drag uses.
    --------------------------------------------------------------------------
    local function tween(obj, props, dur, style, dir)
        local info = EASE
        if dur or style or dir then
            info = TweenInfo.new(
                dur or SLOW,
                style or Enum.EasingStyle.Quad,
                dir or Enum.EasingDirection.Out
            )
        end
        local t = TS:Create(obj, info, props)
        t:Play()
        return t
    end
    shared.tween = tween

    --------------------------------------------------------------------------
    -- bind(gui, signal, fn): connect a global signal (UserInputService and so on)
    -- and drop the connection when the gui it belongs to is destroyed.
    --------------------------------------------------------------------------
    local function bind(gui, signal, fn)
        local connection = signal:Connect(fn)
        gui.Destroying:Connect(function()
            connection:Disconnect()
        end)
        return connection
    end
    shared.bind = bind

    --------------------------------------------------------------------------
    -- One scale for everything, so the window looks the same on any screen.
    --------------------------------------------------------------------------
    local function screenScale()
        local camera = workspace.CurrentCamera
        local view = camera and camera.ViewportSize or Vector2.new(1920, 1080)
        -- Full size down to about 800px tall, then shrink to fit. Grow past 1080p.
        local fit = math.max(math.min(1, view.Y / 800), view.Y / 1080)
        return math.clamp(math.min(fit, view.X / 620), 0.4, 1.6)
    end
    shared.screenScale = screenScale

    -- Where each extra window goes, counted in window widths from the middle, so
    -- a second one opens beside the first instead of on top of it.
    local slots = {}
    local function takeslot(gui)
        local i = 1
        while slots[i] do i = i + 1 end
        slots[i] = gui
        gui.Destroying:Connect(function() slots[i] = nil end)
        return ({ 0, -1, 1 })[i] or (i - 3) * 0.1
    end

    local WIDTH, HEIGHT = 560, 610
    local HEADER        = 102
    local DOCK, DOCKGAP = 54, 14
    local LIFT          = -(DOCK + DOCKGAP) / 2

    --------------------------------------------------------------------------
    -- Cloud:frame(titletext, subtitletext, theme) -> window
    --------------------------------------------------------------------------
    function Cloud:frame(titletext, subtitletext, theme)
        theme = complete(theme or themes.Cloud)
        local anim = shared.anim
        local draw = shared.draw

        local window = {}
        window.theme  = theme
        window.tabs   = {}
        window.active = nil

        local scale = screenScale()

        local gui = create("ScreenGui", {
            Name = "." .. titletext,
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
            Parent = CoreGui,
        })
        window.gui = gui
        local camera = workspace.CurrentCamera
        local room = math.max(0, (camera and camera.ViewportSize.X or 1920) / 2 - (WIDTH / 2 + 16) * scale)
        local shift = math.clamp(takeslot(gui) * (WIDTH + 40) * scale, -room, room)

        -- The frame only carries position. Everything visible sits in "puff",
        -- which is pinned to the bottom edge so it can melt down into the dock.
        local frame = create("Frame", {
            Name = titletext,
            Size = UDim2.new(0, WIDTH, 0, HEIGHT),
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, shift, 0.5, LIFT * scale),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = gui,
        })
        window.frame = frame
        local framescale = create("UIScale", { Scale = scale, Parent = frame })

            local puff = create("Frame", {
                Name = "Puff",
                Size = UDim2.new(1, 0, 1, 0),
                AnchorPoint = Vector2.new(0.5, 1),
                Position = UDim2.new(0.5, 0, 1, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Visible = false,
                Parent = frame,
            })
            local puffscale = create("UIScale", { Scale = 0, Parent = puff })
            draw.shadow(puff, theme, 22)

            local panel = create("Frame", {
                Name = "Panel",
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundColor3 = Color3.new(1, 1, 1),
                BackgroundTransparency = 0.03,
                BorderSizePixel = 0,
                ZIndex = 2,
                Parent = puff,
            }, {
                create("UICorner", { CornerRadius = UDim.new(0, 22) }),
                create("UIGradient", {
                    Rotation = 90,
                    Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, theme.Sky),
                        ColorSequenceKeypoint.new(0.45, theme.BG),
                        ColorSequenceKeypoint.new(1, theme.Dusk),
                    }),
                }),
                create("UIStroke", {
                    ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    Color = theme.Card,
                    Transparency = 0.25,
                }),
            })
            window.panel = panel

            local title = create("TextLabel", {
                Name = "Title",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 28, 0, 14),
                Size = UDim2.new(1, -220, 0, 54),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Center,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = titletext,
                FontFace = fonts.title,
                TextSize = 54,
                TextColor3 = theme.Text,
                Parent = panel,
            })

            local subtitle = create("TextLabel", {
                Name = "SubTitle",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 29, 0, 62),
                Size = UDim2.new(1, -220, 0, 22),
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = subtitletext or "",
                FontFace = fonts.body,
                TextSize = 19,
                TextColor3 = theme.TextDim,
                Parent = panel,
            })

            -- The sleeping cloud in the corner.
            draw.sleeper(panel, theme, UDim2.new(1, -78, 0, 54))

            -- Holder that every tab's content page is parented into.
            local content = create("Frame", {
                Name = "Content",
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ClipsDescendants = true,
                Position = UDim2.new(0, 14, 0, HEADER),
                Size = UDim2.new(1, -28, 1, -HEADER - 12),
                Parent = panel,
            })
            window.content = content

            -- Cards dissolve at both ends of the list instead of being cut off.
            local function mist(name, color, position, height, from, to)
                return create("Frame", {
                    Name = name,
                    Position = position,
                    Size = UDim2.new(1, -52, 0, height),
                    BackgroundColor3 = color,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                    Parent = panel,
                }, {
                    create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(from, to) }),
                })
            end
            mist("MistBottom", theme.BG:Lerp(theme.Dusk, 0.97), UDim2.new(0, 24, 1, -50), 38, 1, 0)
            local misttop = mist("MistTop", theme.Sky:Lerp(theme.BG, 0.38), UDim2.new(0, 24, 0, HEADER), 26, 0, 1)
            misttop.BackgroundTransparency = 1

            -- A sheet of sky over the content. Pages change behind it, which gives
            -- a real fade without needing a CanvasGroup (those blur the text).
            local veil = create("Frame", {
                Name = "Veil",
                BackgroundColor3 = theme.BG,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                Position = content.Position,
                Size = content.Size,
                ZIndex = 8,
                Visible = false,
                Parent = panel,
            }, {
                create("UICorner", { CornerRadius = UDim.new(0, 16) }),
            })

            local dragbar = create("Frame", {
                Name = "DragBar",
                Size = UDim2.new(0, 180, 0, DOCK),
                Position = UDim2.new(0.5, shift, 0.5, (LIFT + HEIGHT / 2 + DOCKGAP + DOCK / 2) * scale),
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                ZIndex = 2,
                Parent = gui,
            })
            window.dragbar = dragbar
            local dragbarscale = create("UIScale", { Scale = scale, Parent = dragbar })
            draw.shadow(dragbar, theme, DOCK / 2, 0.6)

                local dock = create("Frame", {
                    Name = "Dock",
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundColor3 = Color3.new(1, 1, 1),
                    BackgroundTransparency = 0.03,
                    BorderSizePixel = 0,
                    ZIndex = 2,
                    Parent = dragbar,
                }, {
                    create("UICorner", { CornerRadius = UDim.new(1, 0) }),
                    create("UIGradient", {
                        Rotation = 90,
                        Color = ColorSequence.new(theme.Sky, theme.BG),
                    }),
                    create("UIStroke", {
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                        Color = theme.Card,
                        Transparency = 0.25,
                    }),
                })

                local minbutton = create("TextButton", {
                    Name = "MinButton",
                    AnchorPoint = Vector2.new(1, 0.5),
                    Size = UDim2.new(0, 38, 0, 38),
                    Position = UDim2.new(1, -8, 0.5, 0),
                    BackgroundColor3 = theme.Button,
                    BackgroundTransparency = 0.3,
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                    Text = "",
                    ZIndex = 4,
                    Parent = dock,
                }, {
                    create("UICorner", { CornerRadius = UDim.new(1, 0) }),
                })
                    local setsign = draw.sign(minbutton, theme.Text, 14, true)
                    minbutton.MouseEnter:Connect(function()
                        tween(minbutton, { BackgroundColor3 = theme.ButtonActive, BackgroundTransparency = 0 })
                    end)
                    minbutton.MouseLeave:Connect(function()
                        tween(minbutton, { BackgroundColor3 = theme.Button, BackgroundTransparency = 0.3 })
                    end)

                    local min = false
                    local function setmin(value)
                        min = value
                        setsign(not min)
                        if min then
                            local mints = anim.tween(puffscale, { Scale = 0 }, "melt")
                            mints.Completed:Once(function(state)
                                if min and state == Enum.PlaybackState.Completed then
                                    puff.Visible = false
                                end
                            end)
                        else
                            puff.Visible = true
                            anim.tween(puffscale, { Scale = 1 }, "bloom")
                        end
                    end
                    minbutton.MouseButton1Click:Connect(function()
                        setmin(not min)
                    end)

                local draghitbox = create("TextButton", {
                    Name = "Hitbox",
                    Size = UDim2.new(1, 48, 1, 28),
                    Position = UDim2.new(0, -24, 0, -14),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    Parent = dragbar,
                })
                local headerhitbox = create("TextButton", {
                    Name = "HeaderHitbox",
                    Size = UDim2.new(1, 0, 0, HEADER - 8),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Text = "",
                    Parent = panel,
                })

                ----------------------------------------------------------------
                -- Drag system: spawn a slow 0.7s Quad/Out tween toward the new
                -- position on every mouse move, so the frame trails the cursor
                -- with that soft, lagging cloud feel. The dock and the header
                -- both work as handles.
                ----------------------------------------------------------------
                local dragging = false
                local mousestart, framestart, dragbarstart
                local function startdrag(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        dragging = true
                        mousestart = input.Position
                        framestart = frame.Position
                        dragbarstart = dragbar.Position
                    end
                end
                draghitbox.InputBegan:Connect(startdrag)
                headerhitbox.InputBegan:Connect(startdrag)
                bind(gui, UIS.InputChanged, function(input)
                    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement) then
                        local distance = input.Position - mousestart
                        local tsinfo = TweenInfo.new(0.7, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
                        TS:Create(frame, tsinfo, {Position = framestart + UDim2.new(0, distance.X, 0, distance.Y)}):Play()
                        TS:Create(dragbar, tsinfo, {Position = dragbarstart + UDim2.new(0, distance.X, 0, distance.Y)}):Play()
                    end
                end)
                bind(gui, UIS.InputEnded, function(input)
                    if input.UserInputType == Enum.UserInputType.MouseButton1 then
                        dragging = false
                    end
                end)

                local tabbar = create("ScrollingFrame", {
                    Name = "Tabs",
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    Position = UDim2.new(0, 8, 0, 8),
                    Size = UDim2.new(1, -60, 1, -16),
                    CanvasSize = UDim2.new(0, 0, 0, 0),
                    ScrollingDirection = Enum.ScrollingDirection.X,
                    ScrollBarThickness = 0,
                    ZIndex = 3,
                    Parent = dock,
                })
                window.tabbar = tabbar

                    -- The highlight slides between tabs instead of each tab
                    -- lighting up on its own.
                    local highlight = create("Frame", {
                        Name = "Highlight",
                        Size = UDim2.new(0, 0, 1, 0),
                        BackgroundColor3 = Color3.new(1, 1, 1),
                        BorderSizePixel = 0,
                        Parent = tabbar,
                    }, {
                        create("UICorner", { CornerRadius = UDim.new(1, 0) }),
                        draw.gradient(theme),
                    })

                    local tabrow = create("Frame", {
                        Name = "Row",
                        Size = UDim2.new(1, 0, 1, 0),
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ZIndex = 2,
                        Parent = tabbar,
                    }, {
                        create("UIListLayout", {
                            FillDirection = Enum.FillDirection.Horizontal,
                            SortOrder = Enum.SortOrder.LayoutOrder,
                        }),
                    })

        ------------------------------------------------------------------------
        -- Dock layout: measure the tabs, size the dock to fit them, and keep the
        -- highlight under the active one. Long tab lists scroll inside the dock.
        ------------------------------------------------------------------------
        local settled = false
        local function layoutdock()
            local x, left, width = 0, 0, 0
            for _, entry in ipairs(window.tabs) do
                local w = entry.tabButton.AbsoluteSize.X / scale
                if entry == window.active then left, width = x, w end
                x = x + w
            end
            local dockwidth = math.clamp(x + 60, 120, WIDTH)
            tabbar.CanvasSize = UDim2.new(0, x, 0, 0)

            local size = { Size = UDim2.new(0, dockwidth, 0, DOCK) }
            local slide = { Position = UDim2.new(0, left, 0, 0), Size = UDim2.new(0, width, 1, 0) }
            if settled then
                tween(dragbar, size)
                tween(highlight, slide)
            else
                dragbar.Size = size.Size
                highlight.Position, highlight.Size = slide.Position, slide.Size
            end

            -- Bring the active tab into view when the dock is scrolling.
            local seen = dockwidth - 60
            local offset = math.clamp(left + width / 2 - seen / 2, 0, math.max(0, x - seen))
            tween(tabbar, { CanvasPosition = Vector2.new(offset * scale, 0) })
        end

        ------------------------------------------------------------------------
        -- Keep the window sized to the screen if the resolution changes.
        ------------------------------------------------------------------------
        if camera then
            bind(gui, camera:GetPropertyChangedSignal("ViewportSize"), function()
                scale = screenScale()
                framescale.Scale = scale
                dragbarscale.Scale = scale
                dragbar.Position = frame.Position + UDim2.new(0, 0, 0, (HEIGHT / 2 + DOCKGAP + DOCK / 2) * scale)
                layoutdock()
            end)
        end

        ------------------------------------------------------------------------
        -- Tab switching: the sky veil closes over the old page, the pages swap,
        -- and the new cards drift in from whichever side the tab is on.
        ------------------------------------------------------------------------
        local switch = 0
        local function show(entry)
            if window.active == entry then return end
            local old = window.active
            window.active = entry
            switch = switch + 1
            local mine = switch

            for _, other in ipairs(window.tabs) do
                tween(other.tabButton, { TextColor3 = other == entry and theme.OnAccent or theme.TextDim })
            end
            layoutdock()

            if not old then
                entry.page.Visible = true
                return
            end

            local direction = entry.index > old.index and 1 or -1
            veil.Visible = true
            local close = anim.tween(veil, { BackgroundTransparency = 0 }, "blink")
            close.Completed:Once(function()
                if switch ~= mine then return end
                for _, other in ipairs(window.tabs) do
                    other.page.Visible = other == entry
                end
                entry.checkmist()
                anim.revealPage(entry.page, direction)
                anim.tween(veil, { BackgroundTransparency = 1 }, "soft").Completed:Once(function()
                    if switch == mine then veil.Visible = false end
                end)
            end)
        end
        window.show = function(_, entry) show(entry) end

        -- Opening: the dock is there first, then the window blooms up out of it.
        task.defer(function()
            settled = true
            setmin(false)
        end)

        --------------------------------------------------------------------------
        -- window:tab(name) -> tab object with component methods attached
        --------------------------------------------------------------------------
        function window:tab(name)
            local entry = {}

            local tab = create("TextButton", {
                Name = name,
                Text = name,
                Size = UDim2.new(0, 0, 1, 0),
                AutomaticSize = Enum.AutomaticSize.X,
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AutoButtonColor = false,
                FontFace = fonts.bold,
                TextSize = 19,
                TextColor3 = theme.TextDim,
                LayoutOrder = #window.tabs + 1,
                Parent = tabrow,
            }, {
                create("UIPadding", { PaddingLeft = UDim.new(0, 18), PaddingRight = UDim.new(0, 18) }),
            })
            entry.tabButton = tab
            entry.index = #window.tabs + 1
            tab:GetPropertyChangedSignal("AbsoluteSize"):Connect(layoutdock)

            tab.MouseEnter:Connect(function()
                if window.active ~= entry then
                    tween(tab, { TextColor3 = theme.Text })
                end
            end)
            tab.MouseLeave:Connect(function()
                if window.active ~= entry then
                    tween(tab, { TextColor3 = theme.TextDim })
                end
            end)

            local page = create("ScrollingFrame", {
                Name = name .. "Page",
                Size = UDim2.new(1, 0, 1, 0),
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                CanvasSize = UDim2.new(0, 0, 0, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.Y,
                ScrollBarThickness = 4,
                ScrollBarImageColor3 = theme.Accent,
                ScrollBarImageTransparency = 0.3,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                Visible = false,
                Parent = content,
            }, {
                create("UIListLayout", {
                    Padding = UDim.new(0, 18),
                    SortOrder = Enum.SortOrder.LayoutOrder,
                }),
                create("UIPadding", {
                    PaddingTop = UDim.new(0, 4),
                    PaddingLeft = UDim.new(0, 10),
                    PaddingRight = UDim.new(0, 14),
                    PaddingBottom = UDim.new(0, 26),
                }),
            })
            entry.page = page
            entry.container = page

            -- The top mist only shows once there is something scrolled under it.
            local function checkmist()
                if window.active == entry then
                    tween(misttop, { BackgroundTransparency = page.CanvasPosition.Y > 4 and 0 or 1 }, 0.4)
                end
            end
            entry.checkmist = checkmist
            page:GetPropertyChangedSignal("CanvasPosition"):Connect(checkmist)

            tab.MouseButton1Click:Connect(function()
                show(entry)
            end)

            -- Context handed to every component builder.
            local ctx = {
                container = page,
                theme     = theme,
                shared    = shared,
                window    = window,
                entry     = entry,
            }
            entry.ctx = ctx

            -- Attach every registered component as a chainable method.
            for methodName, builder in pairs(shared.components or {}) do
                entry[methodName] = function(_, opts)
                    return builder(ctx, opts)
                end
            end

            table.insert(window.tabs, entry)
            layoutdock()
            if not window.active then
                show(entry)
            end
            return entry
        end

        return window
    end
end

-- notifications.lua
-- Queued toast notifications. They slide in slow from the right, hold for
-- Duration, fade out, and the rest slide up to fill the gap. Installs
-- Cloud:notify onto the shared Cloud table.

return function(shared)
    local create = shared.create
    local tween  = shared.tween
    local fonts  = shared.fonts
    local CoreGui = shared.Services.CoreGui
    local Cloud  = shared.Cloud
    local SLOW   = shared.SLOW
    local anim   = shared.anim
    local draw   = shared.draw

    local TOAST_W = 330
    local GAP = 14
    local MARGIN = 24

    local gui = create("ScreenGui", {
        Name = ".CloudNotifications",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 9999,
        Parent = CoreGui,
    })

    local active = {}

    -- Newest sits at the bottom, the rest ride up on top of it. Heights are read
    -- live because a toast grows to fit its text.
    local function reflow()
        local y = MARGIN
        for _, toast in ipairs(active) do
            tween(toast.frame, { Position = UDim2.new(1, -MARGIN, 1, -y) })
            y = y + toast.frame.AbsoluteSize.Y + GAP
        end
    end

    function Cloud:notify(opts)
        opts = opts or {}
        local theme = shared.complete(opts.Theme or shared.themes.Cloud)
        local duration = opts.Duration or 4

        local frame = create("Frame", {
            Name = "Toast",
            AnchorPoint = Vector2.new(1, 1),
            Position = UDim2.new(1, TOAST_W * 1.6, 1, -MARGIN),
            Size = UDim2.new(0, TOAST_W, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = gui,
        }, {
            create("UIScale", { Scale = shared.screenScale() }),
        })
        draw.shadow(frame, theme, 20, 0.7)

        local card = create("Frame", {
            Name = "Card",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.05,
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = frame,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 20) }),
            create("UIGradient", {
                Rotation = 90,
                Color = ColorSequence.new(theme.Sky, theme.Notification),
            }),
            create("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Color = theme.Card,
                Transparency = 0.25,
            }),
        })

        local badge = draw.badge(card, theme, 46, UDim2.new(0, 42, 0, 38))

        local words = create("Frame", {
            Name = "Words",
            Position = UDim2.new(0, 80, 0, 0),
            Size = UDim2.new(1, -100, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = card,
        }, {
            create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
            create("UIPadding", { PaddingTop = UDim.new(0, 13), PaddingBottom = UDim.new(0, 22) }),
        })
        create("TextLabel", {
            Name = "Title",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 25),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = opts.Title or "Notification",
            FontFace = fonts.heavy,
            TextSize = 20,
            TextColor3 = theme.Text,
            Parent = words,
        })
        local body = create("TextLabel", {
            Name = "Body",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Top,
            TextWrapped = true,
            Text = opts.Text or "",
            FontFace = fonts.body,
            TextSize = 18,
            TextColor3 = theme.TextDim,
            LayoutOrder = 1,
            Parent = words,
        })
        anim.typewriter(body, opts.Text or "", math.min(duration * 0.35, 1.4))

        -- Time left, as a short soft bar that drains.
        local rail = create("Frame", {
            Name = "Rail",
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 20, 1, -10),
            Size = UDim2.new(1, -40, 0, 4),
            BackgroundColor3 = theme.Divider,
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            Parent = card,
        }, {
            create("UICorner", { CornerRadius = UDim.new(1, 0) }),
        })
        local progress = create("Frame", {
            Name = "Progress",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = theme.NotificationBar,
            BorderSizePixel = 0,
            Parent = rail,
        }, {
            create("UICorner", { CornerRadius = UDim.new(1, 0) }),
        })
        anim.progress(progress, duration)
        anim.tween(badge, { Position = badge.Position + UDim2.new(0, 0, 0, 3) }, anim.loopInfo(1.8))

        local toast = { frame = frame }
        table.insert(active, 1, toast)
        frame:GetPropertyChangedSignal("AbsoluteSize"):Connect(reflow)
        reflow()

        local dismissed = false
        local function dismiss()
            if dismissed then return end
            dismissed = true
            local idx = table.find(active, toast)
            if idx then table.remove(active, idx) end
            tween(frame, { Position = UDim2.new(1, TOAST_W * 1.6, frame.Position.Y.Scale, frame.Position.Y.Offset) })
            task.delay(SLOW, function()
                frame:Destroy()
            end)
            reflow()
        end

        task.delay(duration, dismiss)
        return { Dismiss = dismiss }
    end
end

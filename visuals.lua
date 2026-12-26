-- visuals.lua
-- Shapes drawn out of plain frames: soft shadows, the accent gradient, the
-- plus/minus sign, tick dots, and the sleeping cloud. No image assets, so there
-- is nothing to fail to load, and nothing is rotated because rotated objects
-- ignore ClipsDescendants and would float outside a scrolling page.

return function(shared)
    local create = shared.create
    local tween  = shared.tween
    local fonts  = shared.fonts
    local anim   = shared.anim

    local draw = {}
    shared.draw = draw

    local ROUND = UDim.new(1, 0)

    ------------------------------------------------------------------------
    -- Accent gradient used by everything that is "on".
    ------------------------------------------------------------------------
    function draw.gradient(theme)
        return create("UIGradient", {
            Rotation = 15,
            Color = ColorSequence.new(theme.Accent, theme.AccentSoft),
        })
    end

    ------------------------------------------------------------------------
    -- Soft shadow: a stack of nearly invisible rounded frames, each a little
    -- larger than the last. Sits behind its siblings (ZIndex 0).
    ------------------------------------------------------------------------
    function draw.shadow(parent, theme, radius, strength)
        local holder = create("Frame", {
            Name = "Shadow",
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.new(0, 0, 0, 8 * (strength or 1)),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 0,
            Parent = parent,
        })
        for i = 1, 9 do
            local grow = i * 3.5 * (strength or 1)
            create("Frame", {
                Position = UDim2.new(0, -grow, 0, -grow),
                Size = UDim2.new(1, grow * 2, 1, grow * 2),
                BackgroundColor3 = theme.Shadow,
                BackgroundTransparency = 0.98,
                BorderSizePixel = 0,
                Parent = holder,
            }, {
                create("UICorner", { CornerRadius = UDim.new(0, radius + grow) }),
            })
        end
        return holder
    end

    ------------------------------------------------------------------------
    -- Plus / minus sign. Returns set(open): the upright bar shrinks away to
    -- turn a plus into a minus.
    ------------------------------------------------------------------------
    function draw.sign(parent, color, size, open)
        local holder = create("Frame", {
            Name = "Sign",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, size, 0, size),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parent,
        })
        local function bar(w, h)
            return create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, w, 0, h),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
                Parent = holder,
            }, {
                create("UICorner", { CornerRadius = ROUND }),
            })
        end
        bar(size, 2)
        local upright = bar(2, open and 0 or size)
        return function(value)
            tween(upright, { Size = UDim2.new(0, 2, 0, value and 0 or size) })
        end, holder
    end

    ------------------------------------------------------------------------
    -- Tick: a round (pick one) or squared (pick many) marker whose middle
    -- grows in when selected. Returns set(on).
    ------------------------------------------------------------------------
    function draw.tick(parent, theme, squared)
        local ring = create("Frame", {
            Name = "Tick",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.new(0, 18, 0, 18),
            BackgroundColor3 = theme.Card,
            BorderSizePixel = 0,
            Parent = parent,
        }, {
            create("UICorner", { CornerRadius = squared and UDim.new(0, 6) or ROUND }),
        })
        local edge = create("UIStroke", { Color = theme.Accent, Transparency = 0.5, Parent = ring })
        local core = create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, 0, 0, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = ring,
        }, {
            create("UICorner", { CornerRadius = squared and UDim.new(0, 4) or ROUND }),
            draw.gradient(theme),
        })
        return function(on)
            local d = on and 12 or 0
            anim.tween(core, { Size = UDim2.new(0, d, 0, d) }, on and "softBack" or "settle")
            tween(edge, { Transparency = on and 0.1 or 0.5 })
        end
    end

    ------------------------------------------------------------------------
    -- A cloud built from a pill and two circles, drawn in a 96 x 60 box.
    ------------------------------------------------------------------------
    function draw.cloud(parent, color, size, position)
        local holder = create("Frame", {
            Name = "CloudShape",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = position or UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(0, size, 0, size * 0.625),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parent,
        })
        local function blob(x, y, w, h)
            create("Frame", {
                Position = UDim2.new(x / 96, 0, y / 60, 0),
                Size = UDim2.new(w / 96, 0, h / 60, 0),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
                Parent = holder,
            }, {
                create("UICorner", { CornerRadius = ROUND }),
            })
        end
        blob(0, 28, 96, 32)
        blob(12, 12, 40, 40)
        blob(36, 0, 48, 48)
        return holder
    end

    ------------------------------------------------------------------------
    -- Sleeping face: two closed eyes and a bit of blush.
    ------------------------------------------------------------------------
    local function face(cloud, theme, size)
        local unit = size / 96
        local eyes = {}
        for _, x in ipairs({ 34, 60 }) do
            table.insert(eyes, create("Frame", {
                Name = "Eye",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(x / 96, 0, 0.62, 0),
                Size = UDim2.new(0, 9 * unit, 0, 2.5 * unit),
                BackgroundColor3 = theme.Text,
                BorderSizePixel = 0,
                ZIndex = 3,
                Parent = cloud,
            }, {
                create("UICorner", { CornerRadius = ROUND }),
            }))
        end
        for _, x in ipairs({ 25, 69 }) do
            create("Frame", {
                Name = "Blush",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(x / 96, 0, 0.75, 0),
                Size = UDim2.new(0, 9 * unit, 0, 5 * unit),
                BackgroundColor3 = theme.Blush,
                BorderSizePixel = 0,
                ZIndex = 2,
                Parent = cloud,
            }, {
                create("UICorner", { CornerRadius = ROUND }),
            })
        end
        return eyes
    end

    -- Small still version, used on toasts.
    function draw.badge(parent, theme, size, position)
        draw.cloud(parent, theme.Accent:Lerp(theme.Card, 0.45), size, position + UDim2.new(0, 0, 0, 2))
        local cloud = draw.cloud(parent, theme.Card, size, position)
        cloud.ZIndex = 2
        face(cloud, theme, size)
        return cloud
    end

    ------------------------------------------------------------------------
    -- The window's sleeping cloud: bobs slowly, lets out a "z" now and then,
    -- and peeks at the cursor when it gets too close.
    ------------------------------------------------------------------------
    function draw.sleeper(parent, theme, position)
        local size = 84
        local bed = create("Frame", {
            Name = "Sleeper",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = position,
            Size = UDim2.new(0, size, 0, size * 0.625),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = parent,
        })
        local body = create("Frame", {
            Name = "Body",
            Size = UDim2.new(1, 0, 1, 0),
            Position = UDim2.new(0, 0, 0, -2),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = bed,
        })
        -- a fainter one drifting behind it
        local far = draw.cloud(bed, theme.BG:Lerp(theme.Accent, 0.1), 46, UDim2.new(0, -14, 0.5, 12))
        far.ZIndex = 0
        tween(far, { Position = UDim2.new(0, -34, 0.5, 12) }).Completed:Once(function()
            anim.tween(far, { Position = UDim2.new(0, 2, 0.5, 12) }, anim.loopInfo(11))
        end)

        draw.cloud(body, theme.BG:Lerp(theme.Accent, 0.4), size, UDim2.new(0.5, 0, 0.5, 4))
        local cloud = draw.cloud(body, theme.Card, size)
        cloud.ZIndex = 2
        local eyes = face(cloud, theme, size)
        anim.tween(body, { Position = UDim2.new(0, 0, 0, 4) }, anim.loopInfo(2.8))

        local awake = false
        bed.MouseEnter:Connect(function()
            awake = true
            for _, eye in ipairs(eyes) do anim.tween(eye, { Size = UDim2.new(0, 6, 0, 8) }, "soft") end
        end)
        bed.MouseLeave:Connect(function()
            awake = false
            for _, eye in ipairs(eyes) do anim.tween(eye, { Size = UDim2.new(0, 8, 0, 2) }, "slowSoft") end
        end)

        local alive = true
        bed.Destroying:Connect(function() alive = false end)
        task.spawn(function()
            while alive do
                task.wait(1.9)
                if alive and not awake then
                    local z = create("TextLabel", {
                        Name = "Z",
                        BackgroundTransparency = 1,
                        AnchorPoint = Vector2.new(0.5, 0.5),
                        Position = UDim2.new(1, -8, 0, 8),
                        Size = UDim2.new(0, 20, 0, 20),
                        Text = "z",
                        FontFace = fonts.heavy,
                        TextSize = 14,
                        TextColor3 = theme.Accent,
                        TextTransparency = 0.1,
                        ZIndex = 4,
                        Parent = bed,
                    })
                    anim.tween(z, {
                        Position = UDim2.new(1, 18, 0, -20),
                        TextSize = 24,
                        TextTransparency = 1,
                    }, anim.info(3.2, Enum.EasingStyle.Sine)).Completed:Once(function()
                        z:Destroy()
                    end)
                end
            end
        end)
        return bed
    end
end

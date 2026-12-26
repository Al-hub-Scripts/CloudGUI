-- components.lua
-- Every tab-attached component. Each builder takes (ctx, opts) where ctx
-- carries the container to parent into, the theme, and the shared helpers.
-- Components that accept a Flag write their live value into shared.flags and
-- register a :Set on shared.flagControls so presets can drive the UI.

return function(shared)
    local create = shared.create
    local tween  = shared.tween
    local bind   = shared.bind
    local fonts  = shared.fonts
    local flags  = shared.flags
    local UIS    = shared.Services.UIS
    local anim   = shared.anim
    local draw   = shared.draw

    shared.flagControls = shared.flagControls or {}
    local flagControls = shared.flagControls

    local C = {}

    local ROW   = 48    -- height of a one-line row
    local INSET = 18    -- text distance from the card edge
    local ROUND = UDim.new(1, 0)

    local function isPress(input)
        return input.UserInputType == Enum.UserInputType.MouseButton1
            or input.UserInputType == Enum.UserInputType.Touch
    end
    local function isMove(input)
        return input.UserInputType == Enum.UserInputType.MouseMovement
            or input.UserInputType == Enum.UserInputType.Touch
    end

    --------------------------------------------------------------------------
    -- helpers
    --------------------------------------------------------------------------
    -- control is the component's api object, which exposes a colon :Set(value).
    -- Stored so the preset loader can drive both the flag and the live UI.
    local function register(opts, default, control)
        if opts and opts.Flag ~= nil then
            flags[opts.Flag] = default
            flagControls[opts.Flag] = control
        end
    end

    -- group: one titled block on the page. "Inner" is what drifts in when the tab
    -- opens, and the card inside it is what rows get parented into.
    local function group(ctx, title)
        local block = create("Frame", {
            Name = "Section",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = ctx.container,
        })
        local inner = create("Frame", {
            Name = "Inner",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = block,
        }, {
            create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
        })
        if title then
            create("TextLabel", {
                Name = "Title",
                BackgroundTransparency = 1,
                Size = UDim2.new(1, 0, 0, 24),
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = title,
                FontFace = fonts.heavy,
                TextSize = 18,
                TextColor3 = ctx.theme.TextDim,
                Parent = inner,
            }, {
                create("UIPadding", { PaddingLeft = UDim.new(0, 8) }),
            })
        end
        return block, inner
    end

    local function makeCard(ctx, parent)
        return create("Frame", {
            Name = "Card",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = ctx.theme.Card,
            BackgroundTransparency = 0.38,
            BorderSizePixel = 0,
            LayoutOrder = 1,
            Parent = parent,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 16) }),
            create("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Color = ctx.theme.Accent,
                Transparency = 0.82,
            }),
            create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
            create("UIPadding", { PaddingTop = UDim.new(0, 5), PaddingBottom = UDim.new(0, 5) }),
        })
    end

    -- The card rows go into: the current section's, or an untitled one if the tab
    -- never called :section. It is only made once something needs it.
    local function cardOf(ctx)
        if not ctx.card then
            if not ctx.inner then
                local _, inner = group(ctx)
                ctx.inner = inner
            end
            ctx.card = makeCard(ctx, ctx.inner)
        end
        return ctx.card
    end

    -- A row plus the soft fill that shows up behind it on hover.
    local function makeRow(ctx, height)
        local row = create("Frame", {
            Name = "Row",
            Size = UDim2.new(1, 0, 0, height or ROW),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = cardOf(ctx),
        })
        local fill = create("Frame", {
            Name = "Fill",
            Position = UDim2.new(0, 6, 0, 1),
            Size = UDim2.new(1, -12, 1, -2),
            BackgroundColor3 = ctx.theme.Button,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 0,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 12) }),
        })
        return row, fill
    end

    local function rowLabel(row, theme, text, height)
        return create("TextLabel", {
            Name = "Label",
            BackgroundTransparency = 1,
            Position = UDim2.new(0, INSET, 0, 0),
            Size = UDim2.new(0.55, -INSET, 0, height or ROW),
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = text or "",
            FontFace = fonts.body,
            TextSize = 20,
            TextColor3 = theme.Text,
            Parent = row,
        })
    end

    -- Expandable row: header button on top, a clipped holder that opens under it.
    local function makeExpander(ctx, name, text)
        local container = create("Frame", {
            Name = name,
            Size = UDim2.new(1, 0, 0, ROW),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = cardOf(ctx),
        }, {
            create("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }),
        })
        local head = create("Frame", {
            Name = "Head",
            Size = UDim2.new(1, 0, 0, ROW),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = container,
        })
        local fill = create("Frame", {
            Name = "Fill",
            Position = UDim2.new(0, 6, 0, 1),
            Size = UDim2.new(1, -12, 1, -2),
            BackgroundColor3 = ctx.theme.Button,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ZIndex = 0,
            Parent = head,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 12) }),
        })
        local label = rowLabel(head, ctx.theme, text)
        local header = create("TextButton", {
            Name = "Header",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            ZIndex = 5,
            Parent = head,
        })
        local holder = create("Frame", {
            Name = "Holder",
            Size = UDim2.new(1, 0, 0, 0),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            LayoutOrder = 1,
            Parent = container,
        })
        anim.rowHover(header, fill, label)
        return container, head, header, holder
    end

    --------------------------------------------------------------------------
    -- button
    --------------------------------------------------------------------------
    function C.button(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme

        local row = makeRow(ctx, ROW + 2)
        local face = create("Frame", {
            Name = "Face",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(1, -20, 1, -8),
            BackgroundColor3 = theme.Button,
            BackgroundTransparency = 0.2,
            BorderSizePixel = 0,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 12) }),
        })
        local stroke = create("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = theme.Accent,
            Transparency = 0.7,
            Parent = face,
        })
        local btn = create("TextButton", {
            Name = "Button",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            Text = opts.Text or "Button",
            FontFace = fonts.bold,
            TextSize = 19,
            TextColor3 = theme.Text,
            ZIndex = 6,
            Parent = face,
        })

        anim.hover(btn, face, theme, { stroke = stroke, restTrans = 0.2, lift = 1.01 })
        anim.press(btn, face, theme)

        btn.MouseButton1Click:Connect(function()
            anim.sheen(face, theme)
            if opts.Callback then opts.Callback() end
        end)

        return { instance = row }
    end

    --------------------------------------------------------------------------
    -- toggle
    --------------------------------------------------------------------------
    function C.toggle(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme
        local state = opts.Default or false

        local row, fill = makeRow(ctx)
        local label = rowLabel(row, theme, opts.Text)

        local pill = create("Frame", {
            Name = "Pill",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -INSET, 0.5, 0),
            Size = UDim2.new(0, 48, 0, 28),
            BackgroundColor3 = theme.Button:Lerp(theme.ButtonActive, 0.45),
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
        })
        -- The accent gradient lives on its own layer so it can fade in.
        local glow = create("Frame", {
            Name = "Glow",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = pill,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
            draw.gradient(theme),
        })
        local knob = create("Frame", {
            Name = "Knob",
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 4, 0.5, 0),
            Size = UDim2.new(0, 20, 0, 20),
            BackgroundColor3 = theme.Card,
            BorderSizePixel = 0,
            ZIndex = 3,
            Parent = pill,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
            create("UIStroke", { Color = theme.Shadow, Transparency = 0.88 }),
        })

        -- The knob stretches while held and leans on whichever side it rests.
        local function place(width, preset)
            anim.tween(knob, {
                Size = UDim2.new(0, width, 0, 20),
                Position = state and UDim2.new(1, -4 - width, 0.5, 0) or UDim2.new(0, 4, 0.5, 0),
            }, preset)
        end

        local function setState(value, fire)
            state = value and true or false
            tween(glow, { BackgroundTransparency = state and 0 or 1 })
            place(20, "softBack")
            if opts.Flag ~= nil then flags[opts.Flag] = state end
            if fire ~= false and opts.Callback then opts.Callback(state) end
        end

        local btn = create("TextButton", {
            Name = "Button",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            Text = "",
            ZIndex = 5,
            Parent = row,
        })
        anim.rowHover(btn, fill, label)
        btn.MouseButton1Down:Connect(function() place(27, "gentle") end)
        btn.MouseLeave:Connect(function() place(20, "settle") end)
        btn.MouseButton1Click:Connect(function()
            setState(not state)
        end)

        local api = { instance = row }
        function api:Set(value) setState(value) end
        register(opts, state, api)
        setState(state, false)
        return api
    end

    --------------------------------------------------------------------------
    -- slider
    --------------------------------------------------------------------------
    function C.slider(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme
        local min = opts.Min or 0
        local max = opts.Max or 100
        local decimals = opts.Decimals or 0
        local value = opts.Default or min

        local function round(v)
            local m = 10 ^ decimals
            return math.floor(v * m + 0.5) / m
        end

        local row, hoverFill = makeRow(ctx, 70)
        local label = rowLabel(row, theme, opts.Text, 42)

        local valueLabel = create("TextLabel", {
            Name = "Value",
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -INSET, 0, 9),
            Size = UDim2.new(0, 0, 0, 25),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = theme.Button,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            Text = tostring(value),
            FontFace = fonts.bold,
            TextSize = 17,
            TextColor3 = theme.Text,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 9) }),
            create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
        })

        local KNOB = 20
        local track = create("Frame", {
            Name = "Track",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0, 51),
            Size = UDim2.new(1, -INSET * 2, 0, 8),
            BackgroundColor3 = theme.Button:Lerp(theme.ButtonActive, 0.45),
            BackgroundTransparency = 0,
            BorderSizePixel = 0,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
        })
        local fill = create("Frame", {
            Name = "Fill",
            Size = UDim2.new(0, KNOB, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = track,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
            draw.gradient(theme),
        })
        -- The knob rides on the end of the fill, so the two can never drift apart.
        local seat = create("Frame", {
            Name = "Seat",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(1, -KNOB / 2, 0.5, 0),
            Size = UDim2.new(0, KNOB, 0, KNOB),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = fill,
        })
        local knob = create("Frame", {
            Name = "Knob",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = theme.Card,
            BorderSizePixel = 0,
            ZIndex = 3,
            Parent = seat,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
        })
        local halo = create("UIStroke", { Color = theme.Accent, Thickness = 2, Transparency = 0.25, Parent = knob })

        local function setValue(v, fire, animate)
            v = round(math.clamp(v, min, max))
            value = v
            local alpha = math.clamp((max > min) and (v - min) / (max - min) or 0, 0, 1)
            local size = UDim2.new(alpha, KNOB * (1 - alpha), 1, 0)
            if animate == false then
                fill.Size = size
            else
                tween(fill, { Size = size })
            end
            valueLabel.Text = decimals > 0 and string.format("%." .. decimals .. "f", v) or tostring(v)
            if opts.Flag ~= nil then flags[opts.Flag] = v end
            if fire ~= false and opts.Callback then opts.Callback(v) end
        end

        -- Taller than the track so it is easy to grab.
        local hitbox = create("TextButton", {
            Name = "Hitbox",
            Position = UDim2.new(0, INSET - 8, 0, 36),
            Size = UDim2.new(1, -(INSET - 8) * 2, 0, 30),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Text = "",
            ZIndex = 5,
            Parent = row,
        })
        anim.rowHover(row, hoverFill, label)

        local dragging = false
        local function updateFromX(x)
            local edge = seat.AbsoluteSize.X / 2
            local alpha = (x - track.AbsolutePosition.X - edge) / (track.AbsoluteSize.X - edge * 2)
            setValue(min + math.clamp(alpha, 0, 1) * (max - min))
        end
        local function setHeld(held)
            if dragging == held then return end
            dragging = held
            anim.tween(knob, { Size = held and UDim2.new(1, 6, 1, 6) or UDim2.new(1, 0, 1, 0) }, "softBack")
            tween(halo, { Transparency = held and 0 or 0.25 })
            tween(valueLabel, {
                BackgroundColor3 = held and theme.Accent or theme.Button,
                TextColor3 = held and theme.OnAccent or theme.Text,
            })
        end

        hitbox.InputBegan:Connect(function(input)
            if isPress(input) then
                setHeld(true)
                updateFromX(input.Position.X)
            end
        end)
        bind(ctx.window.gui, UIS.InputChanged, function(input)
            if dragging and isMove(input) then
                updateFromX(input.Position.X)
            end
        end)
        bind(ctx.window.gui, UIS.InputEnded, function(input)
            if isPress(input) then
                setHeld(false)
            end
        end)

        local api = { instance = row }
        function api:Set(v) setValue(v) end
        register(opts, value, api)
        setValue(value, false, false)
        return api
    end

    --------------------------------------------------------------------------
    -- dropdown (single or multi select)
    --------------------------------------------------------------------------
    function C.dropdown(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme
        local options = opts.Options or {}
        local multi = opts.Multi or false
        local optHeight = 38

        -- selection state: multi = set of name->true, single = string
        local selected
        if multi then
            selected = {}
            if type(opts.Default) == "table" then
                for _, v in ipairs(opts.Default) do selected[v] = true end
            elseif opts.Default ~= nil then
                selected[opts.Default] = true
            end
        else
            selected = opts.Default
        end

        local container, head, header, holder = makeExpander(ctx, "Dropdown", opts.Text or "Dropdown")
        local valueLabel = create("TextLabel", {
            Name = "Value",
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -INSET - 22, 0, 0),
            Size = UDim2.new(0.45, -22, 1, 0),
            TextXAlignment = Enum.TextXAlignment.Right,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = "",
            FontFace = fonts.body,
            TextSize = 18,
            TextColor3 = theme.TextDim,
            Parent = head,
        })
        local setsign, sign = draw.sign(head, theme.TextDim, 11)
        sign.Position = UDim2.new(1, -INSET - 6, 0.5, 0)

        create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
        create("UIPadding", {
            PaddingLeft = UDim.new(0, 12),
            PaddingRight = UDim.new(0, 12),
            PaddingTop = UDim.new(0, 2),
            Parent = holder,
        })

        local function displayText()
            if multi then
                local names = {}
                for _, name in ipairs(options) do
                    if selected[name] then table.insert(names, name) end
                end
                return #names > 0 and table.concat(names, ", ") or "none"
            else
                return selected ~= nil and tostring(selected) or "none"
            end
        end

        local function currentValue()
            if multi then
                local list = {}
                for _, name in ipairs(options) do
                    if selected[name] then table.insert(list, name) end
                end
                return list
            else
                return selected
            end
        end

        local optionButtons = {}
        local orderedButtons = {}

        local open = false
        local function fullHeight()
            return #options * (optHeight + 4) + 8
        end
        local function setOpen(value)
            open = value
            anim.expand(holder, open, fullHeight())
            setsign(open)
            if open then anim.staggerRise(orderedButtons, 0.05) end
        end

        local function refreshHighlights()
            for name, b in pairs(optionButtons) do
                local on = (multi and selected[name] or (selected == name)) and true or false
                tween(b.face, {
                    BackgroundColor3 = on and theme.Accent or theme.Button,
                    BackgroundTransparency = on and 0.68 or 0.55,
                })
                b.set(on)
            end
            valueLabel.Text = displayText()
        end

        local function commit(fire)
            if opts.Flag ~= nil then flags[opts.Flag] = currentValue() end
            if fire ~= false and opts.Callback then opts.Callback(currentValue()) end
        end

        local function buildOptions()
            for _, b in pairs(optionButtons) do b.slot:Destroy() end
            optionButtons = {}
            orderedButtons = {}
            for i, name in ipairs(options) do
                local slot = create("Frame", {
                    Name = name,
                    Size = UDim2.new(1, 0, 0, optHeight),
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    LayoutOrder = i,
                    Parent = holder,
                })
                local ob = create("TextButton", {
                    Name = "Option",
                    Size = UDim2.new(1, 0, 1, 0),
                    BackgroundColor3 = theme.Button,
                    BackgroundTransparency = 0.55,
                    BorderSizePixel = 0,
                    AutoButtonColor = false,
                    Text = name,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    FontFace = fonts.body,
                    TextSize = 18,
                    TextColor3 = theme.Text,
                    Parent = slot,
                }, {
                    create("UICorner", { CornerRadius = UDim.new(0, 11) }),
                    create("UIPadding", { PaddingLeft = UDim.new(0, 14) }),
                })
                optionButtons[name] = { slot = slot, face = ob, set = draw.tick(ob, theme, multi) }
                table.insert(orderedButtons, ob)
                ob.MouseEnter:Connect(function()
                    tween(ob, { BackgroundTransparency = 0.25 })
                end)
                ob.MouseLeave:Connect(function()
                    local on = multi and selected[name] or (selected == name)
                    tween(ob, { BackgroundTransparency = on and 0.68 or 0.55 })
                end)
                ob.MouseButton1Click:Connect(function()
                    if multi then
                        selected[name] = not selected[name] or nil
                        refreshHighlights()
                        commit()
                    else
                        selected = name
                        refreshHighlights()
                        commit()
                        setOpen(false)
                    end
                end)
            end
            refreshHighlights()
        end

        header.MouseButton1Click:Connect(function()
            setOpen(not open)
        end)

        local api = { instance = container }
        function api:Set(value, fire)
            if multi then
                selected = {}
                if type(value) == "table" then
                    for _, v in ipairs(value) do selected[v] = true end
                elseif value ~= nil then
                    selected[value] = true
                end
            else
                selected = value
            end
            refreshHighlights()
            commit(fire)
        end
        function api.SetOptions(newOptions)
            options = newOptions or {}
            buildOptions()
            if open then tween(holder, { Size = UDim2.new(1, 0, 0, fullHeight()) }) end
        end

        buildOptions()
        register(opts, currentValue(), api)
        return api
    end

    --------------------------------------------------------------------------
    -- keybind
    --------------------------------------------------------------------------
    function C.keybind(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme
        local current = opts.Default
        local listening = false

        local row, fill = makeRow(ctx)
        local label = rowLabel(row, theme, opts.Text)

        -- "RightShift" reads better as "Right Shift".
        local function keyName()
            return current and (current.Name:gsub("(%l)(%u)", "%1 %2")) or "none"
        end

        -- Drawn like a keycap: a darker base with the cap sitting on it.
        local base = create("Frame", {
            Name = "Key",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -INSET, 0.5, 1),
            Size = UDim2.new(0, 0, 0, 31),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = theme.ButtonActive,
            BorderSizePixel = 0,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 9) }),
        })
        local cap = create("TextLabel", {
            Name = "Bind",
            Size = UDim2.new(0, 0, 0, 28),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = theme.Card,
            BorderSizePixel = 0,
            Text = keyName(),
            FontFace = fonts.bold,
            TextSize = 16,
            TextColor3 = theme.Text,
            Parent = base,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 9) }),
            create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
            create("UIStroke", {
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                Color = theme.Accent,
                Transparency = 0.6,
            }),
        })

        local btn = create("TextButton", {
            Name = "Button",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            Text = "",
            ZIndex = 5,
            Parent = row,
        })
        anim.rowHover(btn, fill, label)

        local function setKey(key)
            if type(key) == "string" then
                key = Enum.KeyCode[key]
            end
            current = key
            cap.Text = keyName()
            if opts.Flag ~= nil then flags[opts.Flag] = current end
        end

        local function setListening(value)
            listening = value
            tween(cap, { BackgroundColor3 = value and theme.Accent or theme.Card,
                TextColor3 = value and theme.OnAccent or theme.Text })
            tween(cap, { Position = UDim2.new(0, 0, 0, value and 2 or 0) })
            cap.Text = value and "press a key" or keyName()
        end

        local function tap()
            tween(cap, { Position = UDim2.new(0, 0, 0, 2) }, 0.12).Completed:Once(function()
                if not listening then tween(cap, { Position = UDim2.new(0, 0, 0, 0) }) end
            end)
        end

        btn.MouseButton1Click:Connect(function()
            setListening(not listening)
        end)

        -- Picking a key only binds it. The callback is for pressing it later, or
        -- rebinding something like "Toggle UI" would set it off straight away.
        bind(ctx.window.gui, UIS.InputBegan, function(input, gameProcessed)
            if listening and input.UserInputType == Enum.UserInputType.Keyboard then
                setKey(input.KeyCode)
                setListening(false)
            elseif not gameProcessed and not listening and current
                and input.KeyCode == current then
                tap()
                if opts.Callback then opts.Callback(current) end
            end
        end)

        local api = { instance = row }
        function api:Set(key) setKey(key) end
        register(opts, current, api)
        return api
    end

    --------------------------------------------------------------------------
    -- textbox
    --------------------------------------------------------------------------
    function C.textbox(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme

        local row, fill = makeRow(ctx, ROW + 4)
        local label = rowLabel(row, theme, opts.Text, ROW + 4)
        anim.rowHover(row, fill, label)

        local boxStroke = create("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = theme.Accent,
            Transparency = 0.65,
        })
        local box = create("TextBox", {
            Name = "Box",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -INSET, 0.5, 0),
            Size = UDim2.new(0.46, -INSET, 0, 34),
            BackgroundColor3 = theme.Card,
            BackgroundTransparency = 0.35,
            BorderSizePixel = 0,
            ClipsDescendants = true,
            Text = opts.Default or "",
            PlaceholderText = opts.Placeholder or "",
            PlaceholderColor3 = theme.TextDim:Lerp(theme.Card, 0.25),
            TextXAlignment = Enum.TextXAlignment.Left,
            FontFace = fonts.body,
            TextSize = 18,
            TextColor3 = theme.Text,
            ClearTextOnFocus = false,
            Parent = row,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 11) }),
            create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }),
            boxStroke,
        })

        local function setText(text, fire)
            box.Text = text or ""
            if opts.Flag ~= nil then flags[opts.Flag] = box.Text end
            if fire ~= false and opts.Callback then opts.Callback(box.Text) end
        end

        box.Focused:Connect(function()
            tween(box, { BackgroundTransparency = 0 })
            anim.focusGlow(boxStroke, true, theme)
        end)
        box.FocusLost:Connect(function()
            tween(box, { BackgroundTransparency = 0.35 })
            anim.focusGlow(boxStroke, false, theme)
            setText(box.Text)
        end)

        local api = { instance = row }
        function api:Set(text) setText(text, false) end
        api.Get = function() return box.Text end
        register(opts, box.Text, api)
        return api
    end

    --------------------------------------------------------------------------
    -- colorpicker (HSV: saturation/value plane + hue bar, expandable)
    --------------------------------------------------------------------------
    function C.colorpicker(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme
        local color = opts.Default or Color3.new(1, 1, 1)
        local h, s, v = color:ToHSV()

        local container, head, header, holder = makeExpander(ctx, "ColorPicker", opts.Text or "Color")
        local hex = create("TextLabel", {
            Name = "Hex",
            BackgroundTransparency = 1,
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.new(1, -INSET - 54, 0, 0),
            Size = UDim2.new(0.3, 0, 1, 0),
            TextXAlignment = Enum.TextXAlignment.Right,
            Text = "",
            FontFace = fonts.body,
            TextSize = 17,
            TextColor3 = theme.TextDim,
            Parent = head,
        })
        local swatch = create("Frame", {
            Name = "Swatch",
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -INSET, 0.5, 0),
            Size = UDim2.new(0, 44, 0, 26),
            BackgroundColor3 = color,
            BorderSizePixel = 0,
            Parent = head,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
            create("UIStroke", { Color = theme.Accent, Transparency = 0.45 }),
        })

        local OPEN = 186
        local pad = create("Frame", {
            Name = "Pad",
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(0, INSET, 0, 6),
            Size = UDim2.new(1, -INSET * 2, 0, OPEN - 20),
            Parent = holder,
        })

        local svBox = create("TextButton", {
            Name = "SV",
            Size = UDim2.new(1, 0, 1, -32),
            BackgroundColor3 = Color3.fromHSV(h, 1, 1),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "",
            Parent = pad,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 12) }),
        })
        -- saturation: white(left) -> transparent(right)
        create("Frame", {
            Name = "Saturation",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            Parent = svBox,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 12) }),
            create("UIGradient", { Transparency = NumberSequence.new(0, 1) }),
        })
        -- value: transparent(top) -> black(bottom)
        create("Frame", {
            Name = "Value",
            Size = UDim2.new(1, 0, 1, 0),
            BackgroundColor3 = Color3.new(0, 0, 0),
            BorderSizePixel = 0,
            ZIndex = 2,
            Parent = svBox,
        }, {
            create("UICorner", { CornerRadius = UDim.new(0, 12) }),
            create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }),
        })

        -- Both pickers use the same white ring, filled with what it points at.
        local function ring(parent)
            return create("Frame", {
                Name = "Dot",
                AnchorPoint = Vector2.new(0.5, 0.5),
                Size = UDim2.new(0, 16, 0, 16),
                BorderSizePixel = 0,
                ZIndex = 5,
                Parent = parent,
            }, {
                create("UICorner", { CornerRadius = ROUND }),
                create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 3 }),
            })
        end
        local svDot = ring(svBox)

        local hues = {}
        for i = 0, 6 do
            table.insert(hues, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 0.75, 1)))
        end
        local hueBar = create("TextButton", {
            Name = "Hue",
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 0, 1, -2),
            Size = UDim2.new(1, 0, 0, 14),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BorderSizePixel = 0,
            AutoButtonColor = false,
            Text = "",
            Parent = pad,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
            create("UIGradient", { Color = ColorSequence.new(hues) }),
        })
        local hueDot = ring(hueBar)

        local function applyVisual()
            color = Color3.fromHSV(h, s, v)
            svBox.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            tween(swatch, { BackgroundColor3 = color }, 0.3)
            hex.Text = "#" .. color:ToHex()
            svDot.BackgroundColor3 = color
            hueDot.BackgroundColor3 = Color3.fromHSV(h, 0.75, 1)
            svDot.Position = UDim2.new(s, 0, 1 - v, 0)
            hueDot.Position = UDim2.new(h, 8 - 16 * h, 0.5, 0)
        end

        local function commit(fire)
            applyVisual()
            if opts.Flag ~= nil then flags[opts.Flag] = color end
            if fire ~= false and opts.Callback then opts.Callback(color) end
        end

        -- SV plane input
        local svDragging = false
        local function updateSV(pos)
            local rx = (pos.X - svBox.AbsolutePosition.X) / svBox.AbsoluteSize.X
            local ry = (pos.Y - svBox.AbsolutePosition.Y) / svBox.AbsoluteSize.Y
            s = math.clamp(rx, 0, 1)
            v = 1 - math.clamp(ry, 0, 1)
            commit()
        end
        svBox.InputBegan:Connect(function(input)
            if isPress(input) then
                svDragging = true
                updateSV(input.Position)
            end
        end)

        -- Hue bar input
        local hueDragging = false
        local function updateHue(pos)
            local rx = (pos.X - hueBar.AbsolutePosition.X) / hueBar.AbsoluteSize.X
            h = math.clamp(rx, 0, 1)
            commit()
        end
        hueBar.InputBegan:Connect(function(input)
            if isPress(input) then
                hueDragging = true
                updateHue(input.Position)
            end
        end)

        bind(ctx.window.gui, UIS.InputChanged, function(input)
            if isMove(input) then
                if svDragging then updateSV(input.Position) end
                if hueDragging then updateHue(input.Position) end
            end
        end)
        bind(ctx.window.gui, UIS.InputEnded, function(input)
            if isPress(input) then
                svDragging = false
                hueDragging = false
            end
        end)

        local open = false
        header.MouseButton1Click:Connect(function()
            open = not open
            anim.expand(holder, open, OPEN)
            anim.pop(swatch, 0.12)
        end)

        local api = { instance = container }
        function api:Set(c)
            if typeof(c) == "Color3" then
                color = c
                h, s, v = c:ToHSV()
                commit()
            end
        end
        register(opts, color, api)
        applyVisual()
        return api
    end

    --------------------------------------------------------------------------
    -- label
    --------------------------------------------------------------------------
    function C.label(ctx, opts)
        local theme = ctx.theme
        local text = type(opts) == "table" and (opts.Text or "") or tostring(opts)
        local lbl = create("TextLabel", {
            Name = "Label",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Text = text,
            FontFace = fonts.body,
            TextSize = 18,
            TextColor3 = theme.TextDim,
            Parent = cardOf(ctx),
        }, {
            create("UIPadding", {
                PaddingLeft = UDim.new(0, INSET),
                PaddingRight = UDim.new(0, INSET),
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 10),
            }),
        })
        local api = { instance = lbl }
        function api:Set(t) lbl.Text = t end
        return api
    end

    --------------------------------------------------------------------------
    -- section (starts a new titled card, everything after it goes inside)
    --------------------------------------------------------------------------
    function C.section(ctx, opts)
        local text = type(opts) == "table" and (opts.Text or "") or tostring(opts)
        local block, inner = group(ctx, text)
        ctx.inner = inner
        ctx.card = nil
        return { instance = block }
    end

    --------------------------------------------------------------------------
    -- divider
    --------------------------------------------------------------------------
    function C.divider(ctx)
        local theme = ctx.theme
        local holder = create("Frame", {
            Name = "Divider",
            Size = UDim2.new(1, 0, 0, 13),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = cardOf(ctx),
        })
        create("Frame", {
            Name = "Line",
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, 0),
            Size = UDim2.new(1, -INSET * 2, 0, 2),
            BackgroundColor3 = theme.Divider,
            BackgroundTransparency = 0.3,
            BorderSizePixel = 0,
            Parent = holder,
        }, {
            create("UICorner", { CornerRadius = ROUND }),
        })
        return { instance = holder }
    end

    --------------------------------------------------------------------------
    -- paragraph
    --------------------------------------------------------------------------
    function C.paragraph(ctx, opts)
        opts = opts or {}
        local theme = ctx.theme

        local row = create("Frame", {
            Name = "Paragraph",
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Parent = cardOf(ctx),
        }, {
            create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
            create("UIPadding", {
                PaddingTop = UDim.new(0, 10),
                PaddingBottom = UDim.new(0, 12),
                PaddingLeft = UDim.new(0, INSET),
                PaddingRight = UDim.new(0, INSET),
            }),
        })

        create("TextLabel", {
            Name = "Title",
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 26),
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = opts.Title or "",
            FontFace = fonts.bold,
            TextSize = 20,
            TextColor3 = theme.Text,
            LayoutOrder = 0,
            Parent = row,
        })
        local bodyLbl = create("TextLabel", {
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
            Parent = row,
        })

        local api = { instance = row }
        function api:Set(t) bodyLbl.Text = t end
        return api
    end

    shared.components = C
end

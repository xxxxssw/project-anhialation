--[[
    Anihilation Menu - Dropdown Component
    Animated dropdown with search and multi-select support
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Styles = require(script.Parent.Parent.Theme.Styles)
local Colors = require(script.Parent.Parent.Theme.Colors)

local Dropdown = {}
Dropdown.__index = Dropdown

function Dropdown.new(parent: GuiObject, config: { [string]: any })
    local self = setmetatable({}, Dropdown)
    
    self.Theme = config.Theme or Colors.Get("Dark")
    self.Name = config.Name or "Dropdown"
    self.Options = config.Options or {}
    self.Default = config.Default
    self.MultiSelect = config.MultiSelect or false
    self.Searchable = config.Searchable ~= false
    self.Callback = config.Callback or function() end
    self.Flag = config.Flag or ""
    
    self.Open = false
    self.Selected = self.MultiSelect and {} or nil
    self.HoverIndex = 0
    self.Objects = {}
    self.Connections = {}
    self.OptionItems = {}
    
    self:Build(parent)
    self:SetValue(self.Default, true)
    
    return self
end

function Dropdown:Build(parent: GuiObject)
    local theme = self.Theme
    
    self.Frame = Instance.new("Frame")
    self.Frame.Name = "Dropdown_" .. self.Name
    self.Frame.Size = UDim2.new(1, 0, 0, 58)
    self.Frame.BackgroundTransparency = 1
    self.Frame.BorderSizePixel = 0
    self.Frame.ClipsDescendants = false
    self.Frame.ZIndex = Styles.ZIndex.Content
    self.Frame.Parent = parent
    
    -- Name label
    self.NameLabel = Instance.new("TextLabel")
    self.NameLabel.Name = "Name"
    self.NameLabel.Size = UDim2.new(1, 0, 0, 18)
    self.NameLabel.Position = UDim2.new(0, 0, 0, 0)
    self.NameLabel.BackgroundTransparency = 1
    self.NameLabel.Text = self.Name
    self.NameLabel.TextColor3 = theme.Foreground
    self.NameLabel.Font = theme.Font
    self.NameLabel.TextSize = Styles.FontSize.Normal
    self.NameLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.NameLabel.Parent = self.Frame
    
    -- Main button (shows selected value)
    self.Button = Instance.new("TextButton")
    self.Button.Name = "Button"
    self.Button.Size = UDim2.new(1, 0, 0, 34)
    self.Button.Position = UDim2.new(0, 0, 0, 22)
    self.Button.BackgroundColor3 = theme.BackgroundTertiary
    self.Button.BackgroundTransparency = Styles.Transparency.Light
    self.Button.Text = ""
    self.Button.AutoButtonColor = false
    self.Button.Parent = self.Frame
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    btnCorner.Parent = self.Button
    
    local btnStroke = Instance.new("UIStroke")
    btnStroke.Color = theme.Border
    btnStroke.Transparency = 0.6
    btnStroke.Thickness = 1
    btnStroke.Parent = self.Button
    
    -- Selected text
    self.SelectedLabel = Instance.new("TextLabel")
    self.SelectedLabel.Name = "Selected"
    self.SelectedLabel.Size = UDim2.new(1, -40, 1, 0)
    self.SelectedLabel.Position = UDim2.new(0, 12, 0, 0)
    self.SelectedLabel.BackgroundTransparency = 1
    self.SelectedLabel.Text = "Select..."
    self.SelectedLabel.TextColor3 = theme.ForegroundMuted
    self.SelectedLabel.Font = theme.Font
    self.SelectedLabel.TextSize = Styles.FontSize.Normal
    self.SelectedLabel.TextXAlignment = Enum.TextXAlignment.Left
    self.SelectedLabel.TextTruncate = Enum.TextTruncate.AtEnd
    self.SelectedLabel.Parent = self.Button
    
    -- Arrow icon
    self.Arrow = Instance.new("TextLabel")
    self.Arrow.Name = "Arrow"
    self.Arrow.Size = UDim2.new(0, 24, 0, 24)
    self.Arrow.Position = UDim2.new(1, -28, 0.5, -12)
    self.Arrow.BackgroundTransparency = 1
    self.Arrow.Text = "V"
    self.Arrow.TextColor3 = theme.ForegroundMuted
    self.Arrow.Font = theme.FontBold
    self.Arrow.TextSize = 12
    self.Arrow.Parent = self.Button
    
    -- Dropdown menu (scrollable list)
    self.Menu = Instance.new("Frame")
    self.Menu.Name = "Menu"
    self.Menu.Size = UDim2.new(1, 0, 0, 0)
    self.Menu.Position = UDim2.new(0, 0, 0, 58)
    self.Menu.BackgroundColor3 = theme.BackgroundSecondary
    self.Menu.BackgroundTransparency = 0
    self.Menu.BorderSizePixel = 0
    self.Menu.ClipsDescendants = true
    self.Menu.Visible = false
    self.Menu.ZIndex = Styles.ZIndex.Dropdown
    self.Menu.Parent = self.Frame
    
    local menuCorner = Instance.new("UICorner")
    menuCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Small)
    menuCorner.Parent = self.Menu
    
    local menuStroke = Instance.new("UIStroke")
    menuStroke.Color = theme.Border
    menuStroke.Transparency = 0.5
    menuStroke.Thickness = 1
    menuStroke.Parent = self.Menu
    
    -- Search box (optional)
    if self.Searchable then
        self.SearchBox = Instance.new("TextBox")
        self.SearchBox.Name = "Search"
        self.SearchBox.Size = UDim2.new(1, -16, 0, 28)
        self.SearchBox.Position = UDim2.new(0, 8, 0, 6)
        self.SearchBox.BackgroundColor3 = theme.BackgroundTertiary
        self.SearchBox.BackgroundTransparency = Styles.Transparency.Light
        self.SearchBox.Text = ""
        self.SearchBox.PlaceholderText = "Search..."
        self.SearchBox.TextColor3 = theme.Foreground
        self.SearchBox.PlaceholderColor3 = theme.ForegroundMuted
        self.SearchBox.Font = theme.Font
        self.SearchBox.TextSize = Styles.FontSize.Small
        self.SearchBox.ClearTextOnFocus = false
        self.SearchBox.ZIndex = Styles.ZIndex.Dropdown + 1
        self.SearchBox.Parent = self.Menu
        
        local searchCorner = Instance.new("UICorner")
        searchCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
        searchCorner.Parent = self.SearchBox
        
        self.SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
            self:FilterOptions(self.SearchBox.Text)
        end)
    end
    
    -- Options list
    self.OptionsFrame = Instance.new("ScrollingFrame")
    self.OptionsFrame.Name = "Options"
    self.OptionsFrame.Size = UDim2.new(1, -8, 1, self.Searchable and -40 or -8)
    self.OptionsFrame.Position = UDim2.new(0, 4, 0, self.Searchable and 38 or 4)
    self.OptionsFrame.BackgroundTransparency = 1
    self.OptionsFrame.BorderSizePixel = 0
    self.OptionsFrame.ScrollBarThickness = 4
    self.OptionsFrame.ScrollBarImageColor3 = theme.Accent
    self.OptionsFrame.ScrollBarImageTransparency = 0.5
    self.OptionsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
    self.OptionsFrame.ZIndex = Styles.ZIndex.Dropdown + 1
    self.OptionsFrame.Parent = self.Menu
    
    local listLayout = Instance.new("UIListLayout")
    listLayout.SortOrder = Enum.SortOrder.LayoutOrder
    listLayout.Padding = UDim.new(0, 2)
    listLayout.Parent = self.OptionsFrame
    
    -- Events
    self.Button.MouseEnter:Connect(function()
        if not self.Open then
            TweenService:Create(self.Button, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = 0,
            }):Play()
            TweenService:Create(btnStroke, Styles.TweenInfo("Fast"), {
                Color = theme.Accent,
                Transparency = 0.4,
            }):Play()
        end
    end)
    
    self.Button.MouseLeave:Connect(function()
        if not self.Open then
            TweenService:Create(self.Button, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = Styles.Transparency.Light,
            }):Play()
            TweenService:Create(btnStroke, Styles.TweenInfo("Fast"), {
                Color = theme.Border,
                Transparency = 0.6,
            }):Play()
        end
    end)
    
    self.Button.MouseButton1Click:Connect(function()
        self:Toggle()
    end)
    
    self:BuildOptions()
end

function Dropdown:BuildOptions(filter: string?)
    local theme = self.Theme
    
    -- Clear existing
    for _, item in ipairs(self.OptionItems) do
        if item.Frame then item.Frame:Destroy() end
    end
    self.OptionItems = {}
    
    local yOffset = 0
    for i, option in ipairs(self.Options) do
        if filter and filter ~= "" then
            if not string.find(string.lower(tostring(option)), string.lower(filter)) then
                continue
            end
        end
        
        local optBtn = Instance.new("TextButton")
        optBtn.Name = "Option_" .. tostring(option)
        optBtn.Size = UDim2.new(1, -4, 0, 28)
        optBtn.Position = UDim2.new(0, 2, 0, yOffset)
        optBtn.BackgroundColor3 = theme.BackgroundTertiary
        optBtn.BackgroundTransparency = 1
        optBtn.Text = ""
        optBtn.AutoButtonColor = false
        optBtn.ZIndex = Styles.ZIndex.Dropdown + 2
        optBtn.Parent = self.OptionsFrame
        
        local optCorner = Instance.new("UICorner")
        optCorner.CornerRadius = UDim.new(0, Styles.CornerRadius.Tiny)
        optCorner.Parent = optBtn
        
        local optText = Instance.new("TextLabel")
        optText.Name = "Label"
        optText.Size = UDim2.new(1, -30, 1, 0)
        optText.Position = UDim2.new(0, 10, 0, 0)
        optText.BackgroundTransparency = 1
        optText.Text = tostring(option)
        optText.TextColor3 = theme.Foreground
        optText.Font = theme.Font
        optText.TextSize = Styles.FontSize.Small
        optText.TextXAlignment = Enum.TextXAlignment.Left
        optText.ZIndex = Styles.ZIndex.Dropdown + 3
        optText.Parent = optBtn
        
        -- Checkmark for selected
        local checkmark = Instance.new("TextLabel")
        checkmark.Name = "Checkmark"
        checkmark.Size = UDim2.new(0, 20, 0, 20)
        checkmark.Position = UDim2.new(1, -24, 0.5, -10)
        checkmark.BackgroundTransparency = 1
        checkmark.Text = "Y"
        checkmark.TextColor3 = theme.Accent
        checkmark.Font = theme.FontBold
        checkmark.TextSize = 14
        checkmark.Visible = false
        checkmark.ZIndex = Styles.ZIndex.Dropdown + 3
        checkmark.Parent = optBtn
        
        table.insert(self.OptionItems, {
            Frame = optBtn,
            Text = optText,
            Checkmark = checkmark,
            Value = option,
        })
        
        optBtn.MouseEnter:Connect(function()
            TweenService:Create(optBtn, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = Styles.Transparency.Medium,
            }):Play()
        end)
        
        optBtn.MouseLeave:Connect(function()
            TweenService:Create(optBtn, Styles.TweenInfo("Fast"), {
                BackgroundTransparency = 1,
            }):Play()
        end)
        
        optBtn.MouseButton1Click:Connect(function()
            self:SelectOption(option)
        end)
        
        yOffset += 30
    end
    
    self.OptionsFrame.CanvasSize = UDim2.new(0, 0, 0, yOffset)
end

function Dropdown:FilterOptions(text: string)
    self:BuildOptions(text)
    self:UpdateSelectionVisuals()
end

function Dropdown:Toggle()
    self.Open = not self.Open
    
    if self.Open then
        self.Menu.Visible = true
        local count = math.min(#self.Options, 6)
        local menuHeight = count * 30 + (self.Searchable and 42 or 10)
        TweenService:Create(self.Menu, Styles.TweenInfo("Normal", "Smooth"), {
            Size = UDim2.new(1, 0, 0, menuHeight),
        }):Play()
        TweenService:Create(self.Arrow, Styles.TweenInfo("Normal"), {
            Rotation = 180,
        }):Play()
    else
        TweenService:Create(self.Menu, Styles.TweenInfo("Normal", "Smooth"), {
            Size = UDim2.new(1, 0, 0, 0),
        }):Play()
        TweenService:Create(self.Arrow, Styles.TweenInfo("Normal"), {
            Rotation = 0,
        }):Play()
        task.delay(0.25, function()
            if not self.Open then
                self.Menu.Visible = false
            end
        end)
    end
end

function Dropdown:SelectOption(option: any)
    if self.MultiSelect then
        if typeof(self.Selected) ~= "table" then
            self.Selected = {}
        end
        local found = false
        for i, v in ipairs(self.Selected) do
            if v == option then
                table.remove(self.Selected, i)
                found = true
                break
            end
        end
        if not found then
            table.insert(self.Selected, option)
        end
    else
        self.Selected = option
        self:Toggle()
    end
    
    self:UpdateSelectionVisuals()
    self:UpdateDisplay()
    self.Callback(self.Selected)
end

function Dropdown:UpdateSelectionVisuals()
    for _, item in ipairs(self.OptionItems) do
        local isSelected = false
        if self.MultiSelect and typeof(self.Selected) == "table" then
            for _, sel in ipairs(self.Selected) do
                if sel == item.Value then
                    isSelected = true
                    break
                end
            end
        else
            isSelected = (self.Selected == item.Value)
        end
        
        item.Checkmark.Visible = isSelected
        item.Text.TextColor3 = isSelected and self.Theme.Accent or self.Theme.Foreground
    end
end

function Dropdown:UpdateDisplay()
    if self.MultiSelect and typeof(self.Selected) == "table" then
        if #self.Selected == 0 then
            self.SelectedLabel.Text = "Select..."
            self.SelectedLabel.TextColor3 = self.Theme.ForegroundMuted
        elseif #self.Selected == 1 then
            self.SelectedLabel.Text = tostring(self.Selected[1])
            self.SelectedLabel.TextColor3 = self.Theme.Foreground
        else
            self.SelectedLabel.Text = #self.Selected .. " selected"
            self.SelectedLabel.TextColor3 = self.Theme.Accent
        end
    else
        if self.Selected ~= nil then
            self.SelectedLabel.Text = tostring(self.Selected)
            self.SelectedLabel.TextColor3 = self.Theme.Foreground
        else
            self.SelectedLabel.Text = "Select..."
            self.SelectedLabel.TextColor3 = self.Theme.ForegroundMuted
        end
    end
end

function Dropdown:SetValue(value: any, silent: boolean?)
    self.Selected = value
    self:UpdateDisplay()
    self:UpdateSelectionVisuals()
    if not silent then
        self.Callback(value)
    end
end

function Dropdown:GetValue(): any
    return self.Selected
end

function Dropdown:Destroy()
    for _, conn in ipairs(self.Connections) do
        if conn then conn:Disconnect() end
    end
    self.Connections = {}
    
    if self.Frame then
        self.Frame:Destroy()
    end
end

return Dropdown

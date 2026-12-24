--// Neverlose-style UI: flat dark + blue accent, resizable, mobile friendly
--// Categories, tabs, sections, toggles and selectors. Nothing is wired to real features yet.
--// The window opens, closes and minimizes like a real OS window:
--//   Window:SetVisible(false, "dock")  minimize: shrinks and flies into the floating pill
--//   Window:SetVisible(false, "pop")   close: fades and shrinks in place
--//   Window:SetVisible(true, "dock")   restore: grows back out of the pill
--//   Window:SetVisible(true, "pop")    open: pops in from the middle (RightShift does this)
--// Free / Premium is picked in the Settings tab (and remembered):
--//   Free     uses KEY_SETTINGS.FreeKey on its own, no prompt
--//   Premium  uses a remembered premium key, or opens the key screen
--//   Window.Tier ("Free", "Premium", "Creator", "Owner"), Window.IsPremium, Window.IsOwner,
--//   and Window:OnTierChanged(fn) are there for locking premium-only features later.
--// Put this in a LocalScript (StarterPlayerScripts).

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local LocalPlayer = Players.LocalPlayer
local IS_TOUCH = UserInputService.TouchEnabled
local DEFAULT_SIZE = Vector2.new(560, 360)
local MIN_SIZE = Vector2.new(330, 240)
local MARGIN = 8
local TAB_H = IS_TOUCH and 42 or 36
local HUB_NAME = "BloxStrike"
local OPENER_H = IS_TOUCH and 42 or 38
local KEY_SETTINGS = {
Enabled = true,
DefaultMode = "Free",
FreeKey = "NeverLose-FREE",
CheckUrl = "",
Secret = "WQw2ac5MtLc111Ie4ccg6IODhVFfreos",
Days = 3,
LifetimeKeys = {
["NeverLose-FREE"] = "Free",
["Neverlose-ContentC"] = "Creator",
["Neverlose-owner"] = "Owner",
},
GetKeyLink = "https://beebit1.neocities.org",
Remember = true,
FileName = "NeverloseKey.json",
}
local UPDATE_SETTINGS = {
Enabled = true,
StatusUrl = "https://beebit1.neocities.org/status.json",
Status = "Functional",
Version = "1.0",
Date = "2026-12-22",
Notes = {
"BloxStrike pill and a cooler UI",
"Settings tab: Free / Premium",
"Key system with 3-day Premium keys",
},
}
local ANIM = {
Open = 0.4,
Close = 0.2,
Dock = 0.45,
Tab = 0.3,
Page = 0.28,
}
local Theme = {
Background = Color3.fromRGB(12, 14, 20),
Sidebar    = Color3.fromRGB(10, 13, 21),
Card       = Color3.fromRGB(17, 19, 27),
Pill       = Color3.fromRGB(19, 21, 29),
Active     = Color3.fromRGB(34, 37, 48),
Stroke     = Color3.fromRGB(30, 33, 45),
Divider    = Color3.fromRGB(27, 30, 40),
Accent     = Color3.fromRGB(66, 120, 255),
AccentSoft = Color3.fromRGB(122, 178, 240),
Danger     = Color3.fromRGB(214, 62, 62),
Status     = { Functional = Color3.fromRGB(80, 200, 120), Updating = Color3.fromRGB(255, 214, 51), Down = Color3.fromRGB(214, 62, 62) },
SwitchOff       = Color3.fromRGB(32, 35, 48),
SwitchOffHover  = Color3.fromRGB(40, 44, 59),
SwitchOffStroke = Color3.fromRGB(46, 50, 66),
Text       = Color3.fromRGB(228, 231, 240),
TextDim    = Color3.fromRGB(140, 146, 162),
TextMuted  = Color3.fromRGB(98, 104, 120),
Font       = Enum.Font.GothamMedium,
FontBold   = Enum.Font.GothamBold,
}
Theme.TierColors = {
Free    = Color3.fromRGB(122, 128, 146),
Premium = Theme.Accent,
Creator = Color3.fromRGB(176, 108, 255),
Owner   = Color3.fromRGB(255, 190, 70),
}
local function trim(s)
return (tostring(s):gsub("^%s+", ""):gsub("%s+$", ""))
end
local GUI_BASE = { Frame = 1, TextLabel = 1, TextButton = 1, TextBox = 1, ScrollingFrame = 1, CanvasGroup = 1, ImageLabel = 1, ImageButton = 1 }
local function new(class, props, parent)
local obj = Instance.new(class)
if GUI_BASE[class] then
obj.BorderSizePixel = 0
if not props.BackgroundColor3 then
obj.BackgroundTransparency = 1
end
end
for k, v in pairs(props) do
obj[k] = v
end
obj.Parent = parent
return obj
end
local function corner(parent, radius)
return new("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end
local function stroke(parent, color, transparency, thickness)
return new("UIStroke", {
Color = color or Theme.Stroke,
Transparency = transparency or 0,
Thickness = thickness or 1,
ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, parent)
end
local function padding(parent, l, t, r, b)
return new("UIPadding", {
PaddingLeft = UDim.new(0, l or 0),
PaddingTop = UDim.new(0, t or 0),
PaddingRight = UDim.new(0, r or 0),
PaddingBottom = UDim.new(0, b or 0),
}, parent)
end
local function textWidth(text, size, font)
local ok, width = pcall(function()
return game:GetService("TextService"):GetTextSize(text, size, font, Vector2.new(1000, 100)).X
end)
if ok and type(width) == "number" then
return width
end
return #text * size * 0.56
end
local function tween(obj, props, time)
TweenService:Create(obj, TweenInfo.new(time or 0.15, Enum.EasingStyle.Quad), props):Play()
end
local function ease(obj, props, time, style, direction, delay)
local t = TweenService:Create(
obj,
TweenInfo.new(time, style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out, 0, false, delay or 0),
props
)
t:Play()
return t
end
local function bindDrag(handle, onBegin, onDelta)
local dragging = false
local origin = Vector2.zero
handle.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1
or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
origin = Vector2.new(input.Position.X, input.Position.Y)
onBegin()
input.Changed:Connect(function()
if input.UserInputState == Enum.UserInputState.End then
dragging = false
end
end)
end
end)
UserInputService.InputChanged:Connect(function(input)
if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
or input.UserInputType == Enum.UserInputType.Touch) then
onDelta(Vector2.new(input.Position.X, input.Position.Y) - origin)
end
end)
end
local Library = {}
Library.__index = Library
function Library:CreateWindow(title, subtitle, startHidden)
local Window = setmetatable({
Tabs = {},
ActiveTab = nil,
Stacked = false,
Order = 0,
TabCursor = 0,
Flags = {},
Controls = {},
IntroItems = {},
Tier = "Free",
IsPremium = false,
IsOwner = false,
}, Library)
local gui = new("ScreenGui", {
Name = "NeverloseUI",
ResetOnSpawn = false,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))
Window.Gui = gui
local function viewport()
local size = gui.AbsoluteSize
if size.X < 1 or size.Y < 1 then
local cam = workspace.CurrentCamera
if cam and cam.ViewportSize.X > 1 then
return cam.ViewportSize - Vector2.new(0, 36)
end
return Vector2.new(1280, 684)
end
return size
end
local vp = viewport()
local startW = math.max(MIN_SIZE.X, math.min(DEFAULT_SIZE.X, vp.X - MARGIN * 2))
local startH = math.max(MIN_SIZE.Y, math.min(DEFAULT_SIZE.Y, vp.Y - MARGIN * 2))
local main = new("Frame", {
Name = "Main",
Size = UDim2.fromOffset(startW, startH),
Position = UDim2.fromOffset(math.floor((vp.X - startW) / 2), math.floor((vp.Y - startH) / 2)),
Active = true,
Visible = not startHidden,
}, gui)
Window.Main = main
local anim = new("Frame", {
Name = "Anim",
Size = UDim2.fromScale(1, 1),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
}, main)
local scale = new("UIScale", { Name = "AnimScale", Scale = 1 }, anim)
local SHADOW = 22
local shadow = new("CanvasGroup", {
Name = "Shadow",
Size = UDim2.new(1, SHADOW * 2, 1, SHADOW * 2),
Position = UDim2.fromOffset(-SHADOW, -SHADOW + 8),
ZIndex = 0,
}, anim)
for _, e in ipairs({ 2, 5, 9, 14, 20 }) do
local inset = SHADOW - e
local layer = new("Frame", {
Size = UDim2.new(1, -inset * 2, 1, -inset * 2),
Position = UDim2.fromOffset(inset, inset),
BackgroundColor3 = Color3.new(0, 0, 0),
BackgroundTransparency = 0.93,
}, shadow)
corner(layer, 14 + e)
end
local body = new("CanvasGroup", {
Name = "Body",
Size = UDim2.fromScale(1, 1),
BackgroundColor3 = Theme.Background,
}, anim)
corner(body, 14)
local border = new("Frame", {
Name = "Border",
Size = UDim2.fromScale(1, 1),
ZIndex = 20,
}, anim)
corner(border, 14)
local borderStroke = stroke(border, Theme.Stroke)
local edge = new("CanvasGroup", {
Name = "Edge",
Size = UDim2.new(1, -40, 0, 2),
Position = UDim2.fromOffset(20, 0),
ZIndex = 21,
}, anim)
new("Frame", {
Name = "EdgeBase",
Size = UDim2.fromScale(1, 1),
BackgroundColor3 = Theme.Accent,
BackgroundTransparency = 0.8,
}, edge)
local edgeSweep = new("Frame", {
Name = "EdgeSweep",
Size = UDim2.fromScale(1, 1),
BackgroundColor3 = Theme.AccentSoft,
}, edge)
local sweepGradient = new("UIGradient", {
Transparency = NumberSequence.new({
NumberSequenceKeypoint.new(0, 1),
NumberSequenceKeypoint.new(0.3, 1),
NumberSequenceKeypoint.new(0.5, 0),
NumberSequenceKeypoint.new(0.7, 1),
NumberSequenceKeypoint.new(1, 1),
}),
Offset = Vector2.new(-1, 0),
}, edgeSweep)
TweenService:Create(
sweepGradient,
TweenInfo.new(3.2, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1),
{ Offset = Vector2.new(1, 0) }
):Play()
local sidebar = new("Frame", {
Name = "Sidebar",
Size = UDim2.new(0, 164, 1, 0),
BackgroundColor3 = Theme.Sidebar,
}, body)
corner(sidebar, 14)
new("Frame", {
Size = UDim2.new(0, 14, 1, 0),
Position = UDim2.new(1, -14, 0, 0),
BackgroundColor3 = Theme.Sidebar,
}, sidebar)
new("Frame", {
Size = UDim2.new(0, 1, 1, 0),
Position = UDim2.new(1, -1, 0, 0),
BackgroundColor3 = Theme.Stroke,
}, sidebar)
local logoBlock = new("Frame", {
Name = "Logo",
Size = UDim2.new(1, 0, 0, 64),
Active = true,
}, sidebar)
local logoIcon = new("TextLabel", {
Size = UDim2.fromOffset(36, 36),
Position = UDim2.fromOffset(14, 14),
BackgroundColor3 = Color3.fromRGB(22, 25, 36),
Text = "NL",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 15,
}, logoBlock)
corner(logoIcon, 10)
stroke(logoIcon, Theme.Stroke)
local logoTitle = new("TextLabel", {
Size = UDim2.new(1, -66, 0, 18),
Position = UDim2.fromOffset(58, 14),
Text = title or "Neverlose",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 15,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, logoBlock)
local logoSub = new("TextLabel", {
Size = UDim2.new(1, -66, 0, 14),
Position = UDim2.fromOffset(58, 33),
Text = subtitle or "Roblox",
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 11,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, logoBlock)
local tabScroll = new("ScrollingFrame", {
Name = "TabList",
Size = UDim2.new(1, 0, 1, -112),
Position = UDim2.fromOffset(0, 64),
ScrollBarThickness = 0,
CanvasSize = UDim2.new(),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollingDirection = Enum.ScrollingDirection.Y,
}, sidebar)
local highlight = new("Frame", {
Name = "Highlight",
Size = UDim2.new(1, -16, 0, TAB_H),
Position = UDim2.fromOffset(8, 0),
BackgroundColor3 = Theme.Active,
Visible = false,
ZIndex = 0,
}, tabScroll)
corner(highlight, 8)
local highlightBar = new("Frame", {
Name = "Bar",
Size = UDim2.fromOffset(3, 16),
Position = UDim2.new(0, 0, 0.5, -8),
BackgroundColor3 = Theme.Accent,
}, highlight)
corner(highlightBar, 2)
local tabList = new("Frame", {
Name = "Tabs",
Size = UDim2.fromScale(1, 0),
AutomaticSize = Enum.AutomaticSize.Y,
}, tabScroll)
padding(tabList, 8, 0, 8, 4)
new("UIListLayout", {
Padding = UDim.new(0, 2),
SortOrder = Enum.SortOrder.LayoutOrder,
}, tabList)
Window.TabList = tabList
Window.Highlight = highlight
local footer = new("Frame", {
Name = "Footer",
Size = UDim2.new(1, 0, 0, 48),
Position = UDim2.new(0, 0, 1, -48),
}, sidebar)
new("Frame", {
Size = UDim2.new(1, -24, 0, 1),
Position = UDim2.fromOffset(12, 0),
BackgroundColor3 = Theme.Stroke,
}, footer)
local avatar = new("TextLabel", {
Size = UDim2.fromOffset(28, 28),
Position = UDim2.fromOffset(14, 10),
BackgroundColor3 = Theme.Active,
Text = string.upper(string.sub(LocalPlayer.Name, 1, 1)),
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 13,
}, footer)
corner(avatar, 14)
local avatarStroke = stroke(avatar, Theme.TierColors.Free, 0, 1.5)
local footerName = new("TextLabel", {
Size = UDim2.new(1, -62, 0, 16),
Position = UDim2.fromOffset(50, 8),
Text = LocalPlayer.Name,
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, footer)
local tierLabel = new("TextLabel", {
Name = "Tier",
Size = UDim2.new(1, -62, 0, 12),
Position = UDim2.fromOffset(50, 25),
Text = "FREE",
TextColor3 = Theme.TierColors.Free,
Font = Theme.FontBold,
TextSize = 10,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, footer)
local content = new("Frame", {
Name = "Content",
}, body)
local topbar = new("Frame", {
Name = "Topbar",
Size = UDim2.new(1, 0, 0, 52),
Active = true,
}, content)
local pillH = IS_TOUCH and 38 or 34
local pillY = math.floor((52 - pillH) / 2)
local leftPill = new("Frame", {
Name = "ConfigPill",
Size = UDim2.fromOffset(150, pillH),
Position = UDim2.fromOffset(12, pillY),
BackgroundColor3 = Theme.Pill,
}, topbar)
corner(leftPill, 10)
stroke(leftPill, Theme.Stroke)
local saveBtn = new("Frame", {
Size = UDim2.fromOffset(pillH - 8, pillH - 8),
Position = UDim2.fromOffset(4, 4),
BackgroundColor3 = Color3.fromRGB(27, 30, 41),
}, leftPill)
corner(saveBtn, 8)
local floppy = new("Frame", {
Size = UDim2.fromOffset(14, 14),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
BackgroundColor3 = Theme.Text,
}, saveBtn)
corner(floppy, 3)
new("Frame", {
Size = UDim2.fromOffset(8, 4),
Position = UDim2.fromOffset(3, 0),
BackgroundColor3 = Color3.fromRGB(27, 30, 41),
}, floppy)
new("Frame", {
Size = UDim2.fromOffset(8, 5),
Position = UDim2.fromOffset(3, 9),
BackgroundColor3 = Color3.fromRGB(27, 30, 41),
}, floppy)
local leftLabel = new("TextLabel", {
Size = UDim2.new(1, -(pillH + 30), 1, 0),
Position = UDim2.fromOffset(pillH + 6, 0),
Text = "Unnamed",
TextColor3 = Theme.Text,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, leftPill)
local leftArrow = new("TextLabel", {
Size = UDim2.fromOffset(12, pillH),
Position = UDim2.new(1, -22, 0, 0),
Text = "▼",
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 8,
}, leftPill)
local ctlSize = IS_TOUCH and 38 or 34
local ctlY = math.floor((52 - ctlSize) / 2)
local ctlGap = 6
local ctlW = ctlSize * 2 + ctlGap
local function addLine(parent, width, rotation)
local f = new("Frame", {
Size = UDim2.fromOffset(width, 2),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Rotation = rotation,
BackgroundColor3 = Theme.Text,
}, parent)
corner(f, 1)
return f
end
local function windowButton(name, fromRight, hoverBg, hoverGlyph, drawGlyph)
local btn = new("TextButton", {
Name = name,
Size = UDim2.fromOffset(ctlSize, ctlSize),
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -fromRight, 0, ctlY),
BackgroundColor3 = Theme.Pill,
Text = "",
AutoButtonColor = false,
}, topbar)
corner(btn, 10)
stroke(btn, Theme.Stroke)
local parts = drawGlyph(btn)
btn.MouseEnter:Connect(function()
tween(btn, { BackgroundColor3 = hoverBg })
for _, p in ipairs(parts) do
tween(p, { BackgroundColor3 = hoverGlyph })
end
end)
btn.MouseLeave:Connect(function()
tween(btn, { BackgroundColor3 = Theme.Pill })
for _, p in ipairs(parts) do
tween(p, { BackgroundColor3 = Theme.Text })
end
end)
return btn
end
local closeBtn = windowButton("Close", 12, Theme.Danger, Color3.new(1, 1, 1), function(b)
return { addLine(b, 14, 45), addLine(b, 14, -45) }
end)
local minBtn = windowButton("Minimize", 12 + ctlSize + ctlGap, Theme.Active, Theme.Text, function(b)
return { addLine(b, 12, 0) }
end)
local rightPill = new("Frame", {
Name = "ProfilePill",
Size = UDim2.fromOffset(92, pillH),
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -(12 + ctlW + 8), 0, pillY),
BackgroundColor3 = Theme.Pill,
}, topbar)
corner(rightPill, 10)
stroke(rightPill, Theme.Stroke)
new("TextLabel", {
Size = UDim2.new(1, -36, 1, 0),
Position = UDim2.fromOffset(12, 0),
Text = "Global",
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
}, rightPill)
new("TextLabel", {
Size = UDim2.fromOffset(12, pillH),
Position = UDim2.new(1, -22, 0, 0),
Text = "▼",
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 8,
}, rightPill)
Window.Pages = new("Frame", {
Name = "Pages",
Size = UDim2.new(1, 0, 1, -62),
Position = UDim2.fromOffset(0, 52),
}, content)
local gripSize = IS_TOUCH and 36 or 28
local grip = new("TextButton", {
Name = "ResizeGrip",
Size = UDim2.fromOffset(gripSize, gripSize),
AnchorPoint = Vector2.new(1, 1),
Position = UDim2.new(1, -2, 1, -2),
Text = "",
AutoButtonColor = false,
ZIndex = 10,
}, body)
for _, line in ipairs({ { 6, 8 }, { 10, 16 } }) do
local d, length = line[1], line[2]
local l = new("Frame", {
Size = UDim2.fromOffset(length, 2),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(1, -d, 1, -d),
Rotation = -45,
BackgroundColor3 = Theme.TextMuted,
ZIndex = 10,
}, grip)
corner(l, 1)
end
local ICON = 18
local TEXT_SIZE = IS_TOUCH and 15 or 14
local PAD_L, GAP, PAD_R = 14, 8, 18
local pillW = PAD_L + ICON + GAP + math.ceil(textWidth(HUB_NAME, TEXT_SIZE, Theme.Font)) + PAD_R
local opener = new("TextButton", {
Name = "Opener",
Size = UDim2.fromOffset(pillW, OPENER_H),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.new(0.5, 0, 0, 8 + OPENER_H / 2),
BackgroundColor3 = Theme.Sidebar,
Text = "",
AutoButtonColor = false,
Visible = false,
}, gui)
corner(opener, OPENER_H / 2)
local openerStroke = stroke(opener, Theme.Stroke, 0, 1.5)
local openerScale = new("UIScale", { Scale = 1 }, opener)
local crosshair = new("Frame", {
Name = "Crosshair",
Size = UDim2.fromOffset(ICON, ICON),
Position = UDim2.new(0, PAD_L, 0.5, -ICON / 2),
}, opener)
local ring = new("Frame", {
Name = "Ring",
Size = UDim2.fromOffset(ICON - 4, ICON - 4),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
}, crosshair)
corner(ring, (ICON - 4) / 2)
local ringStroke = stroke(ring, Theme.AccentSoft, 0, 2)
local ticks = {}
for _, t in ipairs({ { 8, 2, 2, 4 }, { 8, 12, 2, 4 }, { 2, 8, 4, 2 }, { 12, 8, 4, 2 } }) do
table.insert(ticks, new("Frame", {
Name = "Tick",
Position = UDim2.fromOffset(t[1], t[2]),
Size = UDim2.fromOffset(t[3], t[4]),
BackgroundColor3 = Theme.AccentSoft,
}, crosshair))
end
TweenService:Create(
crosshair,
TweenInfo.new(9, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, -1),
{ Rotation = 360 }
):Play()
local openerLabel = new("TextLabel", {
Name = "Label",
Size = UDim2.new(1, -(PAD_L + ICON + GAP + 10), 1, 0),
Position = UDim2.fromOffset(PAD_L + ICON + GAP, 0),
Text = HUB_NAME,
TextColor3 = Theme.Text,
Font = Theme.Font,
TextSize = TEXT_SIZE,
TextXAlignment = Enum.TextXAlignment.Left,
}, opener)
opener.MouseEnter:Connect(function()
tween(openerStroke, { Color = Theme.Accent }, 0.15)
end)
opener.MouseLeave:Connect(function()
tween(openerStroke, { Color = Theme.Stroke }, 0.15)
end)
local function layout()
local w = main.Size.X.Offset
local compact = w < 480
local sbW = compact and 122 or 164
local contentW = w - sbW
sidebar.Size = UDim2.new(0, sbW, 1, 0)
content.Position = UDim2.fromOffset(sbW, 0)
content.Size = UDim2.new(1, -sbW, 1, 0)
logoIcon.Position = compact and UDim2.new(0.5, -18, 0, 14) or UDim2.fromOffset(14, 14)
logoTitle.Visible = not compact
logoSub.Visible = not compact
avatar.Position = compact and UDim2.new(0.5, -14, 0, 10) or UDim2.fromOffset(14, 10)
footerName.Visible = not compact
tierLabel.Visible = not compact
local roomForRight = contentW >= 12 + 150 + 8 + 92 + 8 + ctlW + 12
rightPill.Visible = roomForRight
local leftW = roomForRight and 150 or math.min(150, contentW - 12 - ctlW - 8 - 12)
local iconOnly = leftW < 112
if iconOnly then
leftW = pillH + 8
end
leftPill.Size = UDim2.fromOffset(leftW, pillH)
leftLabel.Visible = not iconOnly
leftArrow.Visible = not iconOnly
Window.Stacked = contentW < 380
for _, tab in ipairs(Window.Tabs) do
tab:SetStacked(Window.Stacked)
end
end
main:GetPropertyChangedSignal("Size"):Connect(layout)
local function clampWindow()
local v = viewport()
local w = math.clamp(main.Size.X.Offset, MIN_SIZE.X, math.max(MIN_SIZE.X, v.X - MARGIN * 2))
local h = math.clamp(main.Size.Y.Offset, MIN_SIZE.Y, math.max(MIN_SIZE.Y, v.Y - MARGIN * 2))
local x = math.clamp(main.Position.X.Offset, MARGIN, math.max(MARGIN, v.X - w - MARGIN))
local y = math.clamp(main.Position.Y.Offset, MARGIN, math.max(MARGIN, v.Y - h - MARGIN))
main.Size = UDim2.fromOffset(w, h)
main.Position = UDim2.fromOffset(x, y)
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(clampWindow)
local moveStart
local function beginMove()
moveStart = main.Position
end
local function doMove(delta)
main.Position = UDim2.fromOffset(moveStart.X.Offset + delta.X, moveStart.Y.Offset + delta.Y)
clampWindow()
end
bindDrag(topbar, beginMove, doMove)
bindDrag(logoBlock, beginMove, doMove)
local resizeStart
bindDrag(grip, function()
resizeStart = Vector2.new(main.Size.X.Offset, main.Size.Y.Offset)
end, function(delta)
local v = viewport()
local maxW = math.max(MIN_SIZE.X, v.X - main.Position.X.Offset - MARGIN)
local maxH = math.max(MIN_SIZE.Y, v.Y - main.Position.Y.Offset - MARGIN)
main.Size = UDim2.fromOffset(
math.clamp(resizeStart.X + delta.X, MIN_SIZE.X, maxW),
math.clamp(resizeStart.Y + delta.Y, MIN_SIZE.Y, maxH)
)
end)
local REST = UDim2.fromScale(0.5, 0.5)
local activeTweens = {}
local animToken = 0
Window.Shown = not startHidden
local function play(obj, goal, time, style, direction, delay)
local t = ease(obj, goal, time, style, direction, delay)
table.insert(activeTweens, t)
return t
end
local openerToken = 0
local function setOpenerAlpha(alpha, time)
local function set(obj, prop)
if time then
tween(obj, { [prop] = alpha }, time)
else
obj[prop] = alpha
end
end
set(opener, "BackgroundTransparency")
set(openerStroke, "Transparency")
set(openerLabel, "TextTransparency")
set(ringStroke, "Transparency")
for _, tick in ipairs(ticks) do
set(tick, "BackgroundTransparency")
end
end
local function showOpener()
openerToken += 1
opener.Visible = true
openerStroke.Color = Theme.Stroke
setOpenerAlpha(1)
openerScale.Scale = 0.5
setOpenerAlpha(0, 0.2)
ease(openerScale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
end
local function hideOpener()
openerToken += 1
local token = openerToken
if not opener.Visible then
return
end
setOpenerAlpha(1, 0.15)
local t = ease(openerScale, { Scale = 0.6 }, 0.15)
t.Completed:Connect(function(playback)
if token == openerToken and playback == Enum.PlaybackState.Completed then
opener.Visible = false
end
end)
end
local function pulseOpener()
local up = ease(openerScale, { Scale = 1.16 }, 0.1)
up.Completed:Connect(function(playback)
if playback == Enum.PlaybackState.Completed then
ease(openerScale, { Scale = 1 }, 0.3, Enum.EasingStyle.Back)
end
end)
end
local function dockOffset()
local v = viewport()
local cx = main.Position.X.Offset + main.Size.X.Offset / 2
local cy = main.Position.Y.Offset + main.Size.Y.Offset / 2
return UDim2.new(0.5, v.X / 2 - cx, 0.5, (8 + OPENER_H / 2) - cy)
end
function Window:SetVisible(state, style)
if state == Window.Shown then
return
end
Window.Shown = state
animToken += 1
local token = animToken
for _, t in ipairs(activeTweens) do
t:Cancel()
end
table.clear(activeTweens)
if state then
local fromDock = style == "dock" and opener.Visible
if not main.Visible then
if fromDock then
anim.Position = dockOffset()
scale.Scale = 0.1
else
anim.Position = UDim2.new(0.5, 0, 0.5, 14)
scale.Scale = 0.92
end
body.GroupTransparency = 1
shadow.GroupTransparency = 1
borderStroke.Transparency = 1
borderStroke.Color = Theme.Accent
edge.GroupTransparency = 1
main.Visible = true
end
hideOpener()
if fromDock then
play(anim, { Position = REST }, ANIM.Dock, Enum.EasingStyle.Quint)
play(scale, { Scale = 1 }, ANIM.Dock, Enum.EasingStyle.Quint)
else
play(anim, { Position = REST }, ANIM.Open, Enum.EasingStyle.Quint)
play(scale, { Scale = 1 }, ANIM.Open, Enum.EasingStyle.Back)
end
play(body, { GroupTransparency = 0 }, 0.25)
play(shadow, { GroupTransparency = 0 }, 0.35)
play(borderStroke, { Transparency = 0 }, 0.25)
play(borderStroke, { Color = Theme.Stroke }, 0.9, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0.1)
play(edge, { GroupTransparency = 0 }, 0.4)
else
local toDock = style == "dock"
local last
if toDock then
showOpener()
local d = ANIM.Dock
local fade = math.min(0.2, d)
local wait = math.max(0, d - fade)
last = play(anim, { Position = dockOffset() }, d, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
play(scale, { Scale = 0.1 }, d, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
play(body, { GroupTransparency = 1 }, fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
play(shadow, { GroupTransparency = 1 }, fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
play(borderStroke, { Transparency = 1 }, fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
play(edge, { GroupTransparency = 1 }, fade, Enum.EasingStyle.Quad, Enum.EasingDirection.In, wait)
else
local d = ANIM.Close
last = play(anim, { Position = UDim2.new(0.5, 0, 0.5, 10) }, d, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
play(scale, { Scale = 0.92 }, d, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
play(body, { GroupTransparency = 1 }, d, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
play(shadow, { GroupTransparency = 1 }, d, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
play(borderStroke, { Transparency = 1 }, d, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
play(edge, { GroupTransparency = 1 }, d, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
end
last.Completed:Connect(function(playback)
if token == animToken and playback == Enum.PlaybackState.Completed then
main.Visible = false
if toDock then
pulseOpener()
else
showOpener()
end
end
end)
end
end
minBtn.Activated:Connect(function()
Window:SetVisible(false, "dock")
end)
closeBtn.Activated:Connect(function()
Window:SetVisible(false, "pop")
end)
opener.Activated:Connect(function()
Window:SetVisible(true, "dock")
end)
UserInputService.InputBegan:Connect(function(input, processed)
if not processed and not Window.Busy and input.KeyCode == Enum.KeyCode.RightShift then
Window:SetVisible(not Window.Shown, "pop")
end
end)
local tierListeners = {}
function Window:SetTier(tier, detail)
self.Tier = tier
self.IsPremium = tier ~= "Free"
self.IsOwner = tier == "Owner"
local color = Theme.TierColors[tier] or Theme.TextDim
tierLabel.Text = string.upper(tier) .. (detail and (" · " .. detail) or "")
tween(tierLabel, { TextColor3 = color }, 0.25)
tween(avatarStroke, { Color = color }, 0.25)
for _, fn in ipairs(table.clone(tierListeners)) do
task.spawn(fn, tier, self.IsPremium)
end
end
function Window:OnTierChanged(fn)
table.insert(tierListeners, fn)
return function()
local i = table.find(tierListeners, fn)
if i then
table.remove(tierListeners, i)
end
end
end
function Window:PlayIntro()
for i, item in ipairs(self.IntroItems) do
local delay = 0.1 + (i - 1) * 0.045
if item.Group then
item.Group.GroupTransparency = 1
item.Group.Position = UDim2.fromOffset(-14, 0)
ease(item.Group, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, delay)
else
item.Label.TextTransparency = 1
ease(item.Label, { TextTransparency = 0 }, 0.45, Enum.EasingStyle.Quint, Enum.EasingDirection.Out, delay)
end
end
end
clampWindow()
layout()
return Window
end
function Library:AddCategory(name)
self.Order += 1
self.TabCursor += 30 + 2
local label = new("TextLabel", {
Name = name,
Size = UDim2.new(1, 0, 0, 30),
Text = string.upper(name),
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 11,
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Bottom,
LayoutOrder = self.Order,
}, self.TabList)
padding(label, 8, 0, 0, 5)
table.insert(self.IntroItems, { Label = label })
return label
end
function Library:AddTab(name, icon)
local Tab = { Name = name, Window = self, Y = self.TabCursor }
self.Order += 1
self.TabCursor += TAB_H + 2
local button = new("TextButton", {
Name = name,
Size = UDim2.new(1, 0, 0, TAB_H),
BackgroundColor3 = Theme.Active,
BackgroundTransparency = 1,
Text = "",
AutoButtonColor = false,
LayoutOrder = self.Order,
}, self.TabList)
corner(button, 8)
local inner = new("CanvasGroup", {
Name = "Inner",
Size = UDim2.fromScale(1, 1),
}, button)
table.insert(self.IntroItems, { Group = inner })
local iconHolder = new("Frame", {
Size = UDim2.fromOffset(18, 18),
Position = UDim2.new(0, 12, 0.5, -9),
}, inner)
local setIconColor
if type(icon) == "string" and icon ~= "" then
local img = new("ImageLabel", {
Size = UDim2.fromScale(1, 1),
Image = icon,
ImageColor3 = Theme.TextDim,
}, iconHolder)
setIconColor = function(c)
tween(img, { ImageColor3 = c })
end
else
local ring = new("Frame", {
Size = UDim2.fromOffset(14, 14),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
}, iconHolder)
corner(ring, 7)
local ringStroke = stroke(ring, Theme.TextDim, 0, 2)
local dot = new("Frame", {
Size = UDim2.fromOffset(4, 4),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
BackgroundColor3 = Theme.TextDim,
}, ring)
corner(dot, 2)
setIconColor = function(c)
tween(ringStroke, { Color = c })
tween(dot, { BackgroundColor3 = c })
end
end
local label = new("TextLabel", {
Size = UDim2.new(1, -44, 1, 0),
Position = UDim2.fromOffset(38, 0),
Text = name,
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, inner)
local page = new("CanvasGroup", {
Name = name,
Size = UDim2.fromScale(1, 1),
Visible = false,
}, self.Pages)
local scroll = new("ScrollingFrame", {
Size = UDim2.fromScale(1, 1),
ScrollBarThickness = 3,
ScrollBarImageColor3 = Theme.Accent,
CanvasSize = UDim2.new(),
AutomaticCanvasSize = Enum.AutomaticSize.Y,
ScrollingDirection = Enum.ScrollingDirection.Y,
}, page)
padding(scroll, 12, 2, 12, 8)
local columns = new("Frame", {
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
}, scroll)
local columnsLayout = new("UIListLayout", {
FillDirection = Enum.FillDirection.Horizontal,
Padding = UDim.new(0, 12),
SortOrder = Enum.SortOrder.LayoutOrder,
VerticalAlignment = Enum.VerticalAlignment.Top,
}, columns)
local function makeColumn(order)
local col = new("Frame", {
Size = UDim2.new(0.5, -6, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = order,
}, columns)
new("UIListLayout", {
Padding = UDim.new(0, 14),
SortOrder = Enum.SortOrder.LayoutOrder,
}, col)
return col
end
Tab.Left = makeColumn(1)
Tab.Right = makeColumn(2)
Tab.Button, Tab.Label, Tab.Page = button, label, page
Tab.SetIconColor = setIconColor
function Tab:SetStacked(stacked)
columnsLayout.FillDirection = stacked and Enum.FillDirection.Vertical or Enum.FillDirection.Horizontal
local size = stacked and UDim2.new(1, 0, 0, 0) or UDim2.new(0.5, -6, 0, 0)
self.Left.Size = size
self.Right.Size = size
end
function Tab:AddSection(title, side)
local parent = (side == "Right") and self.Right or self.Left
local wrap = new("Frame", {
Name = title,
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
}, parent)
new("UIListLayout", {
Padding = UDim.new(0, 6),
SortOrder = Enum.SortOrder.LayoutOrder,
}, wrap)
local heading = new("TextLabel", {
Size = UDim2.new(1, 0, 0, 16),
Text = string.upper(title),
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 11,
TextXAlignment = Enum.TextXAlignment.Left,
LayoutOrder = 1,
}, wrap)
padding(heading, 4, 0, 0, 0)
local card = new("Frame", {
Name = "Card",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
BackgroundColor3 = Theme.Card,
LayoutOrder = 2,
}, wrap)
corner(card, 10)
stroke(card, Theme.Stroke)
new("UISizeConstraint", { MinSize = Vector2.new(0, 44) }, card)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, card)
local window = self.Window
local Section = { Frame = card, Rows = 0 }
local function register(control, options, default)
control.Default = default
if options.Flag then
window.Controls[options.Flag] = control
end
return control
end
function Section:AddRow(text, height)
self.Rows += 1
local row = new("Frame", {
Name = text,
Size = UDim2.new(1, 0, 0, height or (IS_TOUCH and 48 or 44)),
LayoutOrder = self.Rows,
}, card)
local hover = new("Frame", {
Name = "Hover",
Size = UDim2.new(1, -8, 1, -6),
Position = UDim2.fromOffset(4, 3),
BackgroundColor3 = Theme.Active,
BackgroundTransparency = 1,
}, row)
corner(hover, 8)
if self.Rows > 1 then
new("Frame", {
Size = UDim2.new(1, -24, 0, 1),
Position = UDim2.fromOffset(12, 0),
BackgroundColor3 = Theme.Divider,
}, row)
end
local rowLabel = new("TextLabel", {
Size = UDim2.new(1, -28, 1, 0),
Position = UDim2.fromOffset(14, 0),
Text = text,
TextColor3 = Theme.Text,
Font = Theme.Font,
TextSize = 14,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, row)
return {
Frame = row,
Label = rowLabel,
SetHover = function(on)
tween(hover, { BackgroundTransparency = on and 0.55 or 1 }, 0.15)
end,
}
end
function Section:AddToggle(text, options)
options = options or {}
local row = self:AddRow(text)
local SW = IS_TOUCH and 44 or 40
local SH = IS_TOUCH and 24 or 22
local PAD = 3
local KNOB = SH - PAD * 2
local RIGHT = 14
row.Label.Size = UDim2.new(1, -(14 + SW + RIGHT + 10), 1, 0)
local glow = new("Frame", {
Name = "Glow",
Size = UDim2.fromOffset(SW + 8, SH + 8),
AnchorPoint = Vector2.new(1, 0.5),
Position = UDim2.new(1, -(RIGHT - 4), 0.5, 0),
BackgroundColor3 = Theme.Accent,
BackgroundTransparency = 1,
}, row.Frame)
corner(glow, (SH + 8) / 2)
local track = new("Frame", {
Name = "Switch",
Size = UDim2.fromOffset(SW, SH),
AnchorPoint = Vector2.new(1, 0.5),
Position = UDim2.new(1, -RIGHT, 0.5, 0),
BackgroundColor3 = Theme.SwitchOff,
}, row.Frame)
corner(track, SH / 2)
local trackStroke = stroke(track, Theme.SwitchOffStroke)
local knob = new("Frame", {
Name = "Knob",
Size = UDim2.fromOffset(KNOB, KNOB),
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.new(0, PAD, 0.5, 0),
BackgroundColor3 = Theme.TextDim,
}, track)
corner(knob, KNOB / 2)
local hit = new("TextButton", {
Name = "Hit",
Size = UDim2.fromScale(1, 1),
Text = "",
AutoButtonColor = false,
ZIndex = 2,
}, row.Frame)
local Toggle = {
Value = options.Default and true or false,
Flag = options.Flag,
Frame = row.Frame,
Label = row.Label,
}
local listeners = {}
local hovered = false
if options.Callback then
table.insert(listeners, options.Callback)
end
local function apply(animate)
local on = Toggle.Value
local trackColor = on and Theme.Accent or (hovered and Theme.SwitchOffHover or Theme.SwitchOff)
local strokeColor = on and Theme.Accent or Theme.SwitchOffStroke
local knobColor = on and Color3.new(1, 1, 1) or Theme.TextDim
local knobPos = UDim2.new(0, on and (SW - KNOB - PAD) or PAD, 0.5, 0)
local glowAlpha = on and 0.82 or 1
if animate then
tween(track, { BackgroundColor3 = trackColor }, 0.2)
tween(trackStroke, { Color = strokeColor }, 0.2)
tween(knob, { BackgroundColor3 = knobColor, Position = knobPos }, 0.2)
tween(glow, { BackgroundTransparency = glowAlpha }, 0.25)
else
track.BackgroundColor3 = trackColor
trackStroke.Color = strokeColor
knob.BackgroundColor3 = knobColor
knob.Position = knobPos
glow.BackgroundTransparency = glowAlpha
end
end
function Toggle:Set(state, silent)
state = state and true or false
if state == self.Value then
return
end
self.Value = state
apply(true)
if self.Flag then
window.Flags[self.Flag] = state
end
if not silent then
for _, fn in ipairs(table.clone(listeners)) do
task.spawn(fn, state)
end
end
end
function Toggle:Get()
return self.Value
end
function Toggle:OnChanged(fn)
table.insert(listeners, fn)
return function()
local i = table.find(listeners, fn)
if i then
table.remove(listeners, i)
end
end
end
if Toggle.Flag then
window.Flags[Toggle.Flag] = Toggle.Value
end
apply(false)
hit.Activated:Connect(function()
Toggle:Set(not Toggle.Value)
end)
hit.MouseEnter:Connect(function()
hovered = true
row.SetHover(true)
if not Toggle.Value then
apply(true)
end
end)
hit.MouseLeave:Connect(function()
hovered = false
row.SetHover(false)
if not Toggle.Value then
apply(true)
end
end)
return register(Toggle, options, options.Default and true or false)
end
function Section:AddSelector(text, options)
options = options or {}
local names = options.Options or {}
local count = math.max(1, #names)
local H = IS_TOUCH and 34 or 30
local row = self:AddRow(text, IS_TOUCH and 92 or 84)
row.Label.Size = UDim2.new(1, -28, 0, 20)
row.Label.Position = UDim2.fromOffset(14, 12)
local track = new("Frame", {
Name = "Selector",
Size = UDim2.new(1, -28, 0, H),
Position = UDim2.new(0, 14, 1, -(H + 12)),
BackgroundColor3 = Theme.SwitchOff,
}, row.Frame)
corner(track, H / 2)
stroke(track, Theme.SwitchOffStroke)
local PAD = 3
local inner = new("Frame", {
Size = UDim2.new(1, -PAD * 2, 1, -PAD * 2),
Position = UDim2.fromOffset(PAD, PAD),
}, track)
local thumb = new("Frame", {
Name = "Thumb",
Size = UDim2.fromScale(1 / count, 1),
BackgroundColor3 = Theme.Accent,
}, inner)
corner(thumb, (H - PAD * 2) / 2)
local buttons = {}
for i, name in ipairs(names) do
buttons[i] = new("TextButton", {
Name = name,
Size = UDim2.fromScale(1 / count, 1),
Position = UDim2.fromScale((i - 1) / count, 0),
Text = name,
TextColor3 = Theme.TextDim,
Font = Theme.FontBold,
TextSize = 13,
AutoButtonColor = false,
ZIndex = 2,
}, inner)
end
local Selector = { Value = nil, Flag = options.Flag, Frame = row.Frame, Label = row.Label, Options = names }
local listeners = {}
local busy = false
if options.Callback then
table.insert(listeners, options.Callback)
end
local function apply(option, animate)
local index = table.find(names, option) or 1
Selector.Value = names[index]
local position = UDim2.fromScale((index - 1) / count, 0)
if animate then
ease(thumb, { Position = position }, 0.28, Enum.EasingStyle.Quart)
else
thumb.Position = position
end
for j, button in ipairs(buttons) do
local color = (j == index) and Color3.new(1, 1, 1) or Theme.TextDim
if animate then
tween(button, { TextColor3 = color }, 0.2)
else
button.TextColor3 = color
end
end
if Selector.Flag then
window.Flags[Selector.Flag] = Selector.Value
end
end
local function run(option, previous)
busy = true
local rejected = false
for _, fn in ipairs(table.clone(listeners)) do
local ok, result = pcall(fn, option)
if not ok then
warn(result)
elseif result == false then
rejected = true
end
end
busy = false
if rejected then
apply(previous, true)
end
end
function Selector:Set(option, silent)
if not table.find(names, option) or option == self.Value then
return
end
local previous = self.Value
apply(option, true)
if not silent then
task.spawn(run, option, previous)
end
end
function Selector:Get()
return self.Value
end
function Selector:OnChanged(fn)
table.insert(listeners, fn)
return function()
local i = table.find(listeners, fn)
if i then
table.remove(listeners, i)
end
end
end
apply(options.Default or names[1], false)
for i, button in ipairs(buttons) do
button.Activated:Connect(function()
if busy then
return
end
Selector:Set(names[i])
end)
button.MouseEnter:Connect(function()
if names[i] ~= Selector.Value then
tween(button, { TextColor3 = Theme.Text }, 0.15)
end
end)
button.MouseLeave:Connect(function()
if names[i] ~= Selector.Value then
tween(button, { TextColor3 = Theme.TextDim }, 0.15)
end
end)
end
return register(Selector, options, options.Default or names[1])
end
function Section:AddSlider(text, options)
options = options or {}
local min, max = options.Min or 0, options.Max or 100
local step = options.Step or 1
local suffix = options.Suffix or ""
local row = self:AddRow(text, IS_TOUCH and 66 or 60)
row.Label.Size = UDim2.new(1, -100, 0, 20)
row.Label.Position = UDim2.fromOffset(14, 10)
local valueLabel = new("TextLabel", {
Name = "Value",
Size = UDim2.fromOffset(80, 20),
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -14, 0, 10),
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Right,
}, row.Frame)
local track = new("Frame", {
Name = "Track",
Size = UDim2.new(1, -28, 0, 6),
Position = UDim2.new(0, 14, 1, -(IS_TOUCH and 22 or 20)),
BackgroundColor3 = Theme.SwitchOff,
}, row.Frame)
corner(track, 3)
local fill = new("Frame", { Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent }, track)
corner(fill, 3)
local knob = new("Frame", {
Name = "Knob",
Size = UDim2.fromOffset(14, 14),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0, 0.5),
BackgroundColor3 = Color3.new(1, 1, 1),
}, track)
corner(knob, 7)
local hit = new("TextButton", {
Name = "Hit",
Size = UDim2.new(1, 0, 0, 30),
AnchorPoint = Vector2.new(0, 0.5),
Position = UDim2.fromScale(0, 0.5),
Text = "",
AutoButtonColor = false,
}, track)
local Slider = { Value = min, Flag = options.Flag, Frame = row.Frame, Label = row.Label, Min = min, Max = max }
local listeners = {}
if options.Callback then
table.insert(listeners, options.Callback)
end
local function draw(value)
local a = (max > min) and (value - min) / (max - min) or 0
fill.Size = UDim2.fromScale(a, 1)
knob.Position = UDim2.fromScale(a, 0.5)
valueLabel.Text = string.format("%g", value) .. suffix
end
function Slider:Set(value, silent)
value = math.clamp(math.floor((value - min) / step + 0.5) * step + min, min, max)
if value == self.Value and self.Drawn then
return
end
self.Value, self.Drawn = value, true
draw(value)
if self.Flag then
window.Flags[self.Flag] = value
end
if not silent then
for _, fn in ipairs(table.clone(listeners)) do
task.spawn(fn, value)
end
end
end
function Slider:Get()
return self.Value
end
function Slider:OnChanged(fn)
table.insert(listeners, fn)
end
Slider:Set(options.Default or min, true)
local dragging = false
local function fromX(x)
local width = track.AbsoluteSize.X
if width > 0 then
Slider:Set(min + (max - min) * math.clamp((x - track.AbsolutePosition.X) / width, 0, 1))
end
end
hit.InputBegan:Connect(function(input)
if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
dragging = true
tween(knob, { Size = UDim2.fromOffset(18, 18) }, 0.12)
fromX(input.Position.X)
end
end)
UserInputService.InputChanged:Connect(function(input)
if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
fromX(input.Position.X)
end
end)
UserInputService.InputEnded:Connect(function(input)
if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
dragging = false
tween(knob, { Size = UDim2.fromOffset(14, 14) }, 0.12)
end
end)
return register(Slider, options, options.Default or min)
end
function Section:AddTextBox(text, options)
options = options or {}
local H = IS_TOUCH and 34 or 30
local row = self:AddRow(text, IS_TOUCH and 92 or 84)
row.Label.Size = UDim2.new(1, -28, 0, 20)
row.Label.Position = UDim2.fromOffset(14, 12)
local frame = new("Frame", {
Name = "TextBoxFrame",
Size = UDim2.new(1, -28, 0, H),
Position = UDim2.new(0, 14, 1, -(H + 12)),
BackgroundColor3 = Theme.SwitchOff,
}, row.Frame)
corner(frame, 8)
local frameStroke = stroke(frame, Theme.SwitchOffStroke)
local input = new("TextBox", {
Name = "Input",
Size = UDim2.new(1, -20, 1, 0),
Position = UDim2.fromOffset(10, 0),
Text = options.Default or "",
PlaceholderText = options.Placeholder or "",
PlaceholderColor3 = Theme.TextMuted,
TextColor3 = Theme.Text,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
ClearTextOnFocus = false,
}, frame)
local Box = { Value = options.Default or "", Flag = options.Flag, Frame = row.Frame, Label = row.Label }
local listeners = {}
if options.Callback then
table.insert(listeners, options.Callback)
end
if Box.Flag then
window.Flags[Box.Flag] = Box.Value
end
function Box:Set(value, silent)
value = trim(tostring(value or ""))
input.Text = value
if value == self.Value then
return
end
self.Value = value
if self.Flag then
window.Flags[self.Flag] = value
end
if not silent then
for _, fn in ipairs(table.clone(listeners)) do
task.spawn(fn, value)
end
end
end
function Box:Get()
return self.Value
end
function Box:OnChanged(fn)
table.insert(listeners, fn)
end
input.Focused:Connect(function()
tween(frameStroke, { Color = Theme.Accent }, 0.15)
end)
input.FocusLost:Connect(function()
tween(frameStroke, { Color = Theme.SwitchOffStroke }, 0.15)
Box:Set(input.Text)
end)
return register(Box, options, options.Default or "")
end
function Section:AddKeybind(text, options)
options = options or {}
local row = self:AddRow(text)
local button = new("TextButton", {
Name = "Key",
Size = UDim2.fromOffset(92, 28),
AnchorPoint = Vector2.new(1, 0.5),
Position = UDim2.new(1, -14, 0.5, 0),
BackgroundColor3 = Theme.SwitchOff,
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 13,
AutoButtonColor = false,
}, row.Frame)
corner(button, 8)
local buttonStroke = stroke(button, Theme.SwitchOffStroke)
local Keybind = { Value = options.Default or Enum.KeyCode.E, Flag = options.Flag, Frame = row.Frame, Label = row.Label }
local listeners = {}
local listening = false
if options.Callback then
table.insert(listeners, options.Callback)
end
local MOUSE_NAMES = {
[Enum.UserInputType.MouseButton1] = "Mouse 1",
[Enum.UserInputType.MouseButton2] = "Mouse 2",
[Enum.UserInputType.MouseButton3] = "Mouse 3",
}
local function draw()
button.Text = listening and "..." or (MOUSE_NAMES[Keybind.Value] or Keybind.Value.Name)
tween(buttonStroke, { Color = listening and Theme.Accent or Theme.SwitchOffStroke }, 0.15)
end
function Keybind:Set(key, silent)
self.Value = key
if self.Flag then
window.Flags[self.Flag] = key
end
draw()
if not silent then
for _, fn in ipairs(table.clone(listeners)) do
task.spawn(fn, key)
end
end
end
function Keybind:Get()
return self.Value
end
function Keybind:IsDown()
if self.Value.EnumType == Enum.KeyCode then
return UserInputService:IsKeyDown(self.Value)
end
return UserInputService:IsMouseButtonPressed(self.Value)
end
function Keybind:OnChanged(fn)
table.insert(listeners, fn)
end
Keybind:Set(Keybind.Value, true)
button.Activated:Connect(function()
listening = true
draw()
end)
UserInputService.InputBegan:Connect(function(input)
if not listening then
return
end
if input.KeyCode == Enum.KeyCode.Escape then
listening = false
draw()
elseif input.KeyCode ~= Enum.KeyCode.Unknown then
listening = false
Keybind:Set(input.KeyCode)
elseif MOUSE_NAMES[input.UserInputType] then
listening = false
Keybind:Set(input.UserInputType)
end
end)
return register(Keybind, options, options.Default or Enum.KeyCode.E)
end
function Section:AddButton(text, options)
options = options or {}
local row = self:AddRow(text, IS_TOUCH and 56 or 52)
row.Label.Visible = false
local button = new("TextButton", {
Name = "Button",
Size = UDim2.new(1, -28, 1, -16),
Position = UDim2.fromOffset(14, 8),
BackgroundColor3 = Theme.SwitchOff,
Text = text,
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 13,
AutoButtonColor = false,
}, row.Frame)
corner(button, 8)
stroke(button, Theme.SwitchOffStroke)
button.MouseEnter:Connect(function()
tween(button, { BackgroundColor3 = Theme.SwitchOffHover }, 0.15)
end)
button.MouseLeave:Connect(function()
tween(button, { BackgroundColor3 = Theme.SwitchOff }, 0.15)
end)
button.Activated:Connect(function()
if options.Callback then
task.spawn(options.Callback)
end
end)
return {
Frame = row.Frame,
Button = button,
SetText = function(_, newText)
button.Text = newText
end,
}
end
function Section:AddInfo(text, value, color)
local row = self:AddRow(text)
local labelW = math.ceil(textWidth(text, 14, Theme.Font))
row.Label.Size = UDim2.new(0, labelW + 4, 1, 0)
local valueLabel = new("TextLabel", {
Name = "Value",
Size = UDim2.new(1, -(14 + labelW + 4 + 8 + 14), 1, 0),
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -14, 0, 0),
Text = value or "",
TextColor3 = color or Theme.TextDim,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Right,
TextTruncate = Enum.TextTruncate.AtEnd,
}, row.Frame)
local Info = { Frame = row.Frame, Label = row.Label, Value = valueLabel }
function Info:Set(newValue, newColor)
valueLabel.Text = newValue or ""
if newColor then
tween(valueLabel, { TextColor3 = newColor }, 0.2)
end
end
return Info
end
function Section:AddNote(text)
self.Rows += 1
local row = new("Frame", {
Name = "Note",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
LayoutOrder = self.Rows,
}, card)
if self.Rows > 1 then
new("Frame", {
Size = UDim2.new(1, -24, 0, 1),
Position = UDim2.fromOffset(12, 0),
BackgroundColor3 = Theme.Divider,
}, row)
end
local holder = new("Frame", {
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
}, row)
padding(holder, 14, 10, 14, 12)
local noteLabel = new("TextLabel", {
Name = "Text",
Size = UDim2.new(1, 0, 0, 0),
AutomaticSize = Enum.AutomaticSize.Y,
Text = text,
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 12,
TextWrapped = true,
TextXAlignment = Enum.TextXAlignment.Left,
TextYAlignment = Enum.TextYAlignment.Top,
}, holder)
return { Frame = row, Label = noteLabel }
end
return Section
end
button.Activated:Connect(function()
self:SelectTab(Tab)
end)
button.MouseEnter:Connect(function()
if self.ActiveTab ~= Tab then
tween(button, { BackgroundTransparency = 0.6 })
tween(label, { TextColor3 = Theme.Text })
end
end)
button.MouseLeave:Connect(function()
if self.ActiveTab ~= Tab then
tween(button, { BackgroundTransparency = 1 })
tween(label, { TextColor3 = Theme.TextDim })
end
end)
Tab:SetStacked(self.Stacked)
table.insert(self.Tabs, Tab)
if not self.ActiveTab then
self:SelectTab(Tab)
end
return Tab
end
function Library:SelectTab(tab)
if tab == self.ActiveTab then
return
end
local first = self.ActiveTab == nil
for _, t in ipairs(self.Tabs) do
local active = (t == tab)
tween(t.Button, { BackgroundTransparency = 1 })
tween(t.Label, { TextColor3 = active and Theme.Text or Theme.TextDim })
t.SetIconColor(active and Theme.Accent or Theme.TextDim)
if not active then
t.Page.Visible = false
end
end
local goal = UDim2.fromOffset(8, tab.Y)
local page = tab.Page
if first then
self.Highlight.Position = goal
self.Highlight.Visible = true
page.Visible = true
else
ease(self.Highlight, { Position = goal }, ANIM.Tab, Enum.EasingStyle.Quart)
page.GroupTransparency = 1
page.Position = UDim2.fromOffset(0, 10)
page.Visible = true
ease(page, { GroupTransparency = 0, Position = UDim2.fromOffset(0, 0) }, ANIM.Page, Enum.EasingStyle.Quart)
end
self.ActiveTab = tab
end
local Loader = {}
function Loader.Show(title, subtitle)
local loader = {}
local gui = new("ScreenGui", {
Name = "NeverloseLoader",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 100,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))
local root = new("CanvasGroup", {
Size = UDim2.fromScale(1, 1),
GroupTransparency = 1,
Active = true,
}, gui)
new("Frame", {
Size = UDim2.fromScale(1, 1),
BackgroundColor3 = Color3.fromRGB(5, 6, 9),
BackgroundTransparency = 0.3,
}, root)
local card = new("Frame", {
Size = UDim2.new(1, -40, 0, 140),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
BackgroundColor3 = Theme.Background,
}, root)
corner(card, 16)
stroke(card, Theme.Stroke)
new("UISizeConstraint", { MaxSize = Vector2.new(320, 140) }, card)
local scale = new("UIScale", { Scale = 0.94 }, card)
local logo = new("TextLabel", {
Size = UDim2.fromOffset(40, 40),
Position = UDim2.fromOffset(20, 20),
BackgroundColor3 = Color3.fromRGB(22, 25, 36),
Text = "NL",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 16,
}, card)
corner(logo, 11)
stroke(logo, Theme.Stroke)
new("TextLabel", {
Size = UDim2.new(1, -92, 0, 20),
Position = UDim2.fromOffset(72, 21),
Text = title or "Neverlose",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 16,
TextXAlignment = Enum.TextXAlignment.Left,
}, card)
new("TextLabel", {
Size = UDim2.new(1, -92, 0, 14),
Position = UDim2.fromOffset(72, 43),
Text = subtitle or "Roblox",
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 11,
TextXAlignment = Enum.TextXAlignment.Left,
}, card)
local status = new("TextLabel", {
Size = UDim2.new(1, -90, 0, 18),
Position = UDim2.fromOffset(20, 84),
Text = "Starting...",
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
TextTruncate = Enum.TextTruncate.AtEnd,
}, card)
local percent = new("TextLabel", {
Size = UDim2.fromOffset(56, 18),
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -20, 0, 84),
Text = "0%",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Right,
}, card)
local track = new("Frame", {
Size = UDim2.new(1, -40, 0, 6),
Position = UDim2.fromOffset(20, 112),
BackgroundColor3 = Color3.fromRGB(27, 30, 41),
}, card)
corner(track, 3)
local fill = new("Frame", {
Size = UDim2.fromScale(0, 1),
BackgroundColor3 = Theme.Accent,
}, track)
corner(fill, 3)
local progress = new("NumberValue", { Value = 0 }, gui)
progress.Changed:Connect(function(v)
fill.Size = UDim2.fromScale(v, 1)
percent.Text = string.format("%d%%", math.floor(v * 100 + 0.5))
end)
TweenService:Create(root, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { GroupTransparency = 0 }):Play()
TweenService:Create(scale, TweenInfo.new(0.3, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
function loader:Set(alpha, text, duration)
if text then
status.Text = text
end
local t = TweenService:Create(
progress,
TweenInfo.new(duration or 0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
{ Value = alpha }
)
t:Play()
return t
end
function loader:Close()
local fade = TweenService:Create(root, TweenInfo.new(0.35, Enum.EasingStyle.Quad), { GroupTransparency = 1 })
fade:Play()
fade.Completed:Wait()
gui:Destroy()
end
return loader
end
local function Popup(name, title, subtitle, height)
local gui = new("ScreenGui", {
Name = name,
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 200,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))
local root = new("CanvasGroup", {
Size = UDim2.fromScale(1, 1),
GroupTransparency = 1,
Active = true,
}, gui)
new("Frame", {
Size = UDim2.fromScale(1, 1),
BackgroundColor3 = Color3.fromRGB(5, 6, 9),
BackgroundTransparency = 0.3,
}, root)
local card = new("Frame", {
Size = UDim2.new(1, -40, 0, height),
AutomaticSize = height == 0 and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
BackgroundColor3 = Theme.Background,
}, root)
corner(card, 16)
stroke(card, Theme.Stroke)
new("UISizeConstraint", { MaxSize = Vector2.new(340, height == 0 and 9999 or height) }, card)
local scale = new("UIScale", { Scale = 0.94 }, card)
local logo = new("TextLabel", {
Size = UDim2.fromOffset(40, 40),
Position = UDim2.fromOffset(20, 20),
BackgroundColor3 = Color3.fromRGB(22, 25, 36),
Text = "NL",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 16,
}, card)
corner(logo, 11)
stroke(logo, Theme.Stroke)
local titleLabel = new("TextLabel", {
Size = UDim2.new(1, -92, 0, 20),
Position = UDim2.fromOffset(72, 21),
Text = title,
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 16,
TextXAlignment = Enum.TextXAlignment.Left,
}, card)
local subLabel = new("TextLabel", {
Size = UDim2.new(1, -92, 0, 14),
Position = UDim2.fromOffset(72, 43),
Text = subtitle,
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 11,
TextXAlignment = Enum.TextXAlignment.Left,
}, card)
return { Gui = gui, Root = root, Card = card, Scale = scale, Sub = subLabel }
end
local UpdatePost = {}
local STATUS_NAMES = {
functional = "Functional", working = "Functional", online = "Functional",
updating = "Updating", update = "Updating",
down = "Down", offline = "Down", ["not working"] = "Down",
}
local STATUS_TEXT = {
Functional = "Everything is working. You're good to go.",
Updating = "The script is being updated and won't load right now. Check back soon.",
Down = "The script isn't working right now. Check back later.",
}
function UpdatePost.Fetch()
local res, failed
if UPDATE_SETTINGS.StatusUrl ~= "" then
local ok, data = pcall(function()
return game:GetService("HttpService"):JSONDecode(game:HttpGet(UPDATE_SETTINGS.StatusUrl .. "?t=" .. os.time()))
end)
if ok and type(data) == "table" then
res = data
else
failed = true
end
end
res = res or {}
local status = STATUS_NAMES[string.lower(tostring(res.status or ""))]
or STATUS_NAMES[string.lower(UPDATE_SETTINGS.Status)] or "Functional"
local message = tostring(res.message or "")
if message == "" then
message = failed and "Couldn't reach the status server. Showing the built-in info." or STATUS_TEXT[status]
end
return {
Status = status,
Version = tostring(res.version or UPDATE_SETTINGS.Version),
Date = tostring(res.date or UPDATE_SETTINGS.Date),
Message = message,
Notes = type(res.notes) == "table" and res.notes or UPDATE_SETTINGS.Notes,
}
end
function UpdatePost.Run()
if not UPDATE_SETTINGS.Enabled then
return true
end
local pop = Popup("NeverloseUpdate", "Update Post", HUB_NAME .. " · checking...", 0)
local body = new("Frame", {
Size = UDim2.fromScale(1, 0),
Position = UDim2.fromOffset(0, 76),
AutomaticSize = Enum.AutomaticSize.Y,
}, pop.Card)
new("UIListLayout", { Padding = UDim.new(0, 10), SortOrder = Enum.SortOrder.LayoutOrder }, body)
new("UIPadding", { PaddingLeft = UDim.new(0, 20), PaddingRight = UDim.new(0, 20), PaddingBottom = UDim.new(0, 20) }, body)
local pill = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Pill, BorderSizePixel = 0, LayoutOrder = 1 }, body)
corner(pill, 10)
stroke(pill, Theme.Stroke)
local dot = new("Frame", { Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(12, 13), BackgroundColor3 = Theme.TextMuted, BorderSizePixel = 0 }, pill)
corner(dot, 4)
local statusLabel = new("TextLabel", {
Name = "Status", Size = UDim2.new(0.6, -28, 1, 0), Position = UDim2.fromOffset(28, 0), BackgroundTransparency = 1,
Text = "Checking...", TextColor3 = Theme.Text, Font = Theme.FontBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
}, pill)
local dateLabel = new("TextLabel", {
Size = UDim2.new(0.4, -12, 1, 0), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -12, 0, 0), BackgroundTransparency = 1,
Text = "", TextColor3 = Theme.TextMuted, Font = Theme.Font, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
}, pill)
local msg = new("TextLabel", {
Name = "Message", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 2,
Text = "Checking the script status...", TextColor3 = Theme.TextDim, Font = Theme.Font, TextSize = 13,
TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, body)
local notesHead = new("TextLabel", {
Size = UDim2.new(1, 0, 0, 14), BackgroundTransparency = 1, LayoutOrder = 3, Visible = false, Text = "WHAT'S NEW",
TextColor3 = Theme.TextMuted, Font = Theme.FontBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, body)
local notesList = new("TextLabel", {
Name = "Notes", Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, LayoutOrder = 4, Visible = false,
Text = "", TextColor3 = Theme.Text, Font = Theme.Font, TextSize = 12,
TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, body)
local btn = new("TextButton", {
Name = "UpdateButton", Size = UDim2.new(1, 0, 0, 40), LayoutOrder = 5, Visible = false, Text = "Continue",
BackgroundColor3 = Theme.Accent, TextColor3 = Color3.new(1, 1, 1), Font = Theme.FontBold, TextSize = 14, AutoButtonColor = false,
}, body)
corner(btn, 10)
local btnStroke = stroke(btn, Theme.Stroke)
local proceed = false
local done = Instance.new("BindableEvent")
local closing = false
local function render(d)
local color = Theme.Status[d.Status]
proceed = d.Status == "Functional"
pop.Sub.Text = HUB_NAME .. " · v" .. d.Version
statusLabel.Text = d.Status
statusLabel.TextColor3 = color
dot.BackgroundColor3 = color
dateLabel.Text = d.Date
msg.Text = d.Message
local lines = {}
for _, note in ipairs(d.Notes) do
lines[#lines + 1] = "•  " .. tostring(note)
end
notesList.Text = table.concat(lines, "\n")
notesHead.Visible, notesList.Visible = #lines > 0, #lines > 0
btn.Text = "Continue"
btn.Active = proceed
btn.BackgroundColor3 = proceed and Theme.Accent or Theme.Pill
btn.TextColor3 = proceed and Color3.new(1, 1, 1) or Theme.TextMuted
btnStroke.Color = proceed and Theme.Accent or Theme.Stroke
btn.Visible = true
end
btn.Activated:Connect(function()
if closing or not proceed then
return
end
closing = true
ease(pop.Root, { GroupTransparency = 1 }, 0.3).Completed:Wait()
pop.Gui:Destroy()
done:Fire()
end)
ease(pop.Root, { GroupTransparency = 0 }, 0.3)
ease(pop.Scale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
task.spawn(function()
render(UpdatePost.Fetch())
end)
done.Event:Wait()
return proceed
end
if not UpdatePost.Run() then
return
end
local KeySystem = { Tier = "Free", Mode = "Free", Expires = nil, Key = nil }
function KeySystem.Validate(key)
key = trim(key)
if key == "" then
return false
end
for k, tier in pairs(KEY_SETTINGS.LifetimeKeys) do
if string.upper(key) == string.upper(k) then
return true, nil, tier
end
end
if KEY_SETTINGS.Secret ~= "" then
local rand, exp, sig = string.match(string.upper(key), "^NL%-(%x%x%x%x%x%x%x%x)%-(%x%x%x%x%x%x%x%x)%-(%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x%x)$")
if rand then
local body = rand .. exp .. KEY_SETTINGS.Secret
local function fnv(seed)
local h = seed
for i = 1, #body do
h = bit32.bxor(h, string.byte(body, i))
h = (h * 0x193 + bit32.band(h, 0xFF) * 16777216) % 4294967296
end
return string.format("%08X", h)
end
local expires = tonumber(exp, 16)
if fnv(2166136261) .. fnv(305419896) == sig and expires > os.time() then
return true, expires, "Premium"
end
end
end
if KEY_SETTINGS.CheckUrl ~= "" then
local ok, data = pcall(function()
local HttpService = game:GetService("HttpService")
return HttpService:JSONDecode(game:HttpGet(KEY_SETTINGS.CheckUrl .. HttpService:UrlEncode(key)))
end)
if ok and type(data) == "table" and data.valid == true then
local exp = tonumber(data.expires) or (os.time() + KEY_SETTINGS.Days * 86400)
return exp > os.time(), exp, "Premium"
end
end
return false
end
local function readSave()
if not KEY_SETTINGS.Remember then
return {}
end
local ok, data = pcall(function()
if isfile and readfile and isfile(KEY_SETTINGS.FileName) then
return game:GetService("HttpService"):JSONDecode(readfile(KEY_SETTINGS.FileName))
end
end)
return (ok and type(data) == "table") and data or {}
end
local function updateSave(change)
if not KEY_SETTINGS.Remember then
return
end
local data = readSave()
change(data)
pcall(function()
if writefile then
writefile(KEY_SETTINGS.FileName, game:GetService("HttpService"):JSONEncode(data))
end
end)
end
local function daysLeft(expires)
return math.max(1, math.ceil((expires - os.time()) / 86400))
end
local function isPremiumTier(tier)
return tier ~= nil and tier ~= "Free"
end
function KeySystem.UseFree()
KeySystem.Tier, KeySystem.Mode = "Free", "Free"
KeySystem.Expires, KeySystem.Key = nil, KEY_SETTINGS.FreeKey
updateSave(function(data)
data.mode = "Free"
end)
end
function KeySystem.UsePremium(key, expires, tier)
KeySystem.Tier, KeySystem.Mode = tier, "Premium"
KeySystem.Expires, KeySystem.Key = expires, key
updateSave(function(data)
data.mode = "Premium"
data.key = key
data.expires = expires
end)
end
function KeySystem.UseSavedPremium()
local save = readSave()
if type(save.key) == "string" and (not save.expires or save.expires > os.time()) then
local ok, expires, tier = KeySystem.Validate(save.key)
if ok and isPremiumTier(tier) then
KeySystem.UsePremium(save.key, expires, tier)
return true
end
end
return false
end
function KeySystem.Prompt(startup)
local result = "cancel"
local pop = Popup("NeverloseKey", "Premium Key", "Enter your key to unlock Premium", 236)
local gui, root, card, cardScale = pop.Gui, pop.Root, pop.Card, pop.Scale
local inputBox = new("Frame", {
Size = UDim2.new(1, -40, 0, 40),
Position = UDim2.fromOffset(20, 80),
BackgroundColor3 = Theme.Pill,
}, card)
corner(inputBox, 10)
local inputStroke = stroke(inputBox, Theme.Stroke)
local textBox = new("TextBox", {
Size = UDim2.new(1, -24, 1, 0),
Position = UDim2.fromOffset(12, 0),
Text = "",
PlaceholderText = "Paste your key here",
PlaceholderColor3 = Theme.TextMuted,
TextColor3 = Theme.Text,
Font = Theme.Font,
TextSize = 14,
TextXAlignment = Enum.TextXAlignment.Left,
ClearTextOnFocus = false,
}, inputBox)
local status = new("TextLabel", {
Size = UDim2.new(1, -40, 0, 16),
Position = UDim2.fromOffset(20, 128),
Text = "",
TextColor3 = Theme.TextDim,
Font = Theme.Font,
TextSize = 12,
TextXAlignment = Enum.TextXAlignment.Left,
}, card)
local checkBtn = new("TextButton", {
Name = "CheckKey",
Size = UDim2.new(0.5, -24, 0, 40),
Position = UDim2.fromOffset(20, 156),
BackgroundColor3 = Theme.Accent,
Text = "Check Key",
TextColor3 = Color3.new(1, 1, 1),
Font = Theme.FontBold,
TextSize = 14,
AutoButtonColor = false,
}, card)
corner(checkBtn, 10)
local getBtn = new("TextButton", {
Name = "GetKey",
Size = UDim2.new(0.5, -24, 0, 40),
AnchorPoint = Vector2.new(1, 0),
Position = UDim2.new(1, -20, 0, 156),
BackgroundColor3 = Theme.Pill,
Text = "Get Key",
TextColor3 = Theme.Text,
Font = Theme.FontBold,
TextSize = 14,
AutoButtonColor = false,
}, card)
corner(getBtn, 10)
stroke(getBtn, Theme.Stroke)
local altBtn = new("TextButton", {
Name = "AltButton",
Size = UDim2.new(1, -40, 0, 26),
Position = UDim2.fromOffset(20, 204),
Text = startup and "Use Free version instead" or "Cancel",
TextColor3 = Theme.TextMuted,
Font = Theme.Font,
TextSize = 12,
AutoButtonColor = false,
}, card)
altBtn.MouseEnter:Connect(function()
tween(altBtn, { TextColor3 = Theme.Text }, 0.15)
end)
altBtn.MouseLeave:Connect(function()
tween(altBtn, { TextColor3 = Theme.TextMuted }, 0.15)
end)
ease(root, { GroupTransparency = 0 }, 0.3)
ease(cardScale, { Scale = 1 }, 0.35, Enum.EasingStyle.Back)
local done = Instance.new("BindableEvent")
local busy = false
local function say(text, color)
status.Text = text
status.TextColor3 = color or Theme.TextDim
end
local function shake()
task.spawn(function()
for _, dx in ipairs({ 10, -10, 6, -6, 0 }) do
ease(card, { Position = UDim2.new(0.5, dx, 0.5, 0) }, 0.05).Completed:Wait()
end
end)
end
local function close()
ease(root, { GroupTransparency = 1 }, 0.3).Completed:Wait()
gui:Destroy()
done:Fire()
end
local function submit()
if busy then
return
end
busy = true
say("Checking...")
local key = trim(textBox.Text)
task.wait(0.35)
local valid, expires, tier = KeySystem.Validate(key)
if valid then
local green = Color3.fromRGB(80, 200, 120)
if isPremiumTier(tier) then
KeySystem.UsePremium(key, expires, tier)
result = "premium"
say(tier .. (expires and (" key accepted, valid for " .. daysLeft(expires) .. " more day(s)") or " key accepted (lifetime)"), green)
else
KeySystem.UseFree()
result = "free"
say("Free key accepted", green)
end
tween(inputStroke, { Color = green }, 0.2)
task.wait(0.5)
close()
else
say(key == "" and "Enter a key first" or "Invalid key, try again", Theme.Danger)
tween(inputStroke, { Color = Theme.Danger }, 0.15)
shake()
task.wait(0.6)
tween(inputStroke, { Color = Theme.Stroke }, 0.3)
busy = false
end
end
checkBtn.Activated:Connect(submit)
textBox.FocusLost:Connect(function(enterPressed)
if enterPressed then
submit()
end
end)
getBtn.Activated:Connect(function()
local ok = pcall(function()
setclipboard(KEY_SETTINGS.GetKeyLink)
end)
say(ok and "Link copied to your clipboard" or KEY_SETTINGS.GetKeyLink, ok and Theme.Accent or Theme.TextDim)
end)
altBtn.Activated:Connect(function()
if busy then
return
end
busy = true
if startup then
KeySystem.UseFree()
result = "free"
end
close()
end)
done.Event:Wait()
return result
end
function KeySystem.Start()
if not KEY_SETTINGS.Enabled then
KeySystem.Tier, KeySystem.Mode = "Owner", "Premium"
return
end
local mode = readSave().mode
if mode ~= "Free" and mode ~= "Premium" then
mode = KEY_SETTINGS.DefaultMode
end
if mode == "Premium" then
if KeySystem.UseSavedPremium() or KeySystem.Prompt(true) == "premium" then
return
end
end
KeySystem.UseFree()
end
KeySystem.Start()
local loader = Loader.Show("Neverlose", HUB_NAME)
local Window
local tabs = {}
local function tierDetail()
return KeySystem.Expires and (daysLeft(KeySystem.Expires) .. "d left") or nil
end
local function step(alpha, text, work)
local t = loader:Set(alpha, text, 0.4)
if work then
local ok, err = pcall(work)
if not ok then
loader:Close()
error(err, 0)
end
end
t.Completed:Wait()
task.wait(0.08)
end
step(0.2, "Initializing...")
step(0.5, "Creating window...", function()
Window = Library:CreateWindow("Neverlose", HUB_NAME, true)
Window:SetTier(KeySystem.Tier, tierDetail())
Window.Busy = true
end)
step(0.8, "Loading tabs...", function()
Window:AddCategory("Features")
for _, name in ipairs({ "Aim", "Visual", "Customize", "World" }) do
table.insert(tabs, Window:AddTab(name))
end
Window:AddCategory("Common")
local settingsTab = Window:AddTab("Settings")
for i = 3, #tabs - 1 do
local left = tabs[i]:AddSection("Main", "Left")
local right = tabs[i]:AddSection("Settings", "Right")
left:AddToggle("Enabled", { Default = true })
left:AddToggle("Option 1")
left:AddToggle("Option 2")
right:AddToggle("Option 1", { Default = true })
right:AddToggle("Option 2")
right:AddToggle("Option 3")
end
local Chars = {}
Chars.ScanEvery = 0.1 -- was 1s: a respawning teammate had no resolved owner (so no team match)
-- for up to a full second after each scan, during which ESP/aimbot treated them as an enemy
local scanned, scanAt, ownerOf = {}, -math.huge, {}
local function attr(object, name)
if object and type(object.GetAttribute) == "function" then
return object:GetAttribute(name)
end
return nil
end
local function rootOf(model)
return model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
end
local function isCharacter(model)
return model ~= LocalPlayer.Character and model.Name ~= LocalPlayer.Name
and model:FindFirstChild("Head") ~= nil and rootOf(model) ~= nil
end
function Chars.List()
if os.clock() - scanAt < Chars.ScanEvery then
return scanned
end
scanAt = os.clock()
local found, seen = {}, {}
local byName, byId = {}, {}
local playerList = Players:GetPlayers()
for _, player in ipairs(playerList) do
byName[player.Name] = player
if player.UserId then
byId[player.UserId] = player
end
end
ownerOf = {}
local debris = workspace:FindFirstChild("Debris")
local function add(model)
if not seen[model] and isCharacter(model) and not (debris and model:IsDescendantOf(debris)) then
seen[model] = true
found[#found + 1] = model
ownerOf[model] = byName[model.Name] or byId[attr(model, "PresentationOwnerUserId")]
end
end
for _, player in ipairs(playerList) do
if player ~= LocalPlayer and player.Character then
add(player.Character)
end
end
local function look(parent, depth)
for _, child in ipairs(parent:GetChildren()) do
if child:IsA("Model") then
add(child)
elseif depth > 0 and child:IsA("Folder") then
look(child, depth - 1)
end
end
end
look(workspace, 3)
scanned = found
return found
end
function Chars.Owner(model)
return ownerOf[model]
end
function Chars.IsAlive(model, owner)
if not model.Parent then
return false
end
local humanoid = model:FindFirstChildOfClass("Humanoid")
if humanoid then
return humanoid.Health > 0
end
if attr(model, "Dead") == true or attr(owner, "Dead") == true then
return false
end
local health = attr(model, "Health")
return type(health) ~= "number" or health > 0
end
function Chars.HealthFraction(model)
local humanoid = model:FindFirstChildOfClass("Humanoid")
if humanoid then
return math.clamp(humanoid.Health / math.max(humanoid.MaxHealth or 100, 1), 0, 1)
end
local health = attr(model, "Health")
if type(health) == "number" then
return math.clamp(health / math.max(attr(model, "MaxHealth") or 100, 1), 0, 1)
end
return nil
end
-- Reference-verified team check, lifted from an actual shipping BloxStrike NeverLose
-- build (r2Lb4s.txt, functions l.IsPlayingTeam / l.IsInGame / l.IsEnemy around its
-- lines 1807-1836): Team is a STRING ATTRIBUTE on the Player instance itself --
-- player:GetAttribute("Team") == "Terrorists" | "Counter-Terrorists" -- not a Team
-- service, not folder membership. The Workspace.Characters.Terrorists/Counter-Terrorists
-- folders we saw in Dex++ are just where that build organizes character MODELS
-- (including culled/replicated ones) for rendering; they're irrelevant to team
-- membership, which is why the folder-matching version never worked right.
local function isPlayingTeam(teamValue)
return teamValue == "Terrorists" or teamValue == "Counter-Terrorists"
end
local function isInGame(player)
return player ~= nil and isPlayingTeam(attr(player, "Team"))
end
function Chars.SameTeam(owner, character)
if not owner or owner == LocalPlayer then
return false
end
if attr(workspace, "Gamemode") == "Deathmatch" then
return false -- deathmatch: everyone is an enemy, so never treat anyone as same-team
end
if not isInGame(owner) or not isInGame(LocalPlayer) then
return false -- spectator / not-yet-spawned: don't claim ally, let other filters decide
end
return attr(LocalPlayer, "Team") == attr(owner, "Team")
end
Window.Chars = Chars
local RunService = game:GetService("RunService")
local aimTab = tabs[1]
local Aim = {}
local keyMode, aimKey
local aimbot = aimTab:AddSection("Aimbot", "Left")
aimbot:AddToggle("Enabled", { Default = false, Flag = "aimEnabled" })
if not IS_TOUCH then
keyMode = aimbot:AddSelector("Key mode", { Options = { "Toggle", "Keybind" }, Default = "Toggle", Flag = "aimMode" })
aimKey = aimbot:AddKeybind("Aim key", { Default = Enum.UserInputType.MouseButton2, Flag = "aimKey" })
aimKey.Frame.Visible = false
keyMode:OnChanged(function(mode)
aimKey.Frame.Visible = mode == "Keybind"
end)
end
aimbot:AddSelector("Aim part", { Options = { "Head", "Body" }, Default = "Head", Flag = "aimPart" })
aimbot:AddSlider("Smoothness", { Min = 0, Max = 100, Default = 25, Flag = "aimSmooth" })
aimbot:AddNote("0 snaps straight onto the target. Higher is slower and looks more natural.")
local targeting = aimTab:AddSection("Targeting", "Right")
targeting:AddTextBox("Aimbot Targeting", { Placeholder = "Player name (empty = anyone)", Flag = "aimTarget" })
targeting:AddToggle("Team check", { Default = true, Flag = "aimTeam" })
targeting:AddButton("Debug team check", { Callback = function()
print("[NeverloseDebug] LocalPlayer.Team attribute:", attr(LocalPlayer, "Team"))
print("[NeverloseDebug] workspace.Gamemode attribute:", attr(workspace, "Gamemode"))
for _, character in ipairs(Chars.List()) do
local owner = Chars.Owner(character)
print(
"[NeverloseDebug]", character.Name,
"owner=", owner and owner.Name or "nil (ownership match failed)",
"ownerTeam=", owner and attr(owner, "Team") or "n/a",
"SameTeam=", tostring(Chars.SameTeam(owner, character))
)
end
end })
targeting:AddSelector("Distance", { Options = { "Any", "Close", "Far" }, Default = "Any", Flag = "aimRange" })
targeting:AddSlider("Distance limit", { Min = 10, Max = 1000, Default = 150, Step = 10, Suffix = " studs", Flag = "aimDistance" })
targeting:AddNote("Close only aims at players nearer than the limit, Far only at players farther than it. Any ignores distance.")
local fov = aimTab:AddSection("FOV", "Right")
fov:AddSlider("FOV", { Min = 20, Max = 500, Default = 120, Step = 5, Suffix = " px", Flag = "aimFov" })
fov:AddToggle("Show FOV circle", { Default = false, Flag = "aimShowFov" })
fov:AddNote("The FOV circle is the area around the centre of your screen that is checked for targets. A smaller circle only considers targets close to your crosshair. A larger circle considers targets farther away.")
local fovGui = new("ScreenGui", {
Name = "NeverloseFov",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 5,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))
local fovCircle = new("Frame", {
Name = "Circle",
Size = UDim2.fromOffset(240, 240),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
Visible = false,
}, fovGui)
local fovCorner = corner(fovCircle, 120)
stroke(fovCircle, Theme.Accent, 0.1, 1.5)
function Aim.IsActive()
local flags = Window.Flags
if not flags.aimEnabled then
return false
end
if aimKey and flags.aimMode == "Keybind" then
return aimKey:IsDown()
end
return true
end
function Aim.GetTarget()
local camera = workspace.CurrentCamera
if not camera then
return nil
end
local flags = Window.Flags
local size = camera.ViewportSize
local cx, cy = size.X / 2, size.Y / 2
local radius = flags.aimFov or 120
local want = string.lower(trim(flags.aimTarget or ""))
local range, limit = flags.aimRange or "Any", flags.aimDistance or 150
local origin = camera.CFrame.Position
local best, bestDist
for _, character in ipairs(Chars.List()) do
local owner = Chars.Owner(character)
local sameTeam = flags.aimTeam and Chars.SameTeam(owner, character)
local nameOk = want == "" or string.find(string.lower(character.Name), want, 1, true) ~= nil
or (owner ~= nil and (string.find(string.lower(owner.Name), want, 1, true) ~= nil
or string.find(string.lower(owner.DisplayName or ""), want, 1, true) ~= nil))
if not sameTeam and nameOk and Chars.IsAlive(character, owner) then
local part
if flags.aimPart == "Body" then
part = character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso") or character:FindFirstChild("HumanoidRootPart")
else
part = character:FindFirstChild("Head")
end
if part then
local point, onScreen = camera:WorldToViewportPoint(part.Position)
local studs = (part.Position - origin).Magnitude
local rangeOk = range == "Any" or (range == "Close" and studs <= limit) or (range == "Far" and studs > limit)
if onScreen and rangeOk then
local dx, dy = point.X - cx, point.Y - cy
local dist = math.sqrt(dx * dx + dy * dy)
if dist <= radius and (not bestDist or dist < bestDist) then
best, bestDist = part, dist
end
end
end
end
end
return best
end
function Aim.Step(dt)
local flags = Window.Flags
local radius = flags.aimFov or 120
fovCircle.Visible = flags.aimShowFov == true
if fovCircle.Visible and fovCircle.Size.X.Offset ~= radius * 2 then
fovCircle.Size = UDim2.fromOffset(radius * 2, radius * 2)
fovCorner.CornerRadius = UDim.new(0, radius)
end
if not Aim.IsActive() then
return
end
local part = Aim.GetTarget()
if not part then
return
end
local camera = workspace.CurrentCamera
local keep = ((flags.aimSmooth or 0) / 100) * 0.98
local alpha = 1 - keep ^ (math.min(dt or 1 / 60, 0.1) * 60)
camera.CFrame = camera.CFrame:Lerp(CFrame.lookAt(camera.CFrame.Position, part.Position), alpha)
end
Window.Aim = Aim
local espTab = tabs[2]
local ESP = {}
local ESP_COLOR = Theme.AccentSoft
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local okDrawing, drawingNew = pcall(function()
return Drawing and Drawing.new
end)
local HAS_DRAWING = okDrawing and drawingNew ~= nil
local function ShapePool(parent, useDrawing)
local objects = { Line = {}, Text = {}, Dot = {} }
local used = { Line = 0, Text = 0, Dot = 0 }
local Pool = {}
local function take(kind, make)
used[kind] = used[kind] + 1
local object = objects[kind][used[kind]]
if not object then
object = make()
objects[kind][used[kind]] = object
end
return object
end
function Pool.Begin()
used.Line, used.Text, used.Dot = 0, 0, 0
end
function Pool.Line(ax, ay, bx, by, color, thickness)
thickness = thickness or 1.5
if useDrawing then
local line = take("Line", function()
return Drawing.new("Line")
end)
line.From, line.To = Vector2.new(ax, ay), Vector2.new(bx, by)
line.Color, line.Thickness, line.Visible = color, thickness, true
return
end
local frame = take("Line", function()
return new("Frame", { Name = "Line", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color }, parent)
end)
local dx, dy = bx - ax, by - ay
frame.Visible = true
frame.BackgroundColor3 = color
frame.Size = UDim2.fromOffset(math.sqrt(dx * dx + dy * dy), thickness)
frame.Position = UDim2.fromOffset((ax + bx) / 2, (ay + by) / 2)
frame.Rotation = math.deg(math.atan2(dy, dx))
end
function Pool.Text(text, x, y, color, size)
if useDrawing then
local label = take("Text", function()
local d = Drawing.new("Text")
d.Center, d.Outline = true, true
return d
end)
label.Text, label.Size, label.Color = text, size, color
label.Position, label.Visible = Vector2.new(x, y), true
return
end
local label = take("Text", function()
return new("TextLabel", {
Name = "Text",
AnchorPoint = Vector2.new(0.5, 0),
Size = UDim2.fromOffset(160, size + 4),
Font = Theme.FontBold,
TextStrokeTransparency = 0.5,
}, parent)
end)
label.Visible = true
label.Text, label.TextSize, label.TextColor3 = text, size, color
label.Position = UDim2.fromOffset(x, y)
end
function Pool.Dot(x, y, radius, color)
if useDrawing then
local dot = take("Dot", function()
local d = Drawing.new("Circle")
d.Filled, d.NumSides = true, 16
return d
end)
dot.Position, dot.Radius, dot.Color, dot.Visible = Vector2.new(x, y), radius, color, true
return
end
local frame = take("Dot", function()
local f = new("Frame", { Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = color }, parent)
corner(f, 8)
return f
end)
frame.Visible = true
frame.BackgroundColor3 = color
frame.Size = UDim2.fromOffset(radius * 2, radius * 2)
frame.Position = UDim2.fromOffset(x, y)
end
function Pool.End()
for kind, list in pairs(objects) do
for i = used[kind] + 1, #list do
list[i].Visible = false
end
end
end
function Pool.Count()
return used.Line
end
return Pool
end
local R15_BONES = {
{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
{ "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}
local BOX_EDGES = {
{ 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 },
{ 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 },
{ 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 },
}
function ESP.Compute(camera, character, flags)
local function project(position)
local point = camera:WorldToViewportPoint(position)
if point.Z <= 0 then
return nil
end
return point.X, point.Y
end
local data = { name = character.Name }
local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
if root then
data.distance = math.floor((camera.CFrame.Position - root.Position).Magnitude)
end
data.health = Chars.HealthFraction(character)
if flags.espBox or flags.espBox3d or flags.espTracers or flags.espName or flags.espHealth or flags.espDistance then
local ok, cframe, size = pcall(character.GetBoundingBox, character)
if not ok then
local rootPart = character:FindFirstChild("HumanoidRootPart")
if not rootPart then
return nil
end
cframe, size = rootPart.CFrame, Vector3.new(4, 5.5, 2)
end
local corners = {}
local x1, y1, x2, y2 = math.huge, math.huge, -math.huge, -math.huge
for i = 1, 8 do
local bits = i - 1
local ox = (bits % 2) * 2 - 1
local oy = (math.floor(bits / 2) % 2) * 2 - 1
local oz = math.floor(bits / 4) * 2 - 1
local sx, sy = project(cframe:PointToWorldSpace(Vector3.new(ox * size.X / 2, oy * size.Y / 2, oz * size.Z / 2)))
if not sx then
return nil
end
corners[i] = { sx, sy }
x1, y1, x2, y2 = math.min(x1, sx), math.min(y1, sy), math.max(x2, sx), math.max(y2, sy)
end
data.corners = corners
data.box = { x1, y1, x2, y2 }
data.feet = { (x1 + x2) / 2, y2 }
end
if flags.espHeadDot then
local head = character:FindFirstChild("Head")
if head then
local hx, hy = project(head.Position)
data.head = hx and { hx, hy } or nil
end
end
if flags.espSkeleton then
local bones = {}
for _, pair in ipairs(character:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES) do
local a, b = character:FindFirstChild(pair[1]), character:FindFirstChild(pair[2])
if a and b then
local ax, ay = project(a.Position)
local bx, by = project(b.Position)
if ax and bx then
bones[#bones + 1] = { ax, ay, bx, by }
end
end
end
data.bones = bones
end
return data
end
function ESP.Render(pool, data, flags, originX, originY, color)
color = color or ESP_COLOR
local line = pool.Line
local box = data.box
if flags.espBox and box then
local x1, y1, x2, y2 = box[1], box[2], box[3], box[4]
line(x1, y1, x2, y1, color)
line(x2, y1, x2, y2, color)
line(x2, y2, x1, y2, color)
line(x1, y2, x1, y1, color)
end
if flags.espBox3d and data.corners then
for _, edge in ipairs(BOX_EDGES) do
local a, b = data.corners[edge[1]], data.corners[edge[2]]
line(a[1], a[2], b[1], b[2], color)
end
end
if flags.espSkeleton and data.bones then
for _, bone in ipairs(data.bones) do
line(bone[1], bone[2], bone[3], bone[4], color)
end
end
if flags.espTracers and data.feet then
line(originX, originY, data.feet[1], data.feet[2], color)
end
if box then
local textColor = flags.espRainbow and color or WHITE
local centre = (box[1] + box[3]) / 2
if flags.espName and data.name then
pool.Text(data.name, centre, box[2] - 18, textColor, 14)
end
if flags.espDistance and data.distance then
pool.Text(string.format("[%d studs]", data.distance), centre, box[4] + 3, textColor, 12)
end
if flags.espHealth and data.health then
local barX = box[1] - 6
line(barX, box[2] - 1, barX, box[4] + 1, BLACK, 4)
line(barX, box[4], barX, box[4] - (box[4] - box[2]) * data.health, Color3.fromHSV(data.health * 0.33, 1, 1), 2)
end
end
if flags.espHeadDot and data.head then
pool.Dot(data.head[1], data.head[2], 3, color)
end
end
local function rainbowColor(speed)
return Color3.fromHSV((os.clock() * speed) % 1, 1, 1)
end
local espMain = espTab:AddSection("ESP", "Right")
espMain:AddToggle("ESP (players only)", { Default = false, Flag = "espEnabled" })
espMain:AddToggle("Team check", { Default = true, Flag = "espTeam" })
local espOptions = espTab:AddSection("ESP Settings", "Right")
local espToggles = {
espOptions:AddToggle("Tracers", { Default = false, Flag = "espTracers" }),
espOptions:AddToggle("Skeleton", { Default = false, Flag = "espSkeleton" }),
espOptions:AddToggle("Box", { Default = true, Flag = "espBox" }),
espOptions:AddToggle("3D Box", { Default = false, Flag = "espBox3d" }),
espOptions:AddToggle("Name", { Default = true, Flag = "espName" }),
espOptions:AddToggle("Health", { Default = true, Flag = "espHealth" }),
espOptions:AddToggle("Distance", { Default = true, Flag = "espDistance" }),
espOptions:AddToggle("Head Dot", { Default = false, Flag = "espHeadDot" }),
espOptions:AddToggle("Rainbow", { Default = false, Flag = "espRainbow" }),
}
espOptions:AddSlider("Max distance", { Min = 0, Max = 1000, Default = 0, Step = 10, Suffix = " studs", Flag = "espMaxDist" })
espOptions:AddNote("Max distance 0 = no limit. Rainbow also colours the chams.")
local chamsSection = espTab:AddSection("Chams", "Right")
chamsSection:AddToggle("Chams", { Default = false, Flag = "espChams" })
chamsSection:AddSlider("Fill transparency", { Min = 0, Max = 100, Default = 70, Step = 5, Suffix = "%", Flag = "espChamFill" })
chamsSection:AddSlider("Outline transparency", { Min = 0, Max = 100, Default = 0, Step = 5, Suffix = "%", Flag = "espChamOutline" })
chamsSection:AddToggle("Different color behind walls", { Default = true, Flag = "espChamWalls" })
chamsSection:AddToggle("Weapon chams", { Default = false, Flag = "espWeapon" })
chamsSection:AddNote("Behind walls uses a raycast from your camera to the target's root part each update -- pink/magenta means you can see them normally, red means a wall is between you and them.")
local previewSection = espTab:AddSection("ESP Preview", "Left")
local previewRow = previewSection:AddRow("Preview", 224)
previewRow.Label.Visible = false
local stage = new("Frame", {
Name = "Stage",
Size = UDim2.fromOffset(220, 200),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromScale(0.5, 0.5),
BackgroundColor3 = Theme.Pill,
ClipsDescendants = true,
}, previewRow.Frame)
corner(stage, 10)
stroke(stage, Theme.Stroke)
local function dummy(name, w, h, x, y, round)
local part = new("Frame", {
Name = name,
Size = UDim2.fromOffset(w, h),
AnchorPoint = Vector2.new(0.5, 0.5),
Position = UDim2.fromOffset(x, y),
BackgroundColor3 = Theme.Active,
}, stage)
corner(part, round)
end
dummy("DummyHead", 18, 18, 145, 48, 9)
dummy("DummyTorso", 28, 46, 145, 92, 6)
dummy("DummyArmL", 8, 40, 124, 94, 4)
dummy("DummyArmR", 8, 40, 166, 94, 4)
dummy("DummyLegL", 11, 56, 136, 142, 5)
dummy("DummyLegR", 11, 56, 154, 142, 5)
local previewPool = ShapePool(stage, false)
local function previewCorner(i)
local bits = i - 1
local right, top, back = bits % 2 == 1, math.floor(bits / 2) % 2 == 1, math.floor(bits / 4) == 1
return { (right and 178 or 112) + (back and 14 or 0), (top and 30 or 172) + (back and -10 or 0) }
end
local previewData = {
box = { 112, 30, 178, 172 },
feet = { 145, 172 },
corners = {},
bones = {
{ 145, 48, 145, 68 }, { 145, 68, 145, 112 },
{ 145, 70, 125, 92 }, { 125, 92, 118, 115 }, { 145, 70, 165, 92 }, { 165, 92, 172, 115 },
{ 145, 112, 135, 140 }, { 135, 140, 133, 168 }, { 145, 112, 155, 140 }, { 155, 140, 157, 168 },
},
name = "Player",
health = 0.75,
distance = 42,
head = { 145, 48 },
}
for i = 1, 8 do
previewData.corners[i] = previewCorner(i)
end
function ESP.DrawPreview()
previewPool.Begin()
ESP.Render(previewPool, previewData, Window.Flags, 110, 200)
previewPool.End()
end
for _, toggle in ipairs(espToggles) do
toggle:OnChanged(ESP.DrawPreview)
end
ESP.DrawPreview()
local espGui = new("ScreenGui", {
Name = "NeverloseEsp",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 4,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))
local worldPool = ShapePool(espGui, HAS_DRAWING)
ESP.NewPool = ShapePool
ESP.HasDrawing = HAS_DRAWING
ESP.Characters = Chars.List
local function isTarget(character, flags)
local owner = Chars.Owner(character)
return Chars.IsAlive(character, owner) and not (flags.espTeam and Chars.SameTeam(owner, character))
end
function ESP.Step()
local flags = Window.Flags
worldPool.Begin()
local camera = workspace.CurrentCamera
if flags.espEnabled and camera then
local size = camera.ViewportSize
local color = flags.espRainbow and rainbowColor(2) or ESP_COLOR
local maxDistance = flags.espMaxDist or 0
for _, character in ipairs(ESP.Characters()) do
if isTarget(character, flags) then
local data = ESP.Compute(camera, character, flags)
if data and not (maxDistance > 0 and data.distance and data.distance > maxDistance) then
ESP.Render(worldPool, data, flags, size.X / 2, size.Y, color)
end
end
end
end
worldPool.End()
end
local chamsCache, weaponCache = {}, {}
local lastChams = -math.huge
ESP.ChamsEvery = 0.05
local WALL_CHAM_COLOR = Color3.fromRGB(235, 60, 60)
local chamsVisibilityParams = RaycastParams.new()
chamsVisibilityParams.FilterType = Enum.RaycastFilterType.Exclude
-- wanted: [model] = { color = Color3, fill = 0..1, outline = 0..1 }
local function syncHighlights(cache, wanted)
for model, cfg in pairs(wanted) do
local hl = cache[model]
if not hl then
hl = Instance.new("Highlight")
hl.Name = "NeverloseChams"
hl.Adornee = model
hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
hl.Parent = model
cache[model] = hl
end
hl.FillColor, hl.OutlineColor = cfg.color, cfg.color
hl.FillTransparency, hl.OutlineTransparency = cfg.fill, cfg.outline
end
for model, hl in pairs(cache) do
if not wanted[model] then
hl:Destroy()
cache[model] = nil
end
end
end
-- True if nothing solid sits between the camera and the character's root part.
-- Only the character being tested and the local player's own character are excluded,
-- so other players' bodies still count as cover, same as real line of sight would.
local function isChamsVisible(camera, character)
local root = character:FindFirstChild("HumanoidRootPart") or character:FindFirstChild("Head")
if not root then
return true -- no root to aim the ray at: don't miscolor as "behind a wall"
end
chamsVisibilityParams.FilterDescendantsInstances = { character, LocalPlayer.Character }
local origin = camera.CFrame.Position
local result = workspace:Raycast(origin, root.Position - origin, chamsVisibilityParams)
return result == nil
end
function ESP.UpdateChams()
if os.clock() - lastChams < ESP.ChamsEvery then
return
end
lastChams = os.clock()
local flags = Window.Flags
local fill, outline = (flags.espChamFill or 70) / 100, (flags.espChamOutline or 0) / 100
local baseColor = flags.espRainbow and rainbowColor(2) or Color3.fromRGB(255, 0, 255)
local camera = workspace.CurrentCamera
local wanted = {}
if flags.espChams then
for _, character in ipairs(ESP.Characters()) do
if isTarget(character, flags) then
local visible = true
if flags.espChamWalls and camera then
local ok, result = pcall(isChamsVisible, camera, character)
visible = ok and result
end
wanted[character] = { color = visible and baseColor or WALL_CHAM_COLOR, fill = fill, outline = outline }
end
end
end
syncHighlights(chamsCache, wanted)
local weapons = {}
if flags.espWeapon and camera then
local weaponColor = flags.espRainbow and rainbowColor(2) or Color3.fromRGB(0, 255, 255)
for _, object in ipairs(camera:GetChildren()) do
if object:IsA("Model") and (string.find(object.Name, "Knife", 1, true) or object:FindFirstChild("Weapon")) then
weapons[object] = { color = weaponColor, fill = 0.5, outline = 0 }
end
end
end
syncHighlights(weaponCache, weapons)
end
Window.ESP = ESP
Window.EspPool = worldPool
local worldTab = tabs[4]
local Lighting = game:GetService("Lighting")
local playerGui = LocalPlayer:WaitForChild("PlayerGui")
local World = {}
local saved = {}
local lighting = worldTab:AddSection("Lighting", "Left")
lighting:AddToggle("Fullbright", { Default = false, Flag = "worldFullbright" })
lighting:AddToggle("Anti Fog", { Default = false, Flag = "worldNoFog" })
lighting:AddSelector("Time", { Options = { "Game", "Day", "Night" }, Default = "Game", Flag = "worldTime" })
lighting:AddNote("Game leaves the time alone. Day and Night set it for you only.")
local christmas = worldTab:AddSection("Christmas", "Left")
christmas:AddToggle("Christmas-ify", { Default = false, Flag = "worldXmas" })
christmas:AddSlider("Snow amount", { Min = 10, Max = 150, Default = 60, Step = 10, Flag = "worldSnow" })
christmas:AddNote("Red and green lighting, a warm tint and snow falling over your screen. Only you see it.")
local camera = worldTab:AddSection("Camera", "Right")
camera:AddToggle("Field of View", { Default = false, Flag = "worldFovOn" })
camera:AddSlider("FOV", { Min = 30, Max = 120, Default = 90, Flag = "worldFov" })
local effects = worldTab:AddSection("Effects", "Right")
effects:AddToggle("Anti Flashbang", { Default = false, Flag = "worldNoFlash" })
function World.Step()
local flags = Window.Flags
local want = {}
local function set(object, property, value)
want[object] = want[object] or {}
want[object][property] = value
end
if flags.worldFullbright then
set(Lighting, "Brightness", 2)
set(Lighting, "Ambient", Color3.new(1, 1, 1))
set(Lighting, "OutdoorAmbient", Color3.new(1, 1, 1))
set(Lighting, "GlobalShadows", false)
end
if flags.worldNoFog then
set(Lighting, "FogStart", 1000000)
set(Lighting, "FogEnd", 1000000)
for _, child in ipairs(Lighting:GetChildren()) do
if child:IsA("Atmosphere") then
set(child, "Density", 0)
set(child, "Haze", 0)
end
end
end
if flags.worldXmas then
set(Lighting, "ColorShift_Top", Color3.fromRGB(255, 120, 120))
set(Lighting, "ColorShift_Bottom", Color3.fromRGB(120, 255, 140))
end
if flags.worldTime == "Day" then
set(Lighting, "ClockTime", 14)
elseif flags.worldTime == "Night" then
set(Lighting, "ClockTime", 0)
end
local cam = workspace.CurrentCamera
if flags.worldFovOn and cam then
set(cam, "FieldOfView", flags.worldFov or 90)
end
for object, props in pairs(want) do
saved[object] = saved[object] or {}
for property, value in pairs(props) do
if saved[object][property] == nil then
saved[object][property] = object[property]
end
if object[property] ~= value then
object[property] = value
end
end
end
for object, props in pairs(saved) do
for property, original in pairs(props) do
if not (want[object] and want[object][property] ~= nil) then
object[property] = original
props[property] = nil
end
end
if next(props) == nil then
saved[object] = nil
end
end
end
local snowGui = new("ScreenGui", {
Name = "NeverloseSnow",
ResetOnSpawn = false,
IgnoreGuiInset = true,
DisplayOrder = 3,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, playerGui)
local flakes = {}
local tint
function World.StepSnow(dt)
local flags = Window.Flags
local on = flags.worldXmas == true
if on and not tint then
tint = Instance.new("ColorCorrectionEffect")
tint.Name = "NeverloseChristmas"
tint.TintColor = Color3.fromRGB(255, 238, 240)
tint.Saturation = 0.15
tint.Contrast = 0.05
tint.Parent = Lighting
elseif not on and tint then
tint:Destroy()
tint = nil
end
local amount = on and (flags.worldSnow or 60) or 0
while #flakes < amount do
local size = math.random(3, 7)
local flake = new("Frame", {
Name = "Flake",
Size = UDim2.fromOffset(size, size),
BackgroundColor3 = Color3.new(1, 1, 1),
BackgroundTransparency = 0.15,
}, snowGui)
corner(flake, size)
flakes[#flakes + 1] = { Frame = flake, X = math.random(), Y = math.random(), Speed = 0.06 + size * 0.02, Phase = math.random() * 6.28 }
end
local now = os.clock()
for i, flake in ipairs(flakes) do
local show = i <= amount
flake.Frame.Visible = show
if show then
flake.Y = flake.Y + flake.Speed * (dt or 1 / 60)
if flake.Y > 1.02 then
flake.Y, flake.X = -0.02, math.random()
end
local x = flake.X + math.sin(now * 0.8 + flake.Phase) * 0.012
flake.Frame.Position = UDim2.fromScale(x, flake.Y)
end
end
end
local lastFlashCheck = -math.huge
function World.ClearFlash()
if not Window.Flags.worldNoFlash or os.clock() - lastFlashCheck < World.FlashEvery then
return
end
lastFlashCheck = os.clock()
for _, name in ipairs({ "FlashbangEffect" }) do
local gui = playerGui:FindFirstChild(name)
if gui then
gui:Destroy()
end
end
for _, child in ipairs(Lighting:GetChildren()) do
if string.find(string.lower(child.Name), "flashbang", 1, true) then
child:Destroy()
end
end
end
World.FlashEvery = 0.2
Window.World = World
RunService.RenderStepped:Connect(function(dt)
local ok, err = pcall(Aim.Step, dt)
if not ok then
warn("[Aim] " .. tostring(err))
end
ok, err = pcall(ESP.Step)
if not ok then
warn("[ESP] " .. tostring(err))
end
ok, err = pcall(ESP.UpdateChams)
if not ok then
warn("[ESP] " .. tostring(err))
end
ok, err = pcall(World.Step)
if not ok then
warn("[World] " .. tostring(err))
end
ok, err = pcall(World.StepSnow, dt)
if not ok then
warn("[World] " .. tostring(err))
end
ok, err = pcall(World.ClearFlash)
if not ok then
warn("[World] " .. tostring(err))
end
end)
local account = settingsTab:AddSection("Account", "Left")
local about = settingsTab:AddSection("About", "Right")
local statusInfo, expiresInfo, keyInfo
local function maskKey(key)
if not key or key == "" then
return "None"
end
if #key <= 14 then
return key
end
return string.sub(key, 1, 5) .. "…" .. string.sub(key, -4)
end
local function refreshAccount()
local tier = KeySystem.Tier
statusInfo:Set(tier, Theme.TierColors[tier])
local days = KeySystem.Expires and daysLeft(KeySystem.Expires)
expiresInfo:Set(days and ("in " .. days .. (days == 1 and " day" or " days")) or "Never")
keyInfo:Set(maskKey(KeySystem.Key))
Window:SetTier(tier, tierDetail())
end
if KEY_SETTINGS.Enabled then
account:AddSelector("Version", {
Options = { "Free", "Premium" },
Default = KeySystem.Mode,
Flag = "version",
Callback = function(option)
if option == "Free" then
KeySystem.UseFree()
refreshAccount()
return true
end
if KeySystem.UseSavedPremium() then
refreshAccount()
return true
end
Window.Busy = true
local result = KeySystem.Prompt(false)
Window.Busy = false
refreshAccount()
return result == "premium"
end,
})
end
statusInfo = account:AddInfo("Status", "")
expiresInfo = account:AddInfo("Expires", "")
keyInfo = account:AddInfo("Key", "")
account:AddNote(KEY_SETTINGS.Enabled
and ("Free uses " .. KEY_SETTINGS.FreeKey .. " by itself. Premium asks for your key.")
or "The key system is off, so everything is unlocked.")
refreshAccount()
local SETTINGS_FILE = "NeverloseSettings.json"
local SKIP = { version = true, language = true, configSlot = true, configAutoLoad = true }
local Config = {}
local function canUseFiles()
return type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end
local function readJson(name)
if not canUseFiles() then
return nil
end
local ok, data = pcall(function()
if isfile(name) then
return game:GetService("HttpService"):JSONDecode(readfile(name))
end
end)
return ok and type(data) == "table" and data or nil
end
local function writeJson(name, data)
return canUseFiles() and pcall(function()
writefile(name, game:GetService("HttpService"):JSONEncode(data))
end)
end
local function isEnumItem(v)
return type(v) == "userdata" or (type(v) == "table" and v.EnumType ~= nil)
end
function Config.File(slot)
return "NeverloseConfig_" .. string.gsub(slot, "%s", "") .. ".json"
end
function Config.Encode()
local data = {}
for flag in pairs(Window.Controls) do
local value = Window.Flags[flag]
if not SKIP[flag] and value ~= nil then
data[flag] = isEnumItem(value) and { enum = tostring(value.EnumType), name = value.Name } or value
end
end
return data
end
function Config.Apply(data)
local applied = 0
for flag, value in pairs(data) do
local control = Window.Controls[flag]
if control and not SKIP[flag] then
if type(value) == "table" and value.enum then
local ok, item = pcall(function()
return Enum[value.enum][value.name]
end)
value = ok and item or nil
end
if value ~= nil and pcall(control.Set, control, value) then
applied += 1
end
end
end
return applied
end
function Config.Save(slot)
if not canUseFiles() then
return false, "Your executor can't save files"
end
if not writeJson(Config.File(slot), Config.Encode()) then
return false, "Couldn't write the file"
end
return true, "Saved to " .. slot
end
function Config.Load(slot)
if not canUseFiles() then
return false, "Your executor can't read files"
end
local data = readJson(Config.File(slot))
if not data then
return false, slot .. " is empty"
end
return true, "Loaded " .. slot .. " (" .. Config.Apply(data) .. " settings)"
end
function Config.Reset()
local count = 0
for flag, control in pairs(Window.Controls) do
if not SKIP[flag] and pcall(control.Set, control, control.Default) then
count += 1
end
end
return true, "Reset " .. count .. " settings"
end
local savedSettings = readJson(SETTINGS_FILE) or {}
local function saveSettings()
writeJson(SETTINGS_FILE, {
slot = Window.Flags.configSlot,
autoLoad = Window.Flags.configAutoLoad == true,
language = Window.Flags.language,
})
end
local config = settingsTab:AddSection("Config", "Left")
local slotSelector = config:AddSelector("Slot", {
Options = { "Slot 1", "Slot 2", "Slot 3" },
Default = table.find({ "Slot 1", "Slot 2", "Slot 3" }, savedSettings.slot) and savedSettings.slot or "Slot 1",
Flag = "configSlot",
})
local configStatus
local function report(ok, message)
configStatus:Set(message, ok and Theme.Status.Functional or Theme.Danger)
end
config:AddButton("Save config", { Callback = function()
report(Config.Save(Window.Flags.configSlot))
end })
config:AddButton("Load config", { Callback = function()
report(Config.Load(Window.Flags.configSlot))
end })
config:AddButton("Reset to defaults", { Callback = function()
report(Config.Reset())
end })
local autoLoad = config:AddToggle("Auto load on start", { Default = savedSettings.autoLoad == true, Flag = "configAutoLoad" })
configStatus = config:AddInfo("Result", "")
config:AddNote("A config keeps every toggle, slider, choice and key. The version (Free / Premium) and the language are not part of it.")
slotSelector:OnChanged(saveSettings)
autoLoad:OnChanged(saveSettings)
Window.Config = Config
Window.StartupConfig = function()
if Window.Flags.configAutoLoad then
Config.Load(Window.Flags.configSlot)
end
end
local TRANSLATIONS = {
{ "Aim", "Mira", "Apuntar", "Zielen", "Visée", "Mira" },
{ "Visual", "Visivo", "Visual", "Visuell", "Visuel", "Visual" },
{ "Customize", "Personalizza", "Personalizar", "Anpassen", "Personnaliser", "Personalizar" },
{ "World", "Mondo", "Mundo", "Welt", "Monde", "Mundo" },
{ "Settings", "Impostazioni", "Ajustes", "Einstellungen", "Paramètres", "Configurações" },
{ "Features", "Funzioni", "Funciones", "Funktionen", "Fonctions", "Recursos" },
{ "Common", "Comune", "Común", "Allgemein", "Général", "Geral" },
{ "Targeting", "Bersagli", "Objetivos", "Zielauswahl", "Ciblage", "Alvos" },
{ "ESP Settings", "Impostazioni ESP", "Ajustes de ESP", "ESP-Einstellungen", "Réglages ESP", "Configurações do ESP" },
{ "ESP Preview", "Anteprima ESP", "Vista previa ESP", "ESP-Vorschau", "Aperçu ESP", "Pré-visualização do ESP" },
{ "Account", "Account", "Cuenta", "Konto", "Compte", "Conta" },
{ "About", "Info", "Acerca de", "Info", "À propos", "Sobre" },
{ "Config", "Configurazione", "Configuración", "Konfiguration", "Configuration", "Configuração" },
{ "Language", "Lingua", "Idioma", "Sprache", "Langue", "Idioma" },
{ "Lighting", "Illuminazione", "Iluminación", "Beleuchtung", "Éclairage", "Iluminação" },
{ "Camera", "Fotocamera", "Cámara", "Kamera", "Caméra", "Câmera" },
{ "Effects", "Effetti", "Efectos", "Effekte", "Effets", "Efeitos" },
{ "Christmas", "Natale", "Navidad", "Weihnachten", "Noël", "Natal" },
{ "Main", "Principale", "Principal", "Haupt", "Principal", "Principal" },
{ "Preview", "Anteprima", "Vista previa", "Vorschau", "Aperçu", "Pré-visualização" },
{ "Enabled", "Attivo", "Activado", "Aktiv", "Activé", "Ativado" },
{ "Aim key", "Tasto mira", "Tecla de apuntado", "Zieltaste", "Touche de visée", "Tecla de mira" },
{ "Aim part", "Parte da mirare", "Parte a apuntar", "Zielteil", "Partie visée", "Parte da mira" },
{ "Aimbot Targeting", "Bersaglio Aimbot", "Objetivo del aimbot", "Aimbot-Ziel", "Cible de l'aimbot", "Alvo do aimbot" },
{ "Anti Fog", "Anti nebbia", "Anti niebla", "Kein Nebel", "Anti-brouillard", "Anti neblina" },
{ "Any", "Qualsiasi", "Cualquiera", "Beliebig", "Tous", "Qualquer" },
{ "Auto load on start", "Carica all'avvio", "Cargar al iniciar", "Beim Start laden", "Charger au démarrage", "Carregar ao iniciar" },
{ "Body", "Corpo", "Cuerpo", "Körper", "Corps", "Corpo" },
{ "Box", "Riquadro", "Caja", "Box", "Boîte", "Caixa" },
{ "3D Box", "Riquadro 3D", "Caja 3D", "3D-Box", "Boîte 3D", "Caixa 3D" },
{ "Build", "Versione", "Compilación", "Build", "Version", "Versão" },
{ "Christmas-ify", "Natalizza", "Navideñizar", "Weihnachtlich", "Mode Noël", "Natalizar" },
{ "Close", "Vicino", "Cerca", "Nah", "Proche", "Perto" },
{ "Day", "Giorno", "Día", "Tag", "Jour", "Dia" },
{ "Night", "Notte", "Noche", "Nacht", "Nuit", "Noite" },
{ "Game", "Gioco", "Juego", "Spiel", "Jeu", "Jogo" },
{ "Device", "Dispositivo", "Dispositivo", "Gerät", "Appareil", "Dispositivo" },
{ "Distance", "Distanza", "Distancia", "Entfernung", "Distance", "Distância" },
{ "Distance limit", "Limite distanza", "Límite de distancia", "Entfernungslimit", "Limite de distance", "Limite de distância" },
{ "ESP (players only)", "ESP (solo giocatori)", "ESP (solo jugadores)", "ESP (nur Spieler)", "ESP (joueurs seulement)", "ESP (somente jogadores)" },
{ "Expires", "Scade", "Caduca", "Läuft ab", "Expire", "Expira" },
{ "Far", "Lontano", "Lejos", "Fern", "Loin", "Longe" },
{ "Field of View", "Campo visivo", "Campo de visión", "Sichtfeld", "Champ de vision", "Campo de visão" },
{ "Fill transparency", "Trasparenza riempimento", "Transparencia del relleno", "Füllungstransparenz", "Transparence du remplissage", "Transparência do preenchimento" },
{ "Outline transparency", "Trasparenza contorno", "Transparencia del contorno", "Konturtransparenz", "Transparence du contour", "Transparência do contorno" },
{ "Fullbright", "Luminosità massima", "Brillo máximo", "Volle Helligkeit", "Luminosité max", "Brilho máximo" },
{ "Head", "Testa", "Cabeza", "Kopf", "Tête", "Cabeça" },
{ "Head Dot", "Punto testa", "Punto en la cabeza", "Kopfpunkt", "Point sur la tête", "Ponto na cabeça" },
{ "Health", "Salute", "Salud", "Leben", "Santé", "Vida" },
{ "Key", "Chiave", "Clave", "Schlüssel", "Clé", "Chave" },
{ "Key mode", "Modalità tasto", "Modo de tecla", "Tastenmodus", "Mode de touche", "Modo da tecla" },
{ "Keybind", "Tasto", "Tecla", "Taste", "Touche", "Tecla" },
{ "Toggle", "Interruttore", "Alternar", "Umschalten", "Bascule", "Alternar" },
{ "Load config", "Carica configurazione", "Cargar configuración", "Konfig laden", "Charger la config", "Carregar configuração" },
{ "Save config", "Salva configurazione", "Guardar configuración", "Konfig speichern", "Enregistrer la config", "Salvar configuração" },
{ "Reset to defaults", "Ripristina predefiniti", "Restablecer valores", "Auf Standard zurücksetzen", "Réinitialiser", "Restaurar padrões" },
{ "Max distance", "Distanza massima", "Distancia máxima", "Max. Entfernung", "Distance max", "Distância máx" },
{ "Mobile", "Cellulare", "Móvil", "Handy", "Mobile", "Celular" },
{ "Name", "Nome", "Nombre", "Name", "Nom", "Nome" },
{ "Never", "Mai", "Nunca", "Nie", "Jamais", "Nunca" },
{ "Player", "Giocatore", "Jugador", "Spieler", "Joueur", "Jogador" },
{ "Player name (empty = anyone)", "Nome giocatore (vuoto = tutti)", "Nombre del jugador (vacío = cualquiera)", "Spielername (leer = alle)", "Nom du joueur (vide = tous)", "Nome do jogador (vazio = qualquer)" },
{ "Rainbow", "Arcobaleno", "Arcoíris", "Regenbogen", "Arc-en-ciel", "Arco-íris" },
{ "Result", "Risultato", "Resultado", "Ergebnis", "Résultat", "Resultado" },
{ "Show FOV circle", "Mostra cerchio FOV", "Mostrar círculo FOV", "FOV-Kreis anzeigen", "Afficher le cercle FOV", "Mostrar círculo de FOV" },
{ "Skeleton", "Scheletro", "Esqueleto", "Skelett", "Squelette", "Esqueleto" },
{ "Smoothness", "Fluidità", "Suavidad", "Glättung", "Fluidité", "Suavidade" },
{ "Snow amount", "Quantità neve", "Cantidad de nieve", "Schneemenge", "Quantité de neige", "Quantidade de neve" },
{ "Status", "Stato", "Estado", "Status", "Statut", "Status" },
{ "Team check", "Controllo squadra", "Comprobar equipo", "Teamprüfung", "Vérif. d'équipe", "Checar time" },
{ "Time", "Ora", "Hora", "Zeit", "Heure", "Hora" },
{ "Tracers", "Tracciati", "Trazadores", "Tracer", "Traceurs", "Rastros" },
{ "Version", "Versione", "Versión", "Version", "Version", "Versão" },
{ "Weapon chams", "Chams arma", "Chams de arma", "Waffen-Chams", "Chams d'arme", "Chams da arma" },
{ "0 snaps straight onto the target. Higher is slower and looks more natural.", "0 scatta subito sul bersaglio. Più alto è più lento e più naturale.", "0 salta directo al objetivo. Más alto es más lento y más natural.", "0 springt direkt aufs Ziel. Höher ist langsamer und wirkt natürlicher.", "0 se cale directement sur la cible. Plus c'est haut, plus c'est lent et naturel.", "0 vai direto ao alvo. Quanto maior, mais lento e natural." },
{ "A config keeps every toggle, slider, choice and key. The version (Free / Premium) and the language are not part of it.", "Una configurazione salva ogni interruttore, slider, scelta e tasto. La versione (Free / Premium) e la lingua non ne fanno parte.", "Una configuración guarda cada interruptor, control deslizante, opción y tecla. La versión (Free / Premium) y el idioma no forman parte.", "Eine Konfiguration speichert jeden Schalter, Regler, jede Auswahl und Taste. Version (Free / Premium) und Sprache gehören nicht dazu.", "Une config conserve chaque interrupteur, curseur, choix et touche. La version (Free / Premium) et la langue n'en font pas partie.", "Uma configuração guarda cada interruptor, controle deslizante, escolha e tecla. A versão (Free / Premium) e o idioma não fazem parte." },
{ "Changes the menu text right away. Your choice is remembered.", "Cambia subito il testo del menu. La scelta viene ricordata.", "Cambia el texto del menú al instante. Tu elección se recuerda.", "Ändert den Menütext sofort. Deine Wahl wird gespeichert.", "Change le texte du menu immédiatement. Ton choix est mémorisé.", "Muda o texto do menu na hora. Sua escolha é lembrada." },
{ "Close only aims at players nearer than the limit, Far only at players farther than it. Any ignores distance.", "Vicino mira solo i giocatori più vicini del limite, Lontano solo quelli più lontani. Qualsiasi ignora la distanza.", "Cerca solo apunta a jugadores más cerca del límite, Lejos solo a los más lejos. Cualquiera ignora la distancia.", "Nah zielt nur auf Spieler näher als das Limit, Fern nur auf weiter entfernte. Beliebig ignoriert die Entfernung.", "Proche vise seulement les joueurs plus près que la limite, Loin ceux plus éloignés. Tous ignore la distance.", "Perto mira só em jogadores mais perto que o limite, Longe só nos mais distantes. Qualquer ignora a distância." },
{ "Free uses NeverLose-FREE by itself. Premium asks for your key.", "Free usa NeverLose-FREE da solo. Premium chiede la tua chiave.", "Free usa NeverLose-FREE por sí solo. Premium pide tu clave.", "Free nutzt NeverLose-FREE von allein. Premium fragt nach deinem Schlüssel.", "Free utilise NeverLose-FREE tout seul. Premium demande ta clé.", "Free usa NeverLose-FREE sozinho. Premium pede a sua chave." },
{ "Game leaves the time alone. Day and Night set it for you only.", "Gioco non tocca l'ora. Giorno e Notte la impostano solo per te.", "Juego no toca la hora. Día y Noche la ajustan solo para ti.", "Spiel lässt die Zeit in Ruhe. Tag und Nacht gelten nur für dich.", "Jeu ne touche pas à l'heure. Jour et Nuit ne s'appliquent qu'à toi.", "Jogo não mexe na hora. Dia e Noite valem só para você." },
{ "Max distance 0 = no limit. Rainbow also colours the chams.", "Distanza massima 0 = nessun limite. Arcobaleno colora anche i chams.", "Distancia máxima 0 = sin límite. Arcoíris también colorea los chams.", "Max. Entfernung 0 = kein Limit. Regenbogen färbt auch die Chams.", "Distance max 0 = aucune limite. Arc-en-ciel colore aussi les chams.", "Distância máx 0 = sem limite. Arco-íris também colore os chams." },
{ "Red and green lighting, a warm tint and snow falling over your screen. Only you see it.", "Luci rosse e verdi, una tinta calda e neve che cade sullo schermo. Solo tu la vedi.", "Luces rojas y verdes, un tono cálido y nieve cayendo sobre tu pantalla. Solo tú lo ves.", "Rotes und grünes Licht, ein warmer Farbton und Schnee über deinem Bildschirm. Nur du siehst es.", "Éclairage rouge et vert, teinte chaude et neige qui tombe sur ton écran. Toi seul la vois.", "Luz vermelha e verde, um tom quente e neve caindo na sua tela. Só você vê." },
{ "The FOV circle is the area around the centre of your screen that is checked for targets. A smaller circle only considers targets close to your crosshair. A larger circle considers targets farther away.", "Il cerchio FOV è l'area attorno al centro dello schermo in cui si cercano i bersagli. Un cerchio più piccolo considera solo i bersagli vicini al mirino. Un cerchio più grande considera anche quelli più lontani.", "El círculo FOV es el área alrededor del centro de la pantalla donde se buscan objetivos. Un círculo más pequeño solo considera objetivos cercanos a tu mira. Uno más grande considera objetivos más lejanos.", "Der FOV-Kreis ist der Bereich um die Bildschirmmitte, in dem nach Zielen gesucht wird. Ein kleinerer Kreis berücksichtigt nur Ziele nahe am Fadenkreuz. Ein größerer auch weiter entfernte.", "Le cercle FOV est la zone autour du centre de l'écran où les cibles sont recherchées. Un petit cercle ne considère que les cibles proches du viseur. Un grand cercle considère aussi les cibles plus éloignées.", "O círculo FOV é a área ao redor do centro da tela onde os alvos são procurados. Um círculo menor considera só alvos perto da mira. Um maior considera alvos mais distantes." },
}
local LANGUAGE_COLUMN = { Italiano = 2, ["Español"] = 3, Deutsch = 4, ["Français"] = 5, ["Português"] = 6 }
local shownText, shownHint = {}, {}
function Window:SetLanguage(lang)
local column = LANGUAGE_COLUMN[lang]
local map = {}
if column then
for _, row in ipairs(TRANSLATIONS) do
map[string.lower(row[1])] = row[column]
end
end
local function translate(text)
local found = map[string.lower(text)]
if not found then
return text
end
if text == string.upper(text) and text ~= string.lower(text) then
found = string.upper(found)
end
return found
end
local function update(object, property, record)
local current = object[property]
local record_ = record[object]
local original = (record_ and current == record_.Shown) and record_.Original or current
local out = translate(original)
if current ~= out then
object[property] = out
end
record[object] = { Original = original, Shown = out }
end
local function walk(parent)
for _, child in ipairs(parent:GetChildren()) do
if child:IsA("TextLabel") or child:IsA("TextButton") then
update(child, "Text", shownText)
elseif child:IsA("TextBox") then
update(child, "PlaceholderText", shownHint)
end
walk(child)
end
end
walk(self.Gui)
end
local language = settingsTab:AddSection("Language", "Right")
local languageSelector = language:AddSelector("Language", {
Options = { "English", "Italiano", "Español", "Deutsch", "Français", "Português" },
Default = savedSettings.language or "English",
Flag = "language",
})
language:AddNote("Changes the menu text right away. Your choice is remembered.")
languageSelector:OnChanged(function(lang)
Window:SetLanguage(lang)
saveSettings()
end)
about:AddInfo("Game", HUB_NAME)
about:AddInfo("Build", "1.0")
about:AddInfo("Device", IS_TOUCH and "Mobile" or "PC")
end)
step(1, "Ready")
task.wait(0.2)
Window.StartupConfig()
Window:SetLanguage(Window.Flags.language)
Window.Busy = false
Window:PlayIntro()
Window:SetVisible(true, "pop")
loader:Close()
--rate Ur Lines Yaya

--Atanas=They call me Brother of hot sisters

--Seikoso"im John Nullfire

--Cookiemonster= im gonna draw my gun if u skid X2

--Shandabomb=Who are you

--Deco= i like neverlose yey

--Yuri= furry (whaa)

--Sillycapybara= im so silly 🤣🤣🤣😂


--Therat55 Is a rat


--Beebit1(me)=Zzzzzz

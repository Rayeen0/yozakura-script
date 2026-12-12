local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local CG = game:GetService("CoreGui")
local RunSvc = game:FindFirstChildOfClass("RunService") or game:GetService("RunService")

local plr = Players.LocalPlayer
if not plr then return end

local pGui = plr:FindFirstChildOfClass("PlayerGui") or plr:WaitForChild("PlayerGui", 5)
local GUI_NAME = "ZoneSpeedGui"
local CFG_FILE = "ZoneSpeedGui_Config.json"
local CFG_KEY = "__ZoneSpeedGuiSavedConfig"
local SAKURA_IMG = "rbxassetid://10586979345"

for _, parentObj in ipairs({ pGui, CG }) do
	if parentObj then
		local prev = parentObj:FindFirstChild(GUI_NAME)
		if prev then pcall(function() prev:Destroy() end) end
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if not pcall(function() gui.Parent = pGui end) or not gui.Parent then
	pcall(function() gui.Parent = CG end)
end

local espFolder = Instance.new("Folder")
espFolder.Name = "EspOverlay"
espFolder.Parent = gui

-- Palet Yozakura (Malam Gelap + Sakura Pink + Ivory)
local COL = {
	bgMain = Color3.fromRGB(16, 13, 21),
	bgCard = Color3.fromRGB(27, 20, 33),
	bgBtn = Color3.fromRGB(39, 28, 46),
	borderSakura = Color3.fromRGB(244, 167, 192),
	borderRose = Color3.fromRGB(142, 76, 104),
	textMain = Color3.fromRGB(255, 245, 249),
	textMuted = Color3.fromRGB(205, 179, 192),
	sakura = Color3.fromRGB(249, 168, 212),
	on = Color3.fromRGB(34, 197, 94),
	pinkAccent = Color3.fromRGB(219, 112, 165),
	red = Color3.fromRGB(225, 29, 72),
	crim = Color3.fromRGB(255, 55, 85),
	pol = Color3.fromRGB(56, 165, 255),
	civ = Color3.fromRGB(255, 255, 255),
	knock = Color3.fromRGB(168, 162, 178),
	outline = Color3.fromRGB(14, 10, 18),
	hpHi = Color3.fromRGB(74, 222, 128),
	hpMid = Color3.fromRGB(251, 191, 36),
	hpLo = Color3.fromRGB(244, 63, 94),
}

local ST = {
	mult = 1.0,
	noclip = false,
	vehNoclip = false,
	vehBulletPass = false,
	dmg50 = false,
	antiLock = false,
	aim = false,
	silent = false,
	rmb = false,
	snap = true,
	wall = true,
	skipKnock = true,
	lead = false,
	drop = false,
	fov = 140,
	aimY = 0.0,
	esp = true,
	espDist = 250,
	fig = true,
	nameTag = true,
	lockedPlr = nil,
	aimPt = nil,
	silentPt = nil,
	scanned = false,
	hookMsg = "Silent Hook: Idle",
	zone = nil,
	jitter = false,
	lastSpeed = "",
	lastAim = "",
}

local CACHE = {
	noclipParts = {},
	vehOrig = setmetatable({}, { __mode = "k" }),
	vehPass = setmetatable({}, { __mode = "k" }),
	vehParts = {},
	dmgOrig = {},
	hooks = {},
	velMap = setmetatable({}, { __mode = "k" }),
	vis = {},
	side = {},
	visuals = {},
	petals = {},
}

local RAY = {
	aim = RaycastParams.new(),
	aimFilter = {},
	ground = RaycastParams.new(),
	groundFilter = {},
}
RAY.aim.FilterType = Enum.RaycastFilterType.Exclude
RAY.ground.FilterType = Enum.RaycastFilterType.Exclude

local function lerpNum(a, b, t) return a + ((b - a) * t) end
local function lerpAng(a, b, t)
	local d = ((b - a + 180) % 360) - 180
	return a + (d * t)
end
local function r1(n)
	if typeof(n) ~= "number" or n ~= n then return 0.0 end
	return (n >= 0 and math.floor((n * 10) + 0.5) or math.ceil((n * 10) - 0.5)) / 10
end
local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o, c, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = c
	s.Thickness = th or 1
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
end
local function grad(o, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(1, c2) })
	g.Rotation = rot or 90
	g.Parent = o
end
local function setVis(o, v)
	if o then pcall(function() if o.Visible ~= v then o.Visible = v end end) end
end
local function styleBtn(b, bg, sz)
	if not b then return end
	b.BackgroundColor3 = bg
	b.TextColor3 = COL.textMain
	b.TextSize = sz or 11
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	corner(b, 6)
	stroke(b, COL.borderSakura, 1, 0.68)
end
local function onClick(b, fn)
	if b and typeof(b.MouseButton1Click) == "RBXScriptSignal" then
		b.MouseButton1Click:Connect(function() pcall(fn) end)
	end
end

local function makeCard(name, parent, x, y, w, h, kanji, label, acc)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.new(0, w, 0, h)
	f.Position = UDim2.new(0, x, 0, y)
	f.BackgroundColor3 = COL.bgCard
	f.BackgroundTransparency = 0.14
	f.BorderSizePixel = 0
	f.ZIndex = 12
	f.Parent = parent
	corner(f, 8)
	stroke(f, COL.borderRose, 1, 0.25)
	grad(f, Color3.fromRGB(38, 26, 46), Color3.fromRGB(20, 15, 26), 135)

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 3, 0, 14)
	bar.Position = UDim2.new(0, 8, 0, 8)
	bar.BackgroundColor3 = acc or COL.sakura
	bar.BorderSizePixel = 0
	bar.ZIndex = 13
	bar.Parent = f
	corner(bar, 2)

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -24, 0, 18)
	t.Position = UDim2.new(0, 16, 0, 6)
	t.BackgroundTransparency = 1
	t.Text = kanji .. "  •  " .. string.upper(label)
	t.TextColor3 = acc or COL.sakura
	t.TextSize = 10
	t.Font = Enum.Font.GothamBlack
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 13
	t.Parent = f

	local div = Instance.new("Frame")
	div.Size = UDim2.new(1, -16, 0, 1)
	div.Position = UDim2.new(0, 8, 0, 26)
	div.BackgroundColor3 = COL.borderSakura
	div.BackgroundTransparency = 0.68
	div.BorderSizePixel = 0
	div.ZIndex = 13
	div.Parent = f
	return f
end

local PANEL_W, PANEL_H = 766, 446
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, PANEL_W, 0, PANEL_H)
mainFrame.Position = UDim2.new(0, 20, 0.5, -(PANEL_H * 0.5))
mainFrame.BackgroundColor3 = COL.bgMain
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Visible = true
mainFrame.ZIndex = 10
mainFrame.Parent = gui
corner(mainFrame, 11)
stroke(mainFrame, COL.borderSakura, 1.35, 0.15)
grad(mainFrame, Color3.fromRGB(28, 18, 34), Color3.fromRGB(13, 10, 18), 115)

local sakuraBg = Instance.new("ImageLabel")
sakuraBg.Name = "SakuraTreeBackground"
sakuraBg.Size = UDim2.new(1, 0, 1, 0)
sakuraBg.BackgroundTransparency = 1
sakuraBg.Image = SAKURA_IMG
sakuraBg.ImageColor3 = Color3.fromRGB(255, 196, 218)
sakuraBg.ImageTransparency = 0.72
sakuraBg.ScaleType = Enum.ScaleType.Crop
sakuraBg.ZIndex = 10
sakuraBg.Parent = mainFrame
corner(sakuraBg, 11)

local sakuraTint = Instance.new("Frame")
sakuraTint.Name = "SakuraTintOverlay"
sakuraTint.Size = UDim2.new(1, 0, 1, 0)
sakuraTint.BackgroundColor3 = Color3.fromRGB(22, 14, 28)
sakuraTint.BackgroundTransparency = 0.42
sakuraTint.BorderSizePixel = 0
sakuraTint.ZIndex = 11
sakuraTint.Parent = mainFrame
corner(sakuraTint, 11)

local petalsLayer = Instance.new("Frame")
petalsLayer.Name = "SakuraPetals"
petalsLayer.Size = UDim2.new(1, 0, 1, 0)
petalsLayer.BackgroundTransparency = 1
petalsLayer.ZIndex = 11
petalsLayer.Parent = mainFrame

for i = 1, 12 do
	local p = Instance.new("Frame")
	local sz = (i % 3) + 5
	p.Size = UDim2.new(0, sz + 2, 0, sz)
	p.Position = UDim2.new(0, (i * 61) % (PANEL_W - 24), 0, (i * 43) % PANEL_H)
	p.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(251, 182, 206) or Color3.fromRGB(255, 228, 238)
	p.BackgroundTransparency = 0.45
	p.Rotation = (i * 29) % 360
	p.BorderSizePixel = 0
	p.ZIndex = 11
	p.Parent = petalsLayer
	corner(p, 999)
	CACHE.petals[i] = { f = p, x = p.Position.X.Offset, y = p.Position.Y.Offset, vy = 18 + (i * 2), amp = 10 + (i % 4) * 3, ph = i * 0.85, rot = (i % 2 == 0 and 1 or -1) * (35 + i * 3) }
end

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, -16, 0, 50)
header.Position = UDim2.new(0, 8, 0, 8)
header.BackgroundColor3 = COL.bgCard
header.BackgroundTransparency = 0.1
header.BorderSizePixel = 0
header.ZIndex = 12
header.Parent = mainFrame
corner(header, 8)
stroke(header, COL.borderSakura, 1, 0.35)
grad(header, Color3.fromRGB(45, 28, 54), Color3.fromRGB(22, 16, 29), 90)

local badge = Instance.new("Frame")
badge.Size = UDim2.new(0, 36, 0, 36)
badge.Position = UDim2.new(0, 7, 0.5, -18)
badge.BackgroundColor3 = Color3.fromRGB(68, 22, 46)
badge.BorderSizePixel = 0
badge.ZIndex = 13
badge.Parent = header
corner(badge, 18)
stroke(badge, COL.sakura, 1.35, 0.1)
grad(badge, Color3.fromRGB(190, 56, 112), Color3.fromRGB(62, 18, 40), 90)

local badgeTxt = Instance.new("TextLabel")
badgeTxt.Size = UDim2.new(1, 0, 1, 0)
badgeTxt.BackgroundTransparency = 1
badgeTxt.Text = "桜"
badgeTxt.TextColor3 = COL.sakura
badgeTxt.TextSize = 16
badgeTxt.Font = Enum.Font.GothamBlack
badgeTxt.ZIndex = 14
badgeTxt.Parent = badge

local function mkLbl(parent, x, y, w, h, txt, col, sz, font, align)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0, w, 0, h)
	l.Position = UDim2.new(0, x, 0, y)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextColor3 = col
	l.TextSize = sz
	l.Font = font
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.ZIndex = 13
	l.Parent = parent
	return l
end

mkLbl(header, 50, 7, 240, 18, "ZONESPEED  夜桜", COL.textMain, 13, Enum.Font.GothamBlack)
mkLbl(header, 50, 26, 240, 14, "Yozakura Blossom Edition • [Insert]", COL.sakura, 10, Enum.Font.GothamMedium)
local zoneLbl = mkLbl(header, 290, 15, 185, 20, "Zona: -", COL.textMain, 11, Enum.Font.GothamBold)
local speedLbl = Instance.new("TextLabel")
speedLbl.Size = UDim2.new(0, 270, 0, 20)
speedLbl.Position = UDim2.new(1, -278, 0.5, -10)
speedLbl.BackgroundTransparency = 1
speedLbl.Text = "Speed: 0 | Mult: 1.00x"
speedLbl.TextColor3 = COL.sakura
speedLbl.TextSize = 12
speedLbl.Font = Enum.Font.GothamBold
speedLbl.TextXAlignment = Enum.TextXAlignment.Right
speedLbl.ZIndex = 13
speedLbl.Parent = header

local BY, CW, CGAP = 66, 242, 12
local C1, C2 = 8, 8 + 242 + 12
local C3 = C2 + 242 + 12

local moveCard = makeCard("MovementSection", mainFrame, C1, BY, CW, 212, "移動", "Movement & Defense", COL.pinkAccent)
local cfgCard = makeCard("ConfigSection", mainFrame, C1, BY + 220, CW, 152, "設定", "Config & Preset", COL.on)
local aimCard = makeCard("AimbotSection", mainFrame, C2, BY, CW, 372, "照準", "Aimbot & Silent Aim", COL.red)
local espCard = makeCard("EspSection", mainFrame, C3, BY, CW, 190, "視覚", "ESP & Visuals", COL.sakura)
local statusCard = makeCard("StatusSection", mainFrame, C3, BY + 200, CW, 172, "状態", "Status & Info", COL.sakura)

local function mkBtn(parent, xs, xo, y, ws, wo, h, txt, bg, sz)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(ws, wo, 0, h)
	b.Position = UDim2.new(xs, xo, 0, y)
	b.Text = txt
	b.ZIndex = 13
	b.Parent = parent
	styleBtn(b, bg, sz or 11)
	return b
end

local mulBtn = mkBtn(moveCard, 0, 8, 35, 0.62, -10, 32, "Kali x1.25", COL.pinkAccent, 12)
local resetBtn = mkBtn(moveCard, 0.62, 2, 35, 0.38, -10, 32, "Reset", COL.bgBtn, 12)
local noclipBtn = mkBtn(moveCard, 0, 8, 74, 0.5, -10, 32, "Noclip: OFF", COL.bgBtn)
local vehNoclipBtn = mkBtn(moveCard, 0.5, 2, 74, 0.5, -10, 32, "Veh Noclip: OFF", COL.bgBtn)
local antiLockBtn = mkBtn(moveCard, 0, 8, 113, 0.5, -10, 32, "Anti-Lock: OFF", COL.bgBtn)
local vehPassBtn = mkBtn(moveCard, 0.5, 2, 113, 0.5, -10, 32, "Bullet Pass: OFF", COL.bgBtn)

local moveHint = mkLbl(moveCard, 8, 152, CW - 16, 52, "Bullet Pass tembus part kendaraan. Anti-Lock: micro-jitter. Noclip tembus rintangan.", COL.textMuted, 10, Enum.Font.Gotham)
moveHint.TextWrapped = true
moveHint.TextYAlignment = Enum.TextYAlignment.Top

local aimBtn = mkBtn(aimCard, 0, 8, 35, 0.62, -10, 32, "Head Aim (RMB): OFF", COL.bgBtn)
local modeBtn = mkBtn(aimCard, 0.62, 2, 35, 0.38, -10, 32, "Mode: Snap", COL.red)
local silentBtn = mkBtn(aimCard, 0, 8, 75, 1, -16, 32, "Silent Aim: OFF", COL.bgBtn)

local fovLbl = mkLbl(aimCard, 8, 115, 92, 30, "FOV: 140", COL.textMain, 11, Enum.Font.GothamBold)
local minusBtn = mkBtn(aimCard, 0.42, 0, 115, 0.28, -4, 30, "- FOV", COL.bgBtn)
local plusBtn = mkBtn(aimCard, 0.7, 2, 115, 0.3, -8, 30, "+ FOV", COL.bgBtn)

local aimYLbl = mkLbl(aimCard, 8, 151, 102, 30, "Aim Y: +0.0", COL.textMain, 11, Enum.Font.GothamBold)
local aimYMinusBtn = mkBtn(aimCard, 0.46, 0, 151, 0.26, -4, 30, "- Aim Y", COL.bgBtn)
local aimYPlusBtn = mkBtn(aimCard, 0.72, 2, 151, 0.28, -8, 30, "+ Aim Y", COL.bgBtn)

local wallBtn = mkBtn(aimCard, 0, 8, 189, 0.5, -10, 32, "Wall Check: ON", COL.on)
local knockBtn = mkBtn(aimCard, 0.5, 2, 189, 0.5, -10, 32, "Skip Knock: ON", COL.on)
local leadBtn = mkBtn(aimCard, 0, 8, 229, 0.5, -10, 32, "Prediksi: OFF", COL.bgBtn)
local dropBtn = mkBtn(aimCard, 0.5, 2, 229, 0.5, -10, 32, "Drop Comp: OFF", COL.bgBtn)
local dmg50Btn = mkBtn(aimCard, 0, 8, 269, 1, -16, 32, "Dmg 50: OFF", COL.bgBtn)

local espBtn = mkBtn(espCard, 0, 8, 35, 1, -16, 32, "Full-Body ESP: ON", COL.on)
local espDistLbl = mkLbl(espCard, 8, 73, 102, 30, "ESP Dist: 250", COL.textMain, 11, Enum.Font.GothamBold)
local espDistMinusBtn = mkBtn(espCard, 0.46, 0, 73, 0.26, -4, 30, "- Dist", COL.bgBtn)
local espDistPlusBtn = mkBtn(espCard, 0.72, 2, 73, 0.28, -8, 30, "+ Dist", COL.bgBtn)
local figBtn = mkBtn(espCard, 0, 8, 111, 0.5, -10, 32, "Box & Figur: ON", COL.on)
local nameBtn = mkBtn(espCard, 0.5, 2, 111, 0.5, -10, 32, "Nama: ON", COL.on)

local saveCfgBtn = mkBtn(cfgCard, 0, 8, 35, 0.5, -10, 32, "Save CFG", COL.on)
local resetCfgBtn = mkBtn(cfgCard, 0.5, 2, 35, 0.5, -10, 32, "Reset CFG", Color3.fromRGB(136, 19, 55))
local cfgHint = mkLbl(cfgCard, 8, 74, CW - 16, 66, "Simpan pengaturan ke memori & file konfigurasi agar otomatis termuat saat skrip dijalankan kembali.", COL.textMuted, 10, Enum.Font.Gotham)
cfgHint.TextWrapped = true
cfgHint.TextYAlignment = Enum.TextYAlignment.Top

local aimTargetLbl = mkLbl(statusCard, 8, 33, CW - 16, 18, "Aim Target: -", COL.sakura, 11, Enum.Font.GothamBold)
local silentStatusLbl = mkLbl(statusCard, 8, 53, CW - 16, 18, "Silent Hook: Idle", Color3.fromRGB(244, 114, 182), 10, Enum.Font.GothamMedium)
local noteLbl = mkLbl(statusCard, 8, 77, CW - 16, 82, "ESP: Criminal Merah • Polisi Biru • Warga Putih.", COL.textMuted, 10, Enum.Font.Gotham)
noteLbl.TextWrapped = true
noteLbl.TextYAlignment = Enum.TextYAlignment.Top

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FovCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.Size = UDim2.new(0, ST.fov * 2, 0, ST.fov * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Visible = false
fovCircle.ZIndex = 5
fovCircle.Parent = gui
corner(fovCircle, 999)
stroke(fovCircle, COL.sakura, 1.8, 0.2)

local centerDot = Instance.new("Frame")
centerDot.Name = "CenterLockDot"
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.Position = UDim2.new(0.5, 0, 0.5, 0)
centerDot.Size = UDim2.new(0, 7, 0, 7)
centerDot.BackgroundColor3 = COL.red
centerDot.BorderSizePixel = 0
centerDot.Visible = false
centerDot.ZIndex = 20
centerDot.Parent = gui
corner(centerDot, 999)
stroke(centerDot, COL.sakura, 1, 0.15)

local LOCK_ATTRS = { "Locked", "IsLocked", "AimTarget", "Target", "LockedBy", "TargetPlayer" }
local BODY_PARTS = {
	"Head", "UpperTorso", "LowerTorso", "Torso",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm",
	"RightUpperArm", "RightLowerArm", "RightHand", "Right Arm",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg",
}

local function clearAntiLock(c)
	ST.jitter = false
	pcall(function() if c then c:SetAttribute("AntiAimLock", nil) end end)
end

local function stepAntiLock(c, root, hum)
	if not ST.antiLock or not c then return end
	pcall(function()
		c:SetAttribute("AntiAimLock", true)
		for _, k in ipairs(LOCK_ATTRS) do
			if c:GetAttribute(k) ~= nil then c:SetAttribute(k, nil) end
		end
	end)
	if root and root:IsA("BasePart") and not ST.vehNoclip and not (hum and hum.SeatPart) then
		ST.jitter = not ST.jitter
		local off = Vector3.new(ST.jitter and 0.32 or -0.32, 0, ST.jitter and -0.32 or 0.32)
		local cf, vel = root.CFrame, root.AssemblyLinearVelocity
		pcall(function() root.CFrame = cf + off; root.AssemblyLinearVelocity = vel end)
		task.defer(function()
			if ST.antiLock and root and root.Parent then
				pcall(function() root.CFrame = cf; root.AssemblyLinearVelocity = vel end)
			end
		end)
	end
end

local function restoreNoclip()
	for p, orig in pairs(CACHE.noclipParts) do
		if p and p.Parent then pcall(function() p.CanCollide = orig end) end
		CACHE.noclipParts[p] = nil
	end
end

local function stepNoclip(c)
	if not ST.noclip or not c then return end
	for _, o in ipairs(c:GetDescendants()) do
		if o:IsA("BasePart") then
			if CACHE.noclipParts[o] == nil then CACHE.noclipParts[o] = o.CanCollide end
			if o.CanCollide then pcall(function() o.CanCollide = false end) end
		end
	end
end

local function isVehModel(m)
	if not m or not m:IsA("Model") or m == plr.Character then return false end
	if m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("DriveSeat", true) then return true end
	local n = string.lower(m.Name)
	return string.find(n, "veh", 1, true) or string.find(n, "car", 1, true) or string.find(n, "truck", 1, true) or string.find(n, "bike", 1, true) or string.find(n, "heli", 1, true) or string.find(n, "boat", 1, true)
end

local function restoreVehPass()
	for p, prev in pairs(CACHE.vehPass) do
		if p and p.Parent and typeof(prev) == "table" then
			pcall(function()
				p.CanCollide = prev[1]
				p.CanQuery = prev[2]
			end)
		end
		CACHE.vehPass[p] = nil
	end
end

local function applyVehPass(on)
	if not on then restoreVehPass(); return end
	for _, m in ipairs(WS:GetDescendants()) do
		if isVehModel(m) then
			for _, o in ipairs(m:GetDescendants()) do
				if o:IsA("BasePart") and not (o.Parent and o.Parent:FindFirstChildOfClass("Humanoid")) then
					if CACHE.vehPass[o] == nil then
						CACHE.vehPass[o] = { o.CanCollide, o.CanQuery }
					end
					if o.CanCollide or o.CanQuery then
						pcall(function()
							o.CanCollide = false
							o.CanQuery = false
						end)
					end
				end
			end
		end
	end
end

local function restoreDmg50()
	for _, item in ipairs(CACHE.dmgOrig) do
		pcall(function()
			if item.tbl and item.key ~= nil then item.tbl[item.key] = item.val end
		end)
	end
	table.clear(CACHE.dmgOrig)
end

local function applyDmg50(on)
	if not on then
		restoreDmg50()
		noteLbl.Text = "Dmg 50: OFF (nilai awal dipulihkan)."
		return
	end
	if typeof(getgc) ~= "function" then
		noteLbl.Text = "Dmg 50: executor tidak mendukung getgc."
		return
	end
	restoreDmg50()
	local seen, hits = {}, 0
	local function scan(t, d)
		if typeof(t) ~= "table" or d > 2 or seen[t] then return end
		seen[t] = true
		local c = 0
		for k, v in pairs(t) do
			c += 1; if c > 50 then break end
			if typeof(v) == "number" then
				local ks = string.lower(tostring(k))
				if string.find(ks, "dmg", 1, true) or string.find(ks, "damage", 1, true) then
					pcall(function()
						t[k] = 50
						table.insert(CACHE.dmgOrig, { tbl = t, key = k, val = v })
						hits += 1
					end)
				end
			elseif typeof(v) == "table" and d < 2 then
				scan(v, d + 1)
			end
		end
	end
	local ok, gc = pcall(getgc, true)
	if ok and typeof(gc) == "table" then
		for i = 1, math.min(#gc, 3500) do
			if typeof(gc[i]) == "table" then pcall(scan, gc[i], 1) end
		end
	end
	noteLbl.Text = hits > 0 and ("Dmg 50: ON (" .. hits .. " field diubah ke 50).") or "Dmg 50: ON (0 field GC cocok; cek server)."
end

local function getVeh(c)
	if not c then return nil end
	local h = c:FindFirstChildOfClass("Humanoid")
	local sp = h and h.SeatPart
	if sp and sp:IsA("BasePart") then
		local m = sp:FindFirstAncestorOfClass("Model")
		return (m and m ~= c) and m or sp.Parent
	end
	return nil
end

local function restoreVeh()
	for p, orig in pairs(CACHE.vehOrig) do
		if p and p.Parent then pcall(function() p.CanCollide = orig end) end
		CACHE.vehOrig[p] = nil
	end
	table.clear(CACHE.vehParts)
end

local function isSupportPart(p)
	local s = string.lower(p.Name)
	return string.find(s, "wheel", 1, true) or string.find(s, "tire", 1, true) or string.find(s, "axle", 1, true)
		or string.find(s, "floor", 1, true) or string.find(s, "ground", 1, true) or string.find(s, "skid", 1, true)
		or string.find(s, "suspension", 1, true)
end

local function stepVeh(c)
	if not ST.vehNoclip then return end
	local m = getVeh(c)
	if not m then restoreVeh(); return end
	table.clear(CACHE.vehParts)
	local minY = math.huge
	for _, o in ipairs(m:GetDescendants()) do
		if o:IsA("BasePart") and not o:IsDescendantOf(c) then
			table.insert(CACHE.vehParts, o)
			if CACHE.vehOrig[o] == nil then CACHE.vehOrig[o] = o.CanCollide end
			local by = o.Position.Y - (o.Size.Y * 0.5)
			if by < minY then minY = by end
		end
	end
	local band = minY + 2.25
	for _, p in ipairs(CACHE.vehParts) do
		local by = p.Position.Y - (p.Size.Y * 0.5)
		local keep = ((by <= band) or isSupportPart(p)) and (CACHE.vehOrig[p] ~= false)
		if p.CanCollide ~= keep then pcall(function() p.CanCollide = keep end) end
	end
	return m
end

local function fixSlopeAndPush(c, root, hum, m, activeVeh)
	if activeVeh and m and root and root:IsA("BasePart") then
		local lowY, lowP = math.huge, nil
		for _, p in ipairs(CACHE.vehParts) do
			if p and p.Parent then
				local by = p.Position.Y - (p.Size.Y * 0.5)
				if by < lowY then lowY = by; lowP = p end
			end
		end
		if lowP then
			RAY.groundFilter[1], RAY.groundFilter[2] = c, m
			RAY.ground.FilterDescendantsInstances = RAY.groundFilter
			local hit = WS:Raycast(Vector3.new(lowP.Position.X, lowP.Position.Y + 0.8, lowP.Position.Z), Vector3.new(0, -4.2, 0), RAY.ground)
			if hit and hit.Instance and hit.Instance.CanCollide then
				local minAllow = hit.Position.Y + 0.05
				if lowY < minAllow then
					local lift = minAllow - lowY
					if lift > 0.04 and lift < 1.8 then
						local cf, v = root.CFrame, root.AssemblyLinearVelocity
						pcall(function()
							root.CFrame = cf + Vector3.new(0, lift, 0)
							if v.Y < 0 then root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z) end
						end)
					end
				end
			end
		end
	end
	if not root or not root:IsA("BasePart") or (not ST.noclip and not activeVeh) then return end
	local v = root.AssemblyLinearVelocity
	local md = hum and hum.MoveDirection or Vector3.zero
	local fMd, fV = Vector3.new(md.X, 0, md.Z), Vector3.new(v.X, 0, v.Z)
	if fMd.Magnitude > 0.22 and fV.Magnitude > (activeVeh and 14 or 6) then
		if fMd.Unit:Dot(fV.Unit) < (activeVeh and -0.75 or -0.65) then
			local spd = activeVeh and math.max(fV.Magnitude * 0.85, 14) or (math.clamp(((hum and hum.WalkSpeed > 0) and hum.WalkSpeed or 16) * ST.mult, 12, 48) * fMd.Magnitude)
			root.AssemblyLinearVelocity = Vector3.new(fMd.Unit.X * spd, v.Y, fMd.Unit.Z * spd)
		end
	end
end

local function setAimY(val)
	local clean = r1(val)
	if math.abs(clean) < 0.0001 then clean = 0.0 end
	ST.aimY = math.clamp(clean, -2.5, 3.5)
	aimYLbl.Text = string.format("Aim Y: %+.1f", ST.aimY)
end

local function syncMiscUI()
	fovCircle.Size = UDim2.new(0, ST.fov * 2, 0, ST.fov * 2)
	setVis(fovCircle, (ST.aim or ST.silent) and mainFrame.Visible)
	fovLbl.Text = "FOV: " .. tostring(ST.fov)
	setAimY(ST.aimY)
	espDistLbl.Text = "ESP Dist: " .. tostring(ST.espDist)
	silentStatusLbl.Text = ST.hookMsg
end

local function buildCfg()
	local out = {}
	for _, k in ipairs({ "mult", "noclip", "vehNoclip", "vehBulletPass", "dmg50", "antiLock", "aim", "silent", "snap", "wall", "skipKnock", "lead", "drop", "fov", "aimY", "esp", "espDist", "fig", "nameTag" }) do
		out[k] = ST[k]
	end
	return out
end

local function saveCfg(show)
	local c = buildCfg()
	pcall(function() _G[CFG_KEY] = c end)
	pcall(function() shared[CFG_KEY] = c end)
	if typeof(writefile) == "function" then pcall(function() writefile(CFG_FILE, Http:JSONEncode(c)) end) end
	if show then noteLbl.Text = "Config tersimpan (" .. os.date("%H:%M:%S") .. ")." end
end

local function loadCfg()
	local d = nil
	pcall(function() if typeof(_G[CFG_KEY]) == "table" then d = _G[CFG_KEY] end end)
	if not d then pcall(function() if typeof(shared[CFG_KEY]) == "table" then d = shared[CFG_KEY] end end) end
	if not d and typeof(isfile) == "function" and typeof(readfile) == "function" then
		local ok, ex = pcall(isfile, CFG_FILE)
		if ok and ex then
			local okR, raw = pcall(readfile, CFG_FILE)
			if okR and typeof(raw) == "string" and raw ~= "" then
				local okJ, dec = pcall(function() return Http:JSONDecode(raw) end)
				if okJ and typeof(dec) == "table" then d = dec end
			end
		end
	end
	if typeof(d) ~= "table" then return end
	for k in pairs(buildCfg()) do
		if d[k] ~= nil and typeof(d[k]) == typeof(ST[k]) then ST[k] = d[k] end
	end
	ST.mult = math.clamp(ST.mult, 1.0, 3.0)
	ST.fov = math.clamp(math.floor(ST.fov + 0.5), 40, 450)
	ST.espDist = math.clamp(math.floor(ST.espDist + 0.5), 40, 500)
	setAimY(ST.aimY)
end

local ROLE_KEYS = { "Team", "TeamName", "Role", "Job", "Class", "Faction", "Side", "Wanted", "Criminal", "IsCriminal", "Police", "IsPolice", "Crime", "Bounty" }
local function classify(txt, col)
	if typeof(txt) == "BrickColor" then
		local bn = string.lower(txt.Name)
		if string.find(bn, "red", 1, true) or string.find(bn, "crimson", 1, true) or string.find(bn, "maroon", 1, true) then return "CRIMINAL" end
		if string.find(bn, "blue", 1, true) or string.find(bn, "navy", 1, true) or string.find(bn, "cyan", 1, true) then return "POLICE" end
		if string.find(bn, "white", 1, true) or string.find(bn, "institutional", 1, true) then return "CIVILIAN" end
		col = txt.Color
	end
	if typeof(txt) == "string" and txt ~= "" then
		local s = string.lower(txt)
		if string.find(s, "crim", 1, true) or string.find(s, "rob", 1, true) or string.find(s, "thief", 1, true) or string.find(s, "bandit", 1, true) or string.find(s, "gang", 1, true) or string.find(s, "outlaw", 1, true) or string.find(s, "want", 1, true) or string.find(s, "penjahat", 1, true) or string.find(s, "pencuri", 1, true) or string.find(s, "perampok", 1, true) or string.find(s, "maling", 1, true) or string.find(s, "red", 1, true) then return "CRIMINAL" end
		if string.find(s, "pol", 1, true) or string.find(s, "cop", 1, true) or string.find(s, "swat", 1, true) or string.find(s, "sheriff", 1, true) or string.find(s, "guard", 1, true) or string.find(s, "officer", 1, true) or string.find(s, "blue", 1, true) then return "POLICE" end
		if string.find(s, "civ", 1, true) or string.find(s, "cit", 1, true) or string.find(s, "warga", 1, true) or string.find(s, "innocent", 1, true) or string.find(s, "resident", 1, true) or string.find(s, "public", 1, true) or string.find(s, "white", 1, true) then return "CIVILIAN" end
	end
	if typeof(col) == "Color3" then
		if col.R > 0.52 and col.G < 0.42 and col.B < 0.42 then return "CRIMINAL" end
		if col.B > 0.52 and col.R < 0.48 then return "POLICE" end
		if col.R > 0.72 and col.G > 0.72 and col.B > 0.72 then return "CIVILIAN" end
	end
	return nil
end

local function checkRoleObj(obj, cur)
	if not obj or cur ~= "CIVILIAN" then return cur end
	for _, k in ipairs(ROLE_KEYS) do
		local a = obj:GetAttribute(k)
		local r = (a == true) and (string.find(string.lower(k), "pol", 1, true) and "POLICE" or "CRIMINAL") or classify(a, nil)
		if r then return r end
		local ch = obj:FindFirstChild(k)
		if ch then
			local cr = (ch:IsA("StringValue") and classify(ch.Value, nil))
				or (ch:IsA("Color3Value") and classify(nil, ch.Value))
				or (ch:IsA("BrickColorValue") and classify(ch.Value, nil))
				or (ch:IsA("BoolValue") and ch.Value and (string.find(string.lower(k), "pol", 1, true) and "POLICE" or "CRIMINAL"))
				or (ch:IsA("IntValue") or ch:IsA("NumberValue")) and (ch.Value > 0 and string.find(string.lower(k), "want", 1, true) and "CRIMINAL" or nil)
			if cr then return cr end
		end
	end
	return cur
end

local function getSide(p, char, now)
	local c = CACHE.side[p]
	if c and c.exp > now and c.char == char then return c.side end
	local side = "CIVILIAN"
	if p and p.Team then
		side = classify(p.Team.Name, nil)
			or (p.Team.TeamColor and classify(p.Team.TeamColor, nil))
			or side
	end
	side = checkRoleObj(p, side)
	side = checkRoleObj(char, side)
	if side == "CIVILIAN" and p then
		local ls = p:FindFirstChild("leaderstats")
		if ls then
			for _, v in ipairs(ls:GetChildren()) do
				if v:IsA("ValueBase") then
					local lr = classify(tostring(v.Value), typeof(v.Value) == "Color3" and v.Value or nil) or classify(v.Name, nil)
					if lr then side = lr; break end
				end
			end
		end
	end
	CACHE.side[p] = { side = side, char = char, exp = now + 0.35 }
	return side
end

local function sideCol(s) return s == "CRIMINAL" and COL.crim or (s == "POLICE" and COL.pol or COL.civ) end

local function isAlly(p, char)
	if not p or p == plr then return true end
	if plr.Team and p.Team and plr.Team == p.Team then return true end
	return false
end

local function isKnocked(p, char, hum, root)
	if char then
		local st = tostring(char:GetAttribute("RRState") or "")
		if string.find(string.lower(st), "knock") or string.find(string.lower(st), "down") or string.find(string.lower(st), "dead") then return true end
		if tostring(char:GetAttribute("RRLayout") or "") == "Crawl" or tostring(char:GetAttribute("KnockedBy") or "") ~= "" then return true end
		for _, k in ipairs({ "Knocked", "IsKnocked", "KnockedDown", "Downed", "Ragdoll" }) do
			if char:GetAttribute(k) == true or (char:FindFirstChild(k) and char[k]:IsA("BoolValue") and char[k].Value) then return true end
		end
	end
	if hum then
		local gs = hum:GetState()
		if gs == Enum.HumanoidStateType.PlatformStanding or gs == Enum.HumanoidStateType.FallingDown or gs == Enum.HumanoidStateType.Physics or gs == Enum.HumanoidStateType.Dead then return true end
	end
	if root and root:IsA("BasePart") and (not hum or not hum.Sit) and math.abs(root.CFrame.UpVector.Y) < 0.45 then return true end
	return false
end

local function canSeeHead(p, head, char, now)
	if not ST.wall then return true end
	local c = CACHE.vis[p]
	if c and c.exp > now then return c.v end
	local cam = WS.CurrentCamera
	if not cam then return false end
	RAY.aimFilter[1], RAY.aimFilter[2] = plr.Character, char
	RAY.aim.FilterDescendantsInstances = RAY.aimFilter
	local vis = (WS:Raycast(cam.CFrame.Position, head.Position - cam.CFrame.Position, RAY.aim) == nil)
	CACHE.vis[p] = { v = vis, exp = now + 0.1 }
	return vis
end

local function evalTarget(p, cam, cx, cy, orig, now)
	if not p or p == plr or not p.Parent then return nil, nil end
	local char = p.Character
	if isAlly(p, char) then return nil, nil end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not hum or hum.Health <= 0 or not head or not head:IsA("BasePart") or char:FindFirstChildOfClass("ForceField") then return nil, nil end
	if ST.skipKnock and isKnocked(p, char, hum, root) then return nil, nil end
	local d3 = (head.Position - orig).Magnitude
	if d3 > 250 then return nil, nil end
	local sp, on = cam:WorldToViewportPoint(head.Position)
	if not on or sp.Z <= 0 then return nil, nil end
	local d2 = math.sqrt(((sp.X - cx) ^ 2) + ((sp.Y - cy) ^ 2))
	if d2 > ST.fov or not canSeeHead(p, head, char, now) then return nil, nil end
	return head, d3 + (d2 * 0.35)
end

local function pickTarget(cam, cx, cy, now)
	local myR = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local orig = (myR and myR:IsA("BasePart")) and myR.Position or cam.CFrame.Position
	if ST.lockedPlr then
		local h = evalTarget(ST.lockedPlr, cam, cx, cy, orig, now)
		if h then return h, ST.lockedPlr end
	end
	local bestH, bestP, bestS = nil, nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		local h, sc = evalTarget(p, cam, cx, cy, orig, now)
		if h and sc and sc < bestS then bestS, bestH, bestP = sc, h, p end
	end
	return bestH, bestP
end

local function aimPoint(p, head, char, camOrig, dt)
	local pos = head.Position
	if ST.lead then
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local rv = (r and r:IsA("BasePart") and r.AssemblyLinearVelocity.Magnitude > head.AssemblyLinearVelocity.Magnitude) and r.AssemblyLinearVelocity or head.AssemblyLinearVelocity
		if rv.Magnitude < 1.5 then rv = Vector3.zero end
		local sm = (CACHE.velMap[p] or rv):Lerp(rv, math.clamp(dt * 14, 0, 1))
		CACHE.velMap[p] = sm
		pos = pos + (sm * math.clamp(((pos - camOrig).Magnitude / 550) * (sm.Magnitude > 28 and 1.15 or 1.0), 0, 0.35))
	end
	if ST.drop then
		pos = pos + Vector3.new(0, math.clamp(((pos - camOrig).Magnitude / 100) * 0.25, 0, 0.85), 0)
	end
	return pos + Vector3.new(0, ST.aimY, 0)
end

local function scanSilent()
	if ST.scanned then return end
	ST.scanned = true
	if typeof(getgc) ~= "function" or typeof(hookfunction) ~= "function" then
		ST.hookMsg = "Silent Hook: API terbatas"; syncMiscUI(); return
	end
	task.spawn(function()
		local nHook = 0
		local function hookTbl(t, d)
			if typeof(t) ~= "table" or d > 2 then return end
			local c = 0
			for k, v in pairs(t) do
				c += 1; if c > 40 then break end
				if typeof(v) == "function" and not CACHE.hooks[v] then
					local ks = string.lower(tostring(k))
					if string.find(ks, "ray", 1, true) or string.find(ks, "shoot", 1, true) or string.find(ks, "fire", 1, true) or string.find(ks, "aim", 1, true) or string.find(ks, "target", 1, true) then
						local ok, orig = pcall(hookfunction, v, function(...)
							local old = CACHE.hooks[v]
							if ST.silent and ST.silentPt and typeof(old) == "function" then
								local args = { ... }
								for i = 1, #args do if typeof(args[i]) == "Vector3" then args[i] = ST.silentPt end end
								return old(unpack(args))
							end
							return typeof(old) == "function" and old(...) or nil
						end)
						if ok and typeof(orig) == "function" then CACHE.hooks[v] = orig; nHook += 1 end
					end
				elseif typeof(v) == "table" and d < 2 then hookTbl(v, d + 1) end
			end
		end
		local okG, gc = pcall(getgc, true)
		if okG and typeof(gc) == "table" then
			for i = 1, math.min(#gc, 3500) do if typeof(gc[i]) == "table" then pcall(hookTbl, gc[i], 1) end end
		end
		ST.hookMsg = nHook > 0 and ("Silent Hook: " .. nHook .. " fungsi") or "Silent Hook: 0 cocok (pakai Head Aim)"
		syncMiscUI()
	end)
end

local function getVis(p)
	if CACHE.visuals[p] then return CACHE.visuals[p] end
	local sides, parts = {}, {}
	for i = 1, 4 do
		local f = Instance.new("Frame"); f.BackgroundColor3 = COL.civ; f.BackgroundTransparency = 0.06; f.BorderSizePixel = 0; f.Visible = false; f.ZIndex = 4; f.Parent = espFolder; sides[i] = f
	end
	for i, pn in ipairs(BODY_PARTS) do
		local f = Instance.new("Frame"); f.AnchorPoint = Vector2.new(0.5, 0.5); f.BackgroundColor3 = COL.civ; f.BackgroundTransparency = 0.3; f.BorderSizePixel = 0; f.Visible = false; f.ZIndex = 2; f.Parent = espFolder
		corner(f, pn == "Head" and 999 or 4); stroke(f, COL.outline, 1, 0.25); parts[i] = f
	end
	local hpBg = Instance.new("Frame"); hpBg.BackgroundColor3 = Color3.fromRGB(14, 16, 22); hpBg.BackgroundTransparency = 0.15; hpBg.BorderSizePixel = 0; hpBg.Visible = false; hpBg.ZIndex = 4; hpBg.Parent = espFolder; corner(hpBg, 3)
	local hpFill = Instance.new("Frame"); hpFill.BackgroundColor3 = COL.hpHi; hpFill.BackgroundTransparency = 0.05; hpFill.BorderSizePixel = 0; hpFill.Visible = false; hpFill.ZIndex = 5; hpFill.Parent = espFolder; corner(hpFill, 2)
	local top = Instance.new("TextLabel"); top.AnchorPoint = Vector2.new(0.5, 1); top.BackgroundColor3 = Color3.fromRGB(14, 16, 22); top.BackgroundTransparency = 0.16; top.BorderSizePixel = 0; top.TextSize = 11; top.Font = Enum.Font.GothamBold; top.Visible = false; top.ZIndex = 5; top.Parent = espFolder; corner(top, 5)
	local bot = Instance.new("TextLabel"); bot.AnchorPoint = Vector2.new(0.5, 0); bot.BackgroundColor3 = Color3.fromRGB(14, 16, 22); bot.BackgroundTransparency = 0.16; bot.BorderSizePixel = 0; bot.TextSize = 11; bot.Font = Enum.Font.GothamBold; bot.Visible = false; bot.ZIndex = 5; bot.Parent = espFolder; corner(bot, 5)
	local tr = Instance.new("Frame"); tr.AnchorPoint = Vector2.new(0.5, 0.5); tr.BackgroundColor3 = COL.sakura; tr.BackgroundTransparency = 0.3; tr.BorderSizePixel = 0; tr.Visible = false; tr.ZIndex = 1; tr.Parent = espFolder
	local e = { sides = sides, parts = parts, pSt = {}, hpBg = hpBg, hpFill = hpFill, top = top, bot = bot, tr = tr, box = nil, hpR = nil, tPos = nil, bPos = nil, trPos = nil }
	CACHE.visuals[p] = e
	return e
end

local function hideVis(e)
	if not e then return end
	e.box = nil; e.hpR = nil; e.tPos = nil; e.bPos = nil; e.trPos = nil
	for i = 1, 4 do setVis(e.sides[i], false) end
	for i = 1, #BODY_PARTS do e.pSt[i] = nil; setVis(e.parts[i], false) end
	setVis(e.hpBg, false); setVis(e.hpFill, false); setVis(e.top, false); setVis(e.bot, false); setVis(e.tr, false)
end

local function delVis(p)
	if ST.lockedPlr == p then ST.lockedPlr, ST.aimPt, ST.silentPt = nil, nil, nil end
	CACHE.velMap[p], CACHE.vis[p], CACHE.side[p] = nil, nil, nil
	local e = CACHE.visuals[p]
	if e then
		pcall(function()
			for i = 1, 4 do e.sides[i]:Destroy() end
			for i = 1, #BODY_PARTS do e.parts[i]:Destroy() end
			e.hpBg:Destroy(); e.hpFill:Destroy(); e.top:Destroy(); e.bot:Destroy(); e.tr:Destroy()
		end)
		CACHE.visuals[p] = nil
	end
end
Players.PlayerRemoving:Connect(delVis)

local function drawEspPlayer(p, e, cam, vp, myPos, fovScale, a, now)
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then hideVis(e); return end
	local dist = math.floor((root.Position - myPos).Magnitude + 0.5)
	if dist > ST.espDist then hideVis(e); return end
	local cs, on = cam:WorldToViewportPoint(root.Position)
	if not on or cs.Z <= 0 then hideVis(e); return end
	local ts = cam:WorldToViewportPoint((head and head.Position or root.Position) + Vector3.new(0, 1.35, 0))
	local bs = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.25, 0))
	local bh = math.max(math.abs(bs.Y - ts.Y), 20)
	local bw = math.max(bh * 0.56, 14)
	local lx, ty = cs.X - (bw * 0.5), ts.Y
	e.box = e.box and { l = lerpNum(e.box.l, lx, a), t = lerpNum(e.box.t, ty, a), w = lerpNum(e.box.w, bw, a), h = lerpNum(e.box.h, bh, a) } or { l = lx, t = ty, w = bw, h = bh }
	lx, ty, bw, bh = e.box.l, e.box.t, e.box.w, e.box.h

	local sc = getSide(p, char, now)
	local sCol = sideCol(sc)
	local kn = isKnocked(p, char, hum, root)
	local fCol = ((ST.aim or ST.silent) and ST.lockedPlr == p) and COL.sakura or (kn and COL.knock or sCol)

	if ST.fig then
		local s = e.sides
		local rects = { { lx, ty, bw, 2 }, { lx, ty + bh - 2, bw, 2 }, { lx, ty, 2, bh }, { lx + bw - 2, ty, 2, bh } }
		for i = 1, 4 do setVis(s[i], true); s[i].BackgroundColor3 = fCol; s[i].Position = UDim2.new(0, rects[i][1], 0, rects[i][2]); s[i].Size = UDim2.new(0, rects[i][3], 0, rects[i][4]) end
		for i, pn in ipairs(BODY_PARTS) do
			local part = char:FindFirstChild(pn); local pf = e.parts[i]
			if part and part:IsA("BasePart") then
				local pCs, pOn = cam:WorldToViewportPoint(part.CFrame.Position)
				if pOn and pCs.Z > 0.1 then
					local inv = fovScale / pCs.Z
					local pw, ph = math.max(part.Size.X * inv, 3), math.max(part.Size.Y * inv, 3)
					local upS = cam:WorldToViewportPoint(part.CFrame.Position + (part.CFrame.UpVector * 1.2))
					local rot = upS.Z > 0.1 and (math.deg(math.atan2(upS.Y - pCs.Y, upS.X - pCs.X)) + 90) or 0
					local st = e.pSt[i]
					st = st and { x = lerpNum(st.x, pCs.X, a), y = lerpNum(st.y, pCs.Y, a), w = lerpNum(st.w, pw, a), h = lerpNum(st.h, ph, a), r = lerpAng(st.r, rot, a) } or { x = pCs.X, y = pCs.Y, w = pw, h = ph, r = rot }
					e.pSt[i] = st; setVis(pf, true); pf.BackgroundColor3 = fCol; pf.Position = UDim2.new(0, st.x, 0, st.y); pf.Size = UDim2.new(0, st.w, 0, st.h); pf.Rotation = st.r
				else e.pSt[i] = nil; setVis(pf, false) end
			else e.pSt[i] = nil; setVis(pf, false) end
		end
	else
		for i = 1, 4 do setVis(e.sides[i], false) end
		for i = 1, #BODY_PARTS do e.pSt[i] = nil; setVis(e.parts[i], false) end
	end

	local hr = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
	e.hpR = e.hpR and lerpNum(e.hpR, hr, a) or hr
	local hbh = math.max(bh, 12); local hbx = lx - 8
	setVis(e.hpBg, true); e.hpBg.Position = UDim2.new(0, hbx, 0, ty); e.hpBg.Size = UDim2.new(0, 4, 0, hbh)
	local fh = math.max(math.floor((hbh - 2) * e.hpR + 0.5), e.hpR > 0.01 and 2 or 0)
	local hCol = fCol == COL.sakura and COL.sakura or (e.hpR > 0.55 and COL.hpHi or (e.hpR > 0.25 and COL.hpMid or COL.hpLo))
	setVis(e.hpFill, fh > 0); e.hpFill.BackgroundColor3 = hCol; e.hpFill.Position = UDim2.new(0, hbx + 1, 0, ty + hbh - 1 - fh); e.hpFill.Size = UDim2.new(0, 2, 0, fh)

	if ST.nameTag then
		local dn = (p.DisplayName ~= "" and p.DisplayName ~= p.Name) and (p.DisplayName .. " (@" .. p.Name .. ")") or p.Name
		local tx, tyy = lx + (bw * 0.5), math.max(ty - 6, 20)
		e.tPos = e.tPos and { x = lerpNum(e.tPos.x, tx, a), y = lerpNum(e.tPos.y, tyy, a) } or { x = tx, y = tyy }
		setVis(e.top, true); e.top.Text = " " .. dn .. " "; e.top.TextColor3 = sCol; e.top.Size = UDim2.new(0, math.max(bw + 110, 126), 0, 18); e.top.Position = UDim2.new(0, e.tPos.x, 0, e.tPos.y)
	else setVis(e.top, false) end

	local bx, by = lx + (bw * 0.5), math.min(ty + bh + 5, vp.Y - 22)
	e.bPos = e.bPos and { x = lerpNum(e.bPos.x, bx, a), y = lerpNum(e.bPos.y, by, a) } or { x = bx, y = by }
	setVis(e.bot, true); e.bot.Text = string.format(" %d stud%s ", dist, kn and " • [KNOCK]" or ""); e.bot.TextColor3 = sCol; e.bot.Size = UDim2.new(0, math.max(bw + 34, 76), 0, 18); e.bot.Position = UDim2.new(0, e.bPos.x, 0, e.bPos.y)

	local trGoal = { x1 = vp.X * 0.5, y1 = vp.Y, x2 = cs.X, y2 = bs.Y }
	e.trPos = e.trPos and { x1 = lerpNum(e.trPos.x1, trGoal.x1, a), y1 = lerpNum(e.trPos.y1, trGoal.y1, a), x2 = lerpNum(e.trPos.x2, trGoal.x2, a), y2 = lerpNum(e.trPos.y2, trGoal.y2, a) } or trGoal
	local dx, dy = e.trPos.x2 - e.trPos.x1, e.trPos.y2 - e.trPos.y1
	local len = math.sqrt((dx * dx) + (dy * dy))
	setVis(e.tr, len >= 2)
	if len >= 2 then e.tr.BackgroundColor3 = fCol; e.tr.Position = UDim2.new(0, (e.trPos.x1 + e.trPos.x2) * 0.5, 0, (e.trPos.y1 + e.trPos.y2) * 0.5); e.tr.Size = UDim2.new(0, len, 0, 1.5); e.tr.Rotation = math.deg(math.atan2(dy, dx)) end
end

local function refreshBtns()
	noclipBtn.Text = ST.noclip and "Noclip: ON" or "Noclip: OFF"; noclipBtn.BackgroundColor3 = ST.noclip and COL.on or COL.bgBtn
	vehNoclipBtn.Text = ST.vehNoclip and "Veh Noclip: ON" or "Veh Noclip: OFF"; vehNoclipBtn.BackgroundColor3 = ST.vehNoclip and COL.on or COL.bgBtn
	vehPassBtn.Text = ST.vehBulletPass and "Bullet Pass: ON" or "Bullet Pass: OFF"; vehPassBtn.BackgroundColor3 = ST.vehBulletPass and COL.on or COL.bgBtn
	dmg50Btn.Text = ST.dmg50 and "Dmg 50: ON" or "Dmg 50: OFF"; dmg50Btn.BackgroundColor3 = ST.dmg50 and COL.on or COL.bgBtn
	antiLockBtn.Text = ST.antiLock and "Anti-Lock: ON" or "Anti-Lock: OFF"; antiLockBtn.BackgroundColor3 = ST.antiLock and COL.on or COL.bgBtn
	aimBtn.Text = ST.aim and "Head Aim (RMB): ON" or "Head Aim (RMB): OFF"; aimBtn.BackgroundColor3 = ST.aim and COL.on or COL.bgBtn
	silentBtn.Text = ST.silent and "Silent Aim: ON" or "Silent Aim: OFF"; silentBtn.BackgroundColor3 = ST.silent and COL.on or COL.bgBtn
	modeBtn.Text = ST.snap and "Mode: Snap" or "Mode: Smooth"; modeBtn.BackgroundColor3 = ST.snap and COL.red or COL.bgBtn
	wallBtn.Text = ST.wall and "Wall Check: ON" or "Wall Check: OFF"; wallBtn.BackgroundColor3 = ST.wall and COL.on or COL.bgBtn
	knockBtn.Text = ST.skipKnock and "Skip Knock: ON" or "Skip Knock: OFF"; knockBtn.BackgroundColor3 = ST.skipKnock and COL.on or COL.bgBtn
	leadBtn.Text = ST.lead and "Prediksi: ON" or "Prediksi: OFF"; leadBtn.BackgroundColor3 = ST.lead and COL.on or COL.bgBtn
	dropBtn.Text = ST.drop and "Drop Comp: ON" or "Drop Comp: OFF"; dropBtn.BackgroundColor3 = ST.drop and COL.on or COL.bgBtn
	espBtn.Text = ST.esp and "Full-Body ESP: ON" or "Full-Body ESP: OFF"; espBtn.BackgroundColor3 = ST.esp and COL.on or COL.bgBtn
	figBtn.Text = ST.fig and "Box & Figur: ON" or "Box & Figur: OFF"; figBtn.BackgroundColor3 = ST.fig and COL.on or COL.bgBtn
	nameBtn.Text = ST.nameTag and "Nama: ON" or "Nama: OFF"; nameBtn.BackgroundColor3 = ST.nameTag and COL.on or COL.bgBtn
	syncMiscUI()
end

onClick(mulBtn, function() ST.mult = math.floor((math.min(ST.mult * 1.25, 3.0) * 100) + 0.5) / 100; saveCfg(false) end)
onClick(resetBtn, function() ST.mult = 1.0; saveCfg(false) end)
onClick(noclipBtn, function() ST.noclip = not ST.noclip; if not ST.noclip then restoreNoclip() else stepNoclip(plr.Character) end; refreshBtns(); saveCfg(false) end)
onClick(vehNoclipBtn, function() ST.vehNoclip = not ST.vehNoclip; if not ST.vehNoclip then restoreVeh() else stepVeh(plr.Character) end; refreshBtns(); saveCfg(false) end)
onClick(vehPassBtn, function() ST.vehBulletPass = not ST.vehBulletPass; applyVehPass(ST.vehBulletPass); refreshBtns(); saveCfg(false) end)
onClick(dmg50Btn, function() ST.dmg50 = not ST.dmg50; applyDmg50(ST.dmg50); refreshBtns(); saveCfg(false) end)
onClick(antiLockBtn, function() ST.antiLock = not ST.antiLock; local c = plr.Character; if ST.antiLock then stepAntiLock(c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")) else clearAntiLock(c) end; refreshBtns(); saveCfg(false) end)
onClick(aimBtn, function() ST.aim = not ST.aim; if not ST.aim then ST.lockedPlr, ST.aimPt = nil, nil end; refreshBtns(); saveCfg(false) end)
onClick(silentBtn, function() ST.silent = not ST.silent; if ST.silent then scanSilent() else ST.silentPt = nil; if not ST.rmb then ST.lockedPlr = nil end end; refreshBtns(); saveCfg(false) end)
onClick(modeBtn, function() ST.snap = not ST.snap; refreshBtns(); saveCfg(false) end)
onClick(aimYMinusBtn, function() setAimY(ST.aimY - 0.1); saveCfg(false) end)
onClick(aimYPlusBtn, function() setAimY(ST.aimY + 0.1); saveCfg(false) end)
onClick(wallBtn, function() ST.wall = not ST.wall; table.clear(CACHE.vis); refreshBtns(); saveCfg(false) end)
onClick(knockBtn, function() ST.skipKnock = not ST.skipKnock; refreshBtns(); saveCfg(false) end)
onClick(leadBtn, function() ST.lead = not ST.lead; refreshBtns(); saveCfg(false) end)
onClick(dropBtn, function() ST.drop = not ST.drop; refreshBtns(); saveCfg(false) end)
onClick(minusBtn, function() ST.fov = math.max(ST.fov - 20, 40); syncMiscUI(); saveCfg(false) end)
onClick(plusBtn, function() ST.fov = math.min(ST.fov + 20, 450); syncMiscUI(); saveCfg(false) end)
onClick(espBtn, function() ST.esp = not ST.esp; if not ST.esp then for _, e in pairs(CACHE.visuals) do hideVis(e) end end; refreshBtns(); saveCfg(false) end)
onClick(espDistMinusBtn, function() ST.espDist = math.max(ST.espDist - 25, 40); syncMiscUI(); saveCfg(false) end)
onClick(espDistPlusBtn, function() ST.espDist = math.min(ST.espDist + 25, 500); syncMiscUI(); saveCfg(false) end)
onClick(figBtn, function() ST.fig = not ST.fig; refreshBtns(); saveCfg(false) end)
onClick(nameBtn, function() ST.nameTag = not ST.nameTag; refreshBtns(); saveCfg(false) end)
onClick(saveCfgBtn, function() saveCfg(true) end)
onClick(resetCfgBtn, function()
	ST.mult, ST.noclip, ST.vehNoclip, ST.vehBulletPass, ST.dmg50, ST.antiLock, ST.aim, ST.silent, ST.silentPt, ST.snap, ST.wall, ST.skipKnock, ST.lead, ST.drop, ST.fov, ST.esp, ST.espDist, ST.fig, ST.nameTag = 1.0, false, false, false, false, false, false, false, nil, true, true, true, false, false, 140, true, 250, true, true
	clearAntiLock(plr.Character); restoreNoclip(); restoreVeh(); restoreVehPass(); restoreDmg50(); setAimY(0.0); ST.lockedPlr, ST.aimPt = nil, nil; refreshBtns(); saveCfg(false)
	noteLbl.Text = "Config direset ke bawaan."
end)

plr.CharacterAdded:Connect(function(nc)
	ST.lockedPlr, ST.aimPt, ST.silentPt = nil, nil, nil
	table.clear(CACHE.noclipParts); table.clear(CACHE.vehParts); table.clear(CACHE.vis)
	if ST.antiLock then stepAntiLock(nc, nc:FindFirstChild("HumanoidRootPart"), nc:FindFirstChildOfClass("Humanoid")) end
end)

local function hookZone(p)
	if not p:IsA("BasePart") then return end
	p.Touched:Connect(function(hit)
		local c = plr.Character
		local zn = p:GetAttribute("ZoneName")
		if c and hit:IsDescendantOf(c) and typeof(zn) == "string" and zn ~= "" and zn ~= ST.zone then ST.zone = zn; zoneLbl.Text = "Zona: " .. zn end
	end)
end
local zf = WS:FindFirstChild("Zones")
if zf then for _, ch in ipairs(zf:GetChildren()) do hookZone(ch) end; zf.ChildAdded:Connect(hookZone) end

UIS.InputBegan:Connect(function(inp, gp)
	if inp.UserInputType == Enum.UserInputType.MouseButton2 then ST.rmb = true end
	if not gp and inp.KeyCode == Enum.KeyCode.Insert then mainFrame.Visible = not mainFrame.Visible; syncMiscUI() end
end)
UIS.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton2 then ST.rmb = false; if not ST.silent then ST.lockedPlr, ST.aimPt = nil, nil end end
end)

local accT, accU, accV = 0, 0, 0
RunSvc.RenderStepped:Connect(function(dt)
	local cam = WS.CurrentCamera; local now = os.clock(); accT += dt
	if accT >= 0.015 then
		local sd = accT; accT = 0
		local holdR = ST.rmb or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if (ST.silent or (ST.aim and holdR)) and cam then
			local h, rp = pickTarget(cam, cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5, now)
			ST.lockedPlr = rp
			if h and rp then
				local pt = aimPoint(rp, h, rp.Character, cam.CFrame.Position, sd)
				ST.silentPt = ST.silent and pt or nil; ST.aimPt = (ST.aim and holdR) and pt or nil
				aimTargetLbl.Text = (ST.aim and holdR) and ("Aim Target: " .. rp.Name .. " [LOCKED]") or ("Silent Target: " .. rp.Name)
			else ST.silentPt, ST.aimPt = nil, nil; aimTargetLbl.Text = (ST.aim and holdR) and "Aim Target: - [RMB]" or "Silent Target: -" end
		else
			ST.silentPt, ST.aimPt = nil, nil; if not holdR then ST.lockedPlr = nil end
			aimTargetLbl.Text = ST.aim and "Aim Target: - (Hold RMB)" or "Aim Target: -"
		end
	end
	if cam and ST.aim and ST.aimPt then
		setVis(centerDot, true)
		local lcf = CFrame.lookAt(cam.CFrame.Position, ST.aimPt)
		cam.CFrame = ST.snap and lcf or cam.CFrame:Lerp(lcf, math.clamp(dt * 45, 0, 1))
	else setVis(centerDot, false) end

	if cam and ST.esp then
		local myR = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local myP = (myR and myR:IsA("BasePart")) and myR.Position or cam.CFrame.Position
		local vp = cam.ViewportSize; local fs = vp.Y / (2 * math.tan(math.rad(math.max(cam.FieldOfView, 1) * 0.5))); local a = math.clamp(dt * 28, 0.25, 1)
		local act = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= plr then act[p] = true; drawEspPlayer(p, getVis(p), cam, vp, myP, fs, a, now) end end
		for p in pairs(CACHE.visuals) do if not act[p] then delVis(p) end end
	else for _, e in pairs(CACHE.visuals) do hideVis(e) end end

	if mainFrame.Visible then
		for i = 1, #CACHE.petals do
			local it = CACHE.petals[i]; it.y += it.vy * dt
			if it.y > PANEL_H + 12 then it.y = -12; it.x = (i * 67) % (PANEL_W - 24) end
			it.f.Position = UDim2.new(0, it.x + (math.sin((now * 1.4) + it.ph) * it.amp), 0, it.y)
			it.f.Rotation = (it.f.Rotation + (it.rot * dt)) % 360
		end
		accU += dt
		if accU >= 0.1 then
			accU = 0; local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local v = r and r.AssemblyLinearVelocity or Vector3.zero
			speedLbl.Text = string.format("Speed: %d | Mult: %.2fx", math.floor(math.sqrt((v.X * v.X) + (v.Z * v.Z)) + 0.5), ST.mult)
		end
	end
end)

RunSvc.Heartbeat:Connect(function(dt)
	local c = plr.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); local r = c and c:FindFirstChild("HumanoidRootPart")
	if ST.antiLock and c then stepAntiLock(c, r, h) end
	if ST.noclip and c then stepNoclip(c) end
	accV += dt
	if accV >= 0.6 then
		accV = 0
		if ST.vehBulletPass then applyVehPass(true) end
	end
	local m = ST.vehNoclip and c and stepVeh(c) or nil
	if not ST.vehNoclip and next(CACHE.vehOrig) ~= nil then restoreVeh() end
	local actV = (m ~= nil and #CACHE.vehParts > 0)
	fixSlopeAndPush(c, r, h, m, actV)
	if not actV and ST.mult > 1.0 and h and r then
		local md = h.MoveDirection; local mag = math.sqrt((md.X * md.X) + (md.Z * md.Z))
		if mag > 0.05 then
			local b = h.WalkSpeed > 0 and h.WalkSpeed or 16
			local cv = r.AssemblyLinearVelocity; local a = math.clamp(dt * 8, 0, 1)
			r.AssemblyLinearVelocity = Vector3.new(lerpNum(cv.X, (md.X / mag) * b * ST.mult, a), cv.Y, lerpNum(cv.Z, (md.Z / mag) * b * ST.mult, a))
		end
	end
end)

loadCfg(); refreshBtns()
if ST.antiLock then local c = plr.Character; stepAntiLock(c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")) end
if ST.silent then scanSilent() end
if ST.noclip then stepNoclip(plr.Character) end
if ST.vehNoclip then stepVeh(plr.Character) end
if ST.vehBulletPass then applyVehPass(true) end
if ST.dmg50 then applyDmg50(true) endlocal Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local Http = game:GetService("HttpService")
local WS = game:GetService("Workspace")
local RS = game:GetService("ReplicatedStorage")
local CG = game:GetService("CoreGui")
local RunSvc = game:FindFirstChildOfClass("RunService") or game:GetService("RunService")

local plr = Players.LocalPlayer
if not plr then return end

local pGui = plr:FindFirstChildOfClass("PlayerGui") or plr:WaitForChild("PlayerGui", 5)
local GUI_NAME = "ZoneSpeedGui"
local CFG_FILE = "ZoneSpeedGui_Config.json"
local CFG_KEY = "__ZoneSpeedGuiSavedConfig"
local SAKURA_IMG = "rbxassetid://10586979345"

for _, parentObj in ipairs({ pGui, CG }) do
	if parentObj then
		local prev = parentObj:FindFirstChild(GUI_NAME)
		if prev then pcall(function() prev:Destroy() end) end
	end
end

local gui = Instance.new("ScreenGui")
gui.Name = GUI_NAME
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 100
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
if not pcall(function() gui.Parent = pGui end) or not gui.Parent then
	pcall(function() gui.Parent = CG end)
end

local espFolder = Instance.new("Folder")
espFolder.Name = "EspOverlay"
espFolder.Parent = gui

-- Palet Yozakura (Malam Gelap + Sakura Pink + Ivory)
local COL = {
	bgMain = Color3.fromRGB(16, 13, 21),
	bgCard = Color3.fromRGB(27, 20, 33),
	bgBtn = Color3.fromRGB(39, 28, 46),
	borderSakura = Color3.fromRGB(244, 167, 192),
	borderRose = Color3.fromRGB(142, 76, 104),
	textMain = Color3.fromRGB(255, 245, 249),
	textMuted = Color3.fromRGB(205, 179, 192),
	sakura = Color3.fromRGB(249, 168, 212),
	on = Color3.fromRGB(34, 197, 94),
	pinkAccent = Color3.fromRGB(219, 112, 165),
	red = Color3.fromRGB(225, 29, 72),
	crim = Color3.fromRGB(255, 55, 85),
	pol = Color3.fromRGB(56, 165, 255),
	civ = Color3.fromRGB(255, 255, 255),
	knock = Color3.fromRGB(168, 162, 178),
	outline = Color3.fromRGB(14, 10, 18),
	hpHi = Color3.fromRGB(74, 222, 128),
	hpMid = Color3.fromRGB(251, 191, 36),
	hpLo = Color3.fromRGB(244, 63, 94),
}

local ST = {
	mult = 1.0,
	noclip = false,
	vehNoclip = false,
	vehBulletPass = false,
	dmg50 = false,
	antiLock = false,
	aim = false,
	silent = false,
	rmb = false,
	snap = true,
	wall = true,
	skipKnock = true,
	lead = false,
	drop = false,
	fov = 140,
	aimY = 0.0,
	esp = true,
	espDist = 250,
	fig = true,
	nameTag = true,
	lockedPlr = nil,
	aimPt = nil,
	silentPt = nil,
	scanned = false,
	hookMsg = "Silent Hook: Idle",
	zone = nil,
	jitter = false,
	lastSpeed = "",
	lastAim = "",
}

local CACHE = {
	noclipParts = {},
	vehOrig = setmetatable({}, { __mode = "k" }),
	vehPass = setmetatable({}, { __mode = "k" }),
	vehParts = {},
	dmgOrig = {},
	hooks = {},
	velMap = setmetatable({}, { __mode = "k" }),
	vis = {},
	side = {},
	visuals = {},
	petals = {},
}

local RAY = {
	aim = RaycastParams.new(),
	aimFilter = {},
	ground = RaycastParams.new(),
	groundFilter = {},
}
RAY.aim.FilterType = Enum.RaycastFilterType.Exclude
RAY.ground.FilterType = Enum.RaycastFilterType.Exclude

local function lerpNum(a, b, t) return a + ((b - a) * t) end
local function lerpAng(a, b, t)
	local d = ((b - a + 180) % 360) - 180
	return a + (d * t)
end
local function r1(n)
	if typeof(n) ~= "number" or n ~= n then return 0.0 end
	return (n >= 0 and math.floor((n * 10) + 0.5) or math.ceil((n * 10) - 0.5)) / 10
end
local function corner(o, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = o
end
local function stroke(o, c, th, tr)
	local s = Instance.new("UIStroke")
	s.Color = c
	s.Thickness = th or 1
	s.Transparency = tr or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = o
end
local function grad(o, c1, c2, rot)
	local g = Instance.new("UIGradient")
	g.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c1), ColorSequenceKeypoint.new(1, c2) })
	g.Rotation = rot or 90
	g.Parent = o
end
local function setVis(o, v)
	if o then pcall(function() if o.Visible ~= v then o.Visible = v end end) end
end
local function styleBtn(b, bg, sz)
	if not b then return end
	b.BackgroundColor3 = bg
	b.TextColor3 = COL.textMain
	b.TextSize = sz or 11
	b.Font = Enum.Font.GothamBold
	b.BorderSizePixel = 0
	b.AutoButtonColor = true
	corner(b, 6)
	stroke(b, COL.borderSakura, 1, 0.68)
end
local function onClick(b, fn)
	if b and typeof(b.MouseButton1Click) == "RBXScriptSignal" then
		b.MouseButton1Click:Connect(function() pcall(fn) end)
	end
end

local function makeCard(name, parent, x, y, w, h, kanji, label, acc)
	local f = Instance.new("Frame")
	f.Name = name
	f.Size = UDim2.new(0, w, 0, h)
	f.Position = UDim2.new(0, x, 0, y)
	f.BackgroundColor3 = COL.bgCard
	f.BackgroundTransparency = 0.14
	f.BorderSizePixel = 0
	f.ZIndex = 12
	f.Parent = parent
	corner(f, 8)
	stroke(f, COL.borderRose, 1, 0.25)
	grad(f, Color3.fromRGB(38, 26, 46), Color3.fromRGB(20, 15, 26), 135)

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 3, 0, 14)
	bar.Position = UDim2.new(0, 8, 0, 8)
	bar.BackgroundColor3 = acc or COL.sakura
	bar.BorderSizePixel = 0
	bar.ZIndex = 13
	bar.Parent = f
	corner(bar, 2)

	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, -24, 0, 18)
	t.Position = UDim2.new(0, 16, 0, 6)
	t.BackgroundTransparency = 1
	t.Text = kanji .. "  •  " .. string.upper(label)
	t.TextColor3 = acc or COL.sakura
	t.TextSize = 10
	t.Font = Enum.Font.GothamBlack
	t.TextXAlignment = Enum.TextXAlignment.Left
	t.ZIndex = 13
	t.Parent = f

	local div = Instance.new("Frame")
	div.Size = UDim2.new(1, -16, 0, 1)
	div.Position = UDim2.new(0, 8, 0, 26)
	div.BackgroundColor3 = COL.borderSakura
	div.BackgroundTransparency = 0.68
	div.BorderSizePixel = 0
	div.ZIndex = 13
	div.Parent = f
	return f
end

local PANEL_W, PANEL_H = 766, 446
local mainFrame = Instance.new("Frame")
mainFrame.Name = "MainFrame"
mainFrame.Size = UDim2.new(0, PANEL_W, 0, PANEL_H)
mainFrame.Position = UDim2.new(0, 20, 0.5, -(PANEL_H * 0.5))
mainFrame.BackgroundColor3 = COL.bgMain
mainFrame.BorderSizePixel = 0
mainFrame.ClipsDescendants = true
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.Visible = true
mainFrame.ZIndex = 10
mainFrame.Parent = gui
corner(mainFrame, 11)
stroke(mainFrame, COL.borderSakura, 1.35, 0.15)
grad(mainFrame, Color3.fromRGB(28, 18, 34), Color3.fromRGB(13, 10, 18), 115)

local sakuraBg = Instance.new("ImageLabel")
sakuraBg.Name = "SakuraTreeBackground"
sakuraBg.Size = UDim2.new(1, 0, 1, 0)
sakuraBg.BackgroundTransparency = 1
sakuraBg.Image = SAKURA_IMG
sakuraBg.ImageColor3 = Color3.fromRGB(255, 196, 218)
sakuraBg.ImageTransparency = 0.72
sakuraBg.ScaleType = Enum.ScaleType.Crop
sakuraBg.ZIndex = 10
sakuraBg.Parent = mainFrame
corner(sakuraBg, 11)

local sakuraTint = Instance.new("Frame")
sakuraTint.Name = "SakuraTintOverlay"
sakuraTint.Size = UDim2.new(1, 0, 1, 0)
sakuraTint.BackgroundColor3 = Color3.fromRGB(22, 14, 28)
sakuraTint.BackgroundTransparency = 0.42
sakuraTint.BorderSizePixel = 0
sakuraTint.ZIndex = 11
sakuraTint.Parent = mainFrame
corner(sakuraTint, 11)

local petalsLayer = Instance.new("Frame")
petalsLayer.Name = "SakuraPetals"
petalsLayer.Size = UDim2.new(1, 0, 1, 0)
petalsLayer.BackgroundTransparency = 1
petalsLayer.ZIndex = 11
petalsLayer.Parent = mainFrame

for i = 1, 12 do
	local p = Instance.new("Frame")
	local sz = (i % 3) + 5
	p.Size = UDim2.new(0, sz + 2, 0, sz)
	p.Position = UDim2.new(0, (i * 61) % (PANEL_W - 24), 0, (i * 43) % PANEL_H)
	p.BackgroundColor3 = (i % 2 == 0) and Color3.fromRGB(251, 182, 206) or Color3.fromRGB(255, 228, 238)
	p.BackgroundTransparency = 0.45
	p.Rotation = (i * 29) % 360
	p.BorderSizePixel = 0
	p.ZIndex = 11
	p.Parent = petalsLayer
	corner(p, 999)
	CACHE.petals[i] = { f = p, x = p.Position.X.Offset, y = p.Position.Y.Offset, vy = 18 + (i * 2), amp = 10 + (i % 4) * 3, ph = i * 0.85, rot = (i % 2 == 0 and 1 or -1) * (35 + i * 3) }
end

local header = Instance.new("Frame")
header.Name = "Header"
header.Size = UDim2.new(1, -16, 0, 50)
header.Position = UDim2.new(0, 8, 0, 8)
header.BackgroundColor3 = COL.bgCard
header.BackgroundTransparency = 0.1
header.BorderSizePixel = 0
header.ZIndex = 12
header.Parent = mainFrame
corner(header, 8)
stroke(header, COL.borderSakura, 1, 0.35)
grad(header, Color3.fromRGB(45, 28, 54), Color3.fromRGB(22, 16, 29), 90)

local badge = Instance.new("Frame")
badge.Size = UDim2.new(0, 36, 0, 36)
badge.Position = UDim2.new(0, 7, 0.5, -18)
badge.BackgroundColor3 = Color3.fromRGB(68, 22, 46)
badge.BorderSizePixel = 0
badge.ZIndex = 13
badge.Parent = header
corner(badge, 18)
stroke(badge, COL.sakura, 1.35, 0.1)
grad(badge, Color3.fromRGB(190, 56, 112), Color3.fromRGB(62, 18, 40), 90)

local badgeTxt = Instance.new("TextLabel")
badgeTxt.Size = UDim2.new(1, 0, 1, 0)
badgeTxt.BackgroundTransparency = 1
badgeTxt.Text = "桜"
badgeTxt.TextColor3 = COL.sakura
badgeTxt.TextSize = 16
badgeTxt.Font = Enum.Font.GothamBlack
badgeTxt.ZIndex = 14
badgeTxt.Parent = badge

local function mkLbl(parent, x, y, w, h, txt, col, sz, font, align)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(0, w, 0, h)
	l.Position = UDim2.new(0, x, 0, y)
	l.BackgroundTransparency = 1
	l.Text = txt
	l.TextColor3 = col
	l.TextSize = sz
	l.Font = font
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.ZIndex = 13
	l.Parent = parent
	return l
end

mkLbl(header, 50, 7, 240, 18, "ZONESPEED  夜桜", COL.textMain, 13, Enum.Font.GothamBlack)
mkLbl(header, 50, 26, 240, 14, "Yozakura Blossom Edition • [Insert]", COL.sakura, 10, Enum.Font.GothamMedium)
local zoneLbl = mkLbl(header, 290, 15, 185, 20, "Zona: -", COL.textMain, 11, Enum.Font.GothamBold)
local speedLbl = Instance.new("TextLabel")
speedLbl.Size = UDim2.new(0, 270, 0, 20)
speedLbl.Position = UDim2.new(1, -278, 0.5, -10)
speedLbl.BackgroundTransparency = 1
speedLbl.Text = "Speed: 0 | Mult: 1.00x"
speedLbl.TextColor3 = COL.sakura
speedLbl.TextSize = 12
speedLbl.Font = Enum.Font.GothamBold
speedLbl.TextXAlignment = Enum.TextXAlignment.Right
speedLbl.ZIndex = 13
speedLbl.Parent = header

local BY, CW, CGAP = 66, 242, 12
local C1, C2 = 8, 8 + 242 + 12
local C3 = C2 + 242 + 12

local moveCard = makeCard("MovementSection", mainFrame, C1, BY, CW, 212, "移動", "Movement & Defense", COL.pinkAccent)
local cfgCard = makeCard("ConfigSection", mainFrame, C1, BY + 220, CW, 152, "設定", "Config & Preset", COL.on)
local aimCard = makeCard("AimbotSection", mainFrame, C2, BY, CW, 372, "照準", "Aimbot & Silent Aim", COL.red)
local espCard = makeCard("EspSection", mainFrame, C3, BY, CW, 190, "視覚", "ESP & Visuals", COL.sakura)
local statusCard = makeCard("StatusSection", mainFrame, C3, BY + 200, CW, 172, "状態", "Status & Info", COL.sakura)

local function mkBtn(parent, xs, xo, y, ws, wo, h, txt, bg, sz)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(ws, wo, 0, h)
	b.Position = UDim2.new(xs, xo, 0, y)
	b.Text = txt
	b.ZIndex = 13
	b.Parent = parent
	styleBtn(b, bg, sz or 11)
	return b
end

local mulBtn = mkBtn(moveCard, 0, 8, 35, 0.62, -10, 32, "Kali x1.25", COL.pinkAccent, 12)
local resetBtn = mkBtn(moveCard, 0.62, 2, 35, 0.38, -10, 32, "Reset", COL.bgBtn, 12)
local noclipBtn = mkBtn(moveCard, 0, 8, 74, 0.5, -10, 32, "Noclip: OFF", COL.bgBtn)
local vehNoclipBtn = mkBtn(moveCard, 0.5, 2, 74, 0.5, -10, 32, "Veh Noclip: OFF", COL.bgBtn)
local antiLockBtn = mkBtn(moveCard, 0, 8, 113, 0.5, -10, 32, "Anti-Lock: OFF", COL.bgBtn)
local vehPassBtn = mkBtn(moveCard, 0.5, 2, 113, 0.5, -10, 32, "Bullet Pass: OFF", COL.bgBtn)

local moveHint = mkLbl(moveCard, 8, 152, CW - 16, 52, "Bullet Pass tembus part kendaraan. Anti-Lock: micro-jitter. Noclip tembus rintangan.", COL.textMuted, 10, Enum.Font.Gotham)
moveHint.TextWrapped = true
moveHint.TextYAlignment = Enum.TextYAlignment.Top

local aimBtn = mkBtn(aimCard, 0, 8, 35, 0.62, -10, 32, "Head Aim (RMB): OFF", COL.bgBtn)
local modeBtn = mkBtn(aimCard, 0.62, 2, 35, 0.38, -10, 32, "Mode: Snap", COL.red)
local silentBtn = mkBtn(aimCard, 0, 8, 75, 1, -16, 32, "Silent Aim: OFF", COL.bgBtn)

local fovLbl = mkLbl(aimCard, 8, 115, 92, 30, "FOV: 140", COL.textMain, 11, Enum.Font.GothamBold)
local minusBtn = mkBtn(aimCard, 0.42, 0, 115, 0.28, -4, 30, "- FOV", COL.bgBtn)
local plusBtn = mkBtn(aimCard, 0.7, 2, 115, 0.3, -8, 30, "+ FOV", COL.bgBtn)

local aimYLbl = mkLbl(aimCard, 8, 151, 102, 30, "Aim Y: +0.0", COL.textMain, 11, Enum.Font.GothamBold)
local aimYMinusBtn = mkBtn(aimCard, 0.46, 0, 151, 0.26, -4, 30, "- Aim Y", COL.bgBtn)
local aimYPlusBtn = mkBtn(aimCard, 0.72, 2, 151, 0.28, -8, 30, "+ Aim Y", COL.bgBtn)

local wallBtn = mkBtn(aimCard, 0, 8, 189, 0.5, -10, 32, "Wall Check: ON", COL.on)
local knockBtn = mkBtn(aimCard, 0.5, 2, 189, 0.5, -10, 32, "Skip Knock: ON", COL.on)
local leadBtn = mkBtn(aimCard, 0, 8, 229, 0.5, -10, 32, "Prediksi: OFF", COL.bgBtn)
local dropBtn = mkBtn(aimCard, 0.5, 2, 229, 0.5, -10, 32, "Drop Comp: OFF", COL.bgBtn)
local dmg50Btn = mkBtn(aimCard, 0, 8, 269, 1, -16, 32, "Dmg 50: OFF", COL.bgBtn)

local espBtn = mkBtn(espCard, 0, 8, 35, 1, -16, 32, "Full-Body ESP: ON", COL.on)
local espDistLbl = mkLbl(espCard, 8, 73, 102, 30, "ESP Dist: 250", COL.textMain, 11, Enum.Font.GothamBold)
local espDistMinusBtn = mkBtn(espCard, 0.46, 0, 73, 0.26, -4, 30, "- Dist", COL.bgBtn)
local espDistPlusBtn = mkBtn(espCard, 0.72, 2, 73, 0.28, -8, 30, "+ Dist", COL.bgBtn)
local figBtn = mkBtn(espCard, 0, 8, 111, 0.5, -10, 32, "Box & Figur: ON", COL.on)
local nameBtn = mkBtn(espCard, 0.5, 2, 111, 0.5, -10, 32, "Nama: ON", COL.on)

local saveCfgBtn = mkBtn(cfgCard, 0, 8, 35, 0.5, -10, 32, "Save CFG", COL.on)
local resetCfgBtn = mkBtn(cfgCard, 0.5, 2, 35, 0.5, -10, 32, "Reset CFG", Color3.fromRGB(136, 19, 55))
local cfgHint = mkLbl(cfgCard, 8, 74, CW - 16, 66, "Simpan pengaturan ke memori & file konfigurasi agar otomatis termuat saat skrip dijalankan kembali.", COL.textMuted, 10, Enum.Font.Gotham)
cfgHint.TextWrapped = true
cfgHint.TextYAlignment = Enum.TextYAlignment.Top

local aimTargetLbl = mkLbl(statusCard, 8, 33, CW - 16, 18, "Aim Target: -", COL.sakura, 11, Enum.Font.GothamBold)
local silentStatusLbl = mkLbl(statusCard, 8, 53, CW - 16, 18, "Silent Hook: Idle", Color3.fromRGB(244, 114, 182), 10, Enum.Font.GothamMedium)
local noteLbl = mkLbl(statusCard, 8, 77, CW - 16, 82, "ESP: Criminal Merah • Polisi Biru • Warga Putih.", COL.textMuted, 10, Enum.Font.Gotham)
noteLbl.TextWrapped = true
noteLbl.TextYAlignment = Enum.TextYAlignment.Top

local fovCircle = Instance.new("Frame")
fovCircle.Name = "FovCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
fovCircle.Size = UDim2.new(0, ST.fov * 2, 0, ST.fov * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Visible = false
fovCircle.ZIndex = 5
fovCircle.Parent = gui
corner(fovCircle, 999)
stroke(fovCircle, COL.sakura, 1.8, 0.2)

local centerDot = Instance.new("Frame")
centerDot.Name = "CenterLockDot"
centerDot.AnchorPoint = Vector2.new(0.5, 0.5)
centerDot.Position = UDim2.new(0.5, 0, 0.5, 0)
centerDot.Size = UDim2.new(0, 7, 0, 7)
centerDot.BackgroundColor3 = COL.red
centerDot.BorderSizePixel = 0
centerDot.Visible = false
centerDot.ZIndex = 20
centerDot.Parent = gui
corner(centerDot, 999)
stroke(centerDot, COL.sakura, 1, 0.15)

local LOCK_ATTRS = { "Locked", "IsLocked", "AimTarget", "Target", "LockedBy", "TargetPlayer" }
local BODY_PARTS = {
	"Head", "UpperTorso", "LowerTorso", "Torso",
	"LeftUpperArm", "LeftLowerArm", "LeftHand", "Left Arm",
	"RightUpperArm", "RightLowerArm", "RightHand", "Right Arm",
	"LeftUpperLeg", "LeftLowerLeg", "LeftFoot", "Left Leg",
	"RightUpperLeg", "RightLowerLeg", "RightFoot", "Right Leg",
}

local function clearAntiLock(c)
	ST.jitter = false
	pcall(function() if c then c:SetAttribute("AntiAimLock", nil) end end)
end

local function stepAntiLock(c, root, hum)
	if not ST.antiLock or not c then return end
	pcall(function()
		c:SetAttribute("AntiAimLock", true)
		for _, k in ipairs(LOCK_ATTRS) do
			if c:GetAttribute(k) ~= nil then c:SetAttribute(k, nil) end
		end
	end)
	if root and root:IsA("BasePart") and not ST.vehNoclip and not (hum and hum.SeatPart) then
		ST.jitter = not ST.jitter
		local off = Vector3.new(ST.jitter and 0.32 or -0.32, 0, ST.jitter and -0.32 or 0.32)
		local cf, vel = root.CFrame, root.AssemblyLinearVelocity
		pcall(function() root.CFrame = cf + off; root.AssemblyLinearVelocity = vel end)
		task.defer(function()
			if ST.antiLock and root and root.Parent then
				pcall(function() root.CFrame = cf; root.AssemblyLinearVelocity = vel end)
			end
		end)
	end
end

local function restoreNoclip()
	for p, orig in pairs(CACHE.noclipParts) do
		if p and p.Parent then pcall(function() p.CanCollide = orig end) end
		CACHE.noclipParts[p] = nil
	end
end

local function stepNoclip(c)
	if not ST.noclip or not c then return end
	for _, o in ipairs(c:GetDescendants()) do
		if o:IsA("BasePart") then
			if CACHE.noclipParts[o] == nil then CACHE.noclipParts[o] = o.CanCollide end
			if o.CanCollide then pcall(function() o.CanCollide = false end) end
		end
	end
end

local function isVehModel(m)
	if not m or not m:IsA("Model") or m == plr.Character then return false end
	if m:FindFirstChildWhichIsA("VehicleSeat", true) or m:FindFirstChildWhichIsA("DriveSeat", true) then return true end
	local n = string.lower(m.Name)
	return string.find(n, "veh", 1, true) or string.find(n, "car", 1, true) or string.find(n, "truck", 1, true) or string.find(n, "bike", 1, true) or string.find(n, "heli", 1, true) or string.find(n, "boat", 1, true)
end

local function restoreVehPass()
	for p, prev in pairs(CACHE.vehPass) do
		if p and p.Parent and typeof(prev) == "table" then
			pcall(function()
				p.CanCollide = prev[1]
				p.CanQuery = prev[2]
			end)
		end
		CACHE.vehPass[p] = nil
	end
end

local function applyVehPass(on)
	if not on then restoreVehPass(); return end
	for _, m in ipairs(WS:GetDescendants()) do
		if isVehModel(m) then
			for _, o in ipairs(m:GetDescendants()) do
				if o:IsA("BasePart") and not (o.Parent and o.Parent:FindFirstChildOfClass("Humanoid")) then
					if CACHE.vehPass[o] == nil then
						CACHE.vehPass[o] = { o.CanCollide, o.CanQuery }
					end
					if o.CanCollide or o.CanQuery then
						pcall(function()
							o.CanCollide = false
							o.CanQuery = false
						end)
					end
				end
			end
		end
	end
end

local function restoreDmg50()
	for _, item in ipairs(CACHE.dmgOrig) do
		pcall(function()
			if item.tbl and item.key ~= nil then item.tbl[item.key] = item.val end
		end)
	end
	table.clear(CACHE.dmgOrig)
end

local function applyDmg50(on)
	if not on then
		restoreDmg50()
		noteLbl.Text = "Dmg 50: OFF (nilai awal dipulihkan)."
		return
	end
	if typeof(getgc) ~= "function" then
		noteLbl.Text = "Dmg 50: executor tidak mendukung getgc."
		return
	end
	restoreDmg50()
	local seen, hits = {}, 0
	local function scan(t, d)
		if typeof(t) ~= "table" or d > 2 or seen[t] then return end
		seen[t] = true
		local c = 0
		for k, v in pairs(t) do
			c += 1; if c > 50 then break end
			if typeof(v) == "number" then
				local ks = string.lower(tostring(k))
				if string.find(ks, "dmg", 1, true) or string.find(ks, "damage", 1, true) then
					pcall(function()
						t[k] = 50
						table.insert(CACHE.dmgOrig, { tbl = t, key = k, val = v })
						hits += 1
					end)
				end
			elseif typeof(v) == "table" and d < 2 then
				scan(v, d + 1)
			end
		end
	end
	local ok, gc = pcall(getgc, true)
	if ok and typeof(gc) == "table" then
		for i = 1, math.min(#gc, 3500) do
			if typeof(gc[i]) == "table" then pcall(scan, gc[i], 1) end
		end
	end
	noteLbl.Text = hits > 0 and ("Dmg 50: ON (" .. hits .. " field diubah ke 50).") or "Dmg 50: ON (0 field GC cocok; cek server)."
end

local function getVeh(c)
	if not c then return nil end
	local h = c:FindFirstChildOfClass("Humanoid")
	local sp = h and h.SeatPart
	if sp and sp:IsA("BasePart") then
		local m = sp:FindFirstAncestorOfClass("Model")
		return (m and m ~= c) and m or sp.Parent
	end
	return nil
end

local function restoreVeh()
	for p, orig in pairs(CACHE.vehOrig) do
		if p and p.Parent then pcall(function() p.CanCollide = orig end) end
		CACHE.vehOrig[p] = nil
	end
	table.clear(CACHE.vehParts)
end

local function isSupportPart(p)
	local s = string.lower(p.Name)
	return string.find(s, "wheel", 1, true) or string.find(s, "tire", 1, true) or string.find(s, "axle", 1, true)
		or string.find(s, "floor", 1, true) or string.find(s, "ground", 1, true) or string.find(s, "skid", 1, true)
		or string.find(s, "suspension", 1, true)
end

local function stepVeh(c)
	if not ST.vehNoclip then return end
	local m = getVeh(c)
	if not m then restoreVeh(); return end
	table.clear(CACHE.vehParts)
	local minY = math.huge
	for _, o in ipairs(m:GetDescendants()) do
		if o:IsA("BasePart") and not o:IsDescendantOf(c) then
			table.insert(CACHE.vehParts, o)
			if CACHE.vehOrig[o] == nil then CACHE.vehOrig[o] = o.CanCollide end
			local by = o.Position.Y - (o.Size.Y * 0.5)
			if by < minY then minY = by end
		end
	end
	local band = minY + 2.25
	for _, p in ipairs(CACHE.vehParts) do
		local by = p.Position.Y - (p.Size.Y * 0.5)
		local keep = ((by <= band) or isSupportPart(p)) and (CACHE.vehOrig[p] ~= false)
		if p.CanCollide ~= keep then pcall(function() p.CanCollide = keep end) end
	end
	return m
end

local function fixSlopeAndPush(c, root, hum, m, activeVeh)
	if activeVeh and m and root and root:IsA("BasePart") then
		local lowY, lowP = math.huge, nil
		for _, p in ipairs(CACHE.vehParts) do
			if p and p.Parent then
				local by = p.Position.Y - (p.Size.Y * 0.5)
				if by < lowY then lowY = by; lowP = p end
			end
		end
		if lowP then
			RAY.groundFilter[1], RAY.groundFilter[2] = c, m
			RAY.ground.FilterDescendantsInstances = RAY.groundFilter
			local hit = WS:Raycast(Vector3.new(lowP.Position.X, lowP.Position.Y + 0.8, lowP.Position.Z), Vector3.new(0, -4.2, 0), RAY.ground)
			if hit and hit.Instance and hit.Instance.CanCollide then
				local minAllow = hit.Position.Y + 0.05
				if lowY < minAllow then
					local lift = minAllow - lowY
					if lift > 0.04 and lift < 1.8 then
						local cf, v = root.CFrame, root.AssemblyLinearVelocity
						pcall(function()
							root.CFrame = cf + Vector3.new(0, lift, 0)
							if v.Y < 0 then root.AssemblyLinearVelocity = Vector3.new(v.X, 0, v.Z) end
						end)
					end
				end
			end
		end
	end
	if not root or not root:IsA("BasePart") or (not ST.noclip and not activeVeh) then return end
	local v = root.AssemblyLinearVelocity
	local md = hum and hum.MoveDirection or Vector3.zero
	local fMd, fV = Vector3.new(md.X, 0, md.Z), Vector3.new(v.X, 0, v.Z)
	if fMd.Magnitude > 0.22 and fV.Magnitude > (activeVeh and 14 or 6) then
		if fMd.Unit:Dot(fV.Unit) < (activeVeh and -0.75 or -0.65) then
			local spd = activeVeh and math.max(fV.Magnitude * 0.85, 14) or (math.clamp(((hum and hum.WalkSpeed > 0) and hum.WalkSpeed or 16) * ST.mult, 12, 48) * fMd.Magnitude)
			root.AssemblyLinearVelocity = Vector3.new(fMd.Unit.X * spd, v.Y, fMd.Unit.Z * spd)
		end
	end
end

local function setAimY(val)
	local clean = r1(val)
	if math.abs(clean) < 0.0001 then clean = 0.0 end
	ST.aimY = math.clamp(clean, -2.5, 3.5)
	aimYLbl.Text = string.format("Aim Y: %+.1f", ST.aimY)
end

local function syncMiscUI()
	fovCircle.Size = UDim2.new(0, ST.fov * 2, 0, ST.fov * 2)
	setVis(fovCircle, (ST.aim or ST.silent) and mainFrame.Visible)
	fovLbl.Text = "FOV: " .. tostring(ST.fov)
	setAimY(ST.aimY)
	espDistLbl.Text = "ESP Dist: " .. tostring(ST.espDist)
	silentStatusLbl.Text = ST.hookMsg
end

local function buildCfg()
	local out = {}
	for _, k in ipairs({ "mult", "noclip", "vehNoclip", "vehBulletPass", "dmg50", "antiLock", "aim", "silent", "snap", "wall", "skipKnock", "lead", "drop", "fov", "aimY", "esp", "espDist", "fig", "nameTag" }) do
		out[k] = ST[k]
	end
	return out
end

local function saveCfg(show)
	local c = buildCfg()
	pcall(function() _G[CFG_KEY] = c end)
	pcall(function() shared[CFG_KEY] = c end)
	if typeof(writefile) == "function" then pcall(function() writefile(CFG_FILE, Http:JSONEncode(c)) end) end
	if show then noteLbl.Text = "Config tersimpan (" .. os.date("%H:%M:%S") .. ")." end
end

local function loadCfg()
	local d = nil
	pcall(function() if typeof(_G[CFG_KEY]) == "table" then d = _G[CFG_KEY] end end)
	if not d then pcall(function() if typeof(shared[CFG_KEY]) == "table" then d = shared[CFG_KEY] end end) end
	if not d and typeof(isfile) == "function" and typeof(readfile) == "function" then
		local ok, ex = pcall(isfile, CFG_FILE)
		if ok and ex then
			local okR, raw = pcall(readfile, CFG_FILE)
			if okR and typeof(raw) == "string" and raw ~= "" then
				local okJ, dec = pcall(function() return Http:JSONDecode(raw) end)
				if okJ and typeof(dec) == "table" then d = dec end
			end
		end
	end
	if typeof(d) ~= "table" then return end
	for k in pairs(buildCfg()) do
		if d[k] ~= nil and typeof(d[k]) == typeof(ST[k]) then ST[k] = d[k] end
	end
	ST.mult = math.clamp(ST.mult, 1.0, 3.0)
	ST.fov = math.clamp(math.floor(ST.fov + 0.5), 40, 450)
	ST.espDist = math.clamp(math.floor(ST.espDist + 0.5), 40, 500)
	setAimY(ST.aimY)
end

local ROLE_KEYS = { "Team", "TeamName", "Role", "Job", "Class", "Faction", "Side", "Wanted", "Criminal", "IsCriminal", "Police", "IsPolice", "Crime", "Bounty" }
local function classify(txt, col)
	if typeof(txt) == "BrickColor" then
		local bn = string.lower(txt.Name)
		if string.find(bn, "red", 1, true) or string.find(bn, "crimson", 1, true) or string.find(bn, "maroon", 1, true) then return "CRIMINAL" end
		if string.find(bn, "blue", 1, true) or string.find(bn, "navy", 1, true) or string.find(bn, "cyan", 1, true) then return "POLICE" end
		if string.find(bn, "white", 1, true) or string.find(bn, "institutional", 1, true) then return "CIVILIAN" end
		col = txt.Color
	end
	if typeof(txt) == "string" and txt ~= "" then
		local s = string.lower(txt)
		if string.find(s, "crim", 1, true) or string.find(s, "rob", 1, true) or string.find(s, "thief", 1, true) or string.find(s, "bandit", 1, true) or string.find(s, "gang", 1, true) or string.find(s, "outlaw", 1, true) or string.find(s, "want", 1, true) or string.find(s, "penjahat", 1, true) or string.find(s, "pencuri", 1, true) or string.find(s, "perampok", 1, true) or string.find(s, "maling", 1, true) or string.find(s, "red", 1, true) then return "CRIMINAL" end
		if string.find(s, "pol", 1, true) or string.find(s, "cop", 1, true) or string.find(s, "swat", 1, true) or string.find(s, "sheriff", 1, true) or string.find(s, "guard", 1, true) or string.find(s, "officer", 1, true) or string.find(s, "blue", 1, true) then return "POLICE" end
		if string.find(s, "civ", 1, true) or string.find(s, "cit", 1, true) or string.find(s, "warga", 1, true) or string.find(s, "innocent", 1, true) or string.find(s, "resident", 1, true) or string.find(s, "public", 1, true) or string.find(s, "white", 1, true) then return "CIVILIAN" end
	end
	if typeof(col) == "Color3" then
		if col.R > 0.52 and col.G < 0.42 and col.B < 0.42 then return "CRIMINAL" end
		if col.B > 0.52 and col.R < 0.48 then return "POLICE" end
		if col.R > 0.72 and col.G > 0.72 and col.B > 0.72 then return "CIVILIAN" end
	end
	return nil
end

local function checkRoleObj(obj, cur)
	if not obj or cur ~= "CIVILIAN" then return cur end
	for _, k in ipairs(ROLE_KEYS) do
		local a = obj:GetAttribute(k)
		local r = (a == true) and (string.find(string.lower(k), "pol", 1, true) and "POLICE" or "CRIMINAL") or classify(a, nil)
		if r then return r end
		local ch = obj:FindFirstChild(k)
		if ch then
			local cr = (ch:IsA("StringValue") and classify(ch.Value, nil))
				or (ch:IsA("Color3Value") and classify(nil, ch.Value))
				or (ch:IsA("BrickColorValue") and classify(ch.Value, nil))
				or (ch:IsA("BoolValue") and ch.Value and (string.find(string.lower(k), "pol", 1, true) and "POLICE" or "CRIMINAL"))
				or (ch:IsA("IntValue") or ch:IsA("NumberValue")) and (ch.Value > 0 and string.find(string.lower(k), "want", 1, true) and "CRIMINAL" or nil)
			if cr then return cr end
		end
	end
	return cur
end

local function getSide(p, char, now)
	local c = CACHE.side[p]
	if c and c.exp > now and c.char == char then return c.side end
	local side = "CIVILIAN"
	if p and p.Team then
		side = classify(p.Team.Name, nil)
			or (p.Team.TeamColor and classify(p.Team.TeamColor, nil))
			or side
	end
	side = checkRoleObj(p, side)
	side = checkRoleObj(char, side)
	if side == "CIVILIAN" and p then
		local ls = p:FindFirstChild("leaderstats")
		if ls then
			for _, v in ipairs(ls:GetChildren()) do
				if v:IsA("ValueBase") then
					local lr = classify(tostring(v.Value), typeof(v.Value) == "Color3" and v.Value or nil) or classify(v.Name, nil)
					if lr then side = lr; break end
				end
			end
		end
	end
	CACHE.side[p] = { side = side, char = char, exp = now + 0.35 }
	return side
end

local function sideCol(s) return s == "CRIMINAL" and COL.crim or (s == "POLICE" and COL.pol or COL.civ) end

local function isAlly(p, char)
	if not p or p == plr then return true end
	if plr.Team and p.Team and plr.Team == p.Team then return true end
	return false
end

local function isKnocked(p, char, hum, root)
	if char then
		local st = tostring(char:GetAttribute("RRState") or "")
		if string.find(string.lower(st), "knock") or string.find(string.lower(st), "down") or string.find(string.lower(st), "dead") then return true end
		if tostring(char:GetAttribute("RRLayout") or "") == "Crawl" or tostring(char:GetAttribute("KnockedBy") or "") ~= "" then return true end
		for _, k in ipairs({ "Knocked", "IsKnocked", "KnockedDown", "Downed", "Ragdoll" }) do
			if char:GetAttribute(k) == true or (char:FindFirstChild(k) and char[k]:IsA("BoolValue") and char[k].Value) then return true end
		end
	end
	if hum then
		local gs = hum:GetState()
		if gs == Enum.HumanoidStateType.PlatformStanding or gs == Enum.HumanoidStateType.FallingDown or gs == Enum.HumanoidStateType.Physics or gs == Enum.HumanoidStateType.Dead then return true end
	end
	if root and root:IsA("BasePart") and (not hum or not hum.Sit) and math.abs(root.CFrame.UpVector.Y) < 0.45 then return true end
	return false
end

local function canSeeHead(p, head, char, now)
	if not ST.wall then return true end
	local c = CACHE.vis[p]
	if c and c.exp > now then return c.v end
	local cam = WS.CurrentCamera
	if not cam then return false end
	RAY.aimFilter[1], RAY.aimFilter[2] = plr.Character, char
	RAY.aim.FilterDescendantsInstances = RAY.aimFilter
	local vis = (WS:Raycast(cam.CFrame.Position, head.Position - cam.CFrame.Position, RAY.aim) == nil)
	CACHE.vis[p] = { v = vis, exp = now + 0.1 }
	return vis
end

local function evalTarget(p, cam, cx, cy, orig, now)
	if not p or p == plr or not p.Parent then return nil, nil end
	local char = p.Character
	if isAlly(p, char) then return nil, nil end
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not hum or hum.Health <= 0 or not head or not head:IsA("BasePart") or char:FindFirstChildOfClass("ForceField") then return nil, nil end
	if ST.skipKnock and isKnocked(p, char, hum, root) then return nil, nil end
	local d3 = (head.Position - orig).Magnitude
	if d3 > 250 then return nil, nil end
	local sp, on = cam:WorldToViewportPoint(head.Position)
	if not on or sp.Z <= 0 then return nil, nil end
	local d2 = math.sqrt(((sp.X - cx) ^ 2) + ((sp.Y - cy) ^ 2))
	if d2 > ST.fov or not canSeeHead(p, head, char, now) then return nil, nil end
	return head, d3 + (d2 * 0.35)
end

local function pickTarget(cam, cx, cy, now)
	local myR = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	local orig = (myR and myR:IsA("BasePart")) and myR.Position or cam.CFrame.Position
	if ST.lockedPlr then
		local h = evalTarget(ST.lockedPlr, cam, cx, cy, orig, now)
		if h then return h, ST.lockedPlr end
	end
	local bestH, bestP, bestS = nil, nil, math.huge
	for _, p in ipairs(Players:GetPlayers()) do
		local h, sc = evalTarget(p, cam, cx, cy, orig, now)
		if h and sc and sc < bestS then bestS, bestH, bestP = sc, h, p end
	end
	return bestH, bestP
end

local function aimPoint(p, head, char, camOrig, dt)
	local pos = head.Position
	if ST.lead then
		local r = char and char:FindFirstChild("HumanoidRootPart")
		local rv = (r and r:IsA("BasePart") and r.AssemblyLinearVelocity.Magnitude > head.AssemblyLinearVelocity.Magnitude) and r.AssemblyLinearVelocity or head.AssemblyLinearVelocity
		if rv.Magnitude < 1.5 then rv = Vector3.zero end
		local sm = (CACHE.velMap[p] or rv):Lerp(rv, math.clamp(dt * 14, 0, 1))
		CACHE.velMap[p] = sm
		pos = pos + (sm * math.clamp(((pos - camOrig).Magnitude / 550) * (sm.Magnitude > 28 and 1.15 or 1.0), 0, 0.35))
	end
	if ST.drop then
		pos = pos + Vector3.new(0, math.clamp(((pos - camOrig).Magnitude / 100) * 0.25, 0, 0.85), 0)
	end
	return pos + Vector3.new(0, ST.aimY, 0)
end

local function scanSilent()
	if ST.scanned then return end
	ST.scanned = true
	if typeof(getgc) ~= "function" or typeof(hookfunction) ~= "function" then
		ST.hookMsg = "Silent Hook: API terbatas"; syncMiscUI(); return
	end
	task.spawn(function()
		local nHook = 0
		local function hookTbl(t, d)
			if typeof(t) ~= "table" or d > 2 then return end
			local c = 0
			for k, v in pairs(t) do
				c += 1; if c > 40 then break end
				if typeof(v) == "function" and not CACHE.hooks[v] then
					local ks = string.lower(tostring(k))
					if string.find(ks, "ray", 1, true) or string.find(ks, "shoot", 1, true) or string.find(ks, "fire", 1, true) or string.find(ks, "aim", 1, true) or string.find(ks, "target", 1, true) then
						local ok, orig = pcall(hookfunction, v, function(...)
							local old = CACHE.hooks[v]
							if ST.silent and ST.silentPt and typeof(old) == "function" then
								local args = { ... }
								for i = 1, #args do if typeof(args[i]) == "Vector3" then args[i] = ST.silentPt end end
								return old(unpack(args))
							end
							return typeof(old) == "function" and old(...) or nil
						end)
						if ok and typeof(orig) == "function" then CACHE.hooks[v] = orig; nHook += 1 end
					end
				elseif typeof(v) == "table" and d < 2 then hookTbl(v, d + 1) end
			end
		end
		local okG, gc = pcall(getgc, true)
		if okG and typeof(gc) == "table" then
			for i = 1, math.min(#gc, 3500) do if typeof(gc[i]) == "table" then pcall(hookTbl, gc[i], 1) end end
		end
		ST.hookMsg = nHook > 0 and ("Silent Hook: " .. nHook .. " fungsi") or "Silent Hook: 0 cocok (pakai Head Aim)"
		syncMiscUI()
	end)
end

local function getVis(p)
	if CACHE.visuals[p] then return CACHE.visuals[p] end
	local sides, parts = {}, {}
	for i = 1, 4 do
		local f = Instance.new("Frame"); f.BackgroundColor3 = COL.civ; f.BackgroundTransparency = 0.06; f.BorderSizePixel = 0; f.Visible = false; f.ZIndex = 4; f.Parent = espFolder; sides[i] = f
	end
	for i, pn in ipairs(BODY_PARTS) do
		local f = Instance.new("Frame"); f.AnchorPoint = Vector2.new(0.5, 0.5); f.BackgroundColor3 = COL.civ; f.BackgroundTransparency = 0.3; f.BorderSizePixel = 0; f.Visible = false; f.ZIndex = 2; f.Parent = espFolder
		corner(f, pn == "Head" and 999 or 4); stroke(f, COL.outline, 1, 0.25); parts[i] = f
	end
	local hpBg = Instance.new("Frame"); hpBg.BackgroundColor3 = Color3.fromRGB(14, 16, 22); hpBg.BackgroundTransparency = 0.15; hpBg.BorderSizePixel = 0; hpBg.Visible = false; hpBg.ZIndex = 4; hpBg.Parent = espFolder; corner(hpBg, 3)
	local hpFill = Instance.new("Frame"); hpFill.BackgroundColor3 = COL.hpHi; hpFill.BackgroundTransparency = 0.05; hpFill.BorderSizePixel = 0; hpFill.Visible = false; hpFill.ZIndex = 5; hpFill.Parent = espFolder; corner(hpFill, 2)
	local top = Instance.new("TextLabel"); top.AnchorPoint = Vector2.new(0.5, 1); top.BackgroundColor3 = Color3.fromRGB(14, 16, 22); top.BackgroundTransparency = 0.16; top.BorderSizePixel = 0; top.TextSize = 11; top.Font = Enum.Font.GothamBold; top.Visible = false; top.ZIndex = 5; top.Parent = espFolder; corner(top, 5)
	local bot = Instance.new("TextLabel"); bot.AnchorPoint = Vector2.new(0.5, 0); bot.BackgroundColor3 = Color3.fromRGB(14, 16, 22); bot.BackgroundTransparency = 0.16; bot.BorderSizePixel = 0; bot.TextSize = 11; bot.Font = Enum.Font.GothamBold; bot.Visible = false; bot.ZIndex = 5; bot.Parent = espFolder; corner(bot, 5)
	local tr = Instance.new("Frame"); tr.AnchorPoint = Vector2.new(0.5, 0.5); tr.BackgroundColor3 = COL.sakura; tr.BackgroundTransparency = 0.3; tr.BorderSizePixel = 0; tr.Visible = false; tr.ZIndex = 1; tr.Parent = espFolder
	local e = { sides = sides, parts = parts, pSt = {}, hpBg = hpBg, hpFill = hpFill, top = top, bot = bot, tr = tr, box = nil, hpR = nil, tPos = nil, bPos = nil, trPos = nil }
	CACHE.visuals[p] = e
	return e
end

local function hideVis(e)
	if not e then return end
	e.box = nil; e.hpR = nil; e.tPos = nil; e.bPos = nil; e.trPos = nil
	for i = 1, 4 do setVis(e.sides[i], false) end
	for i = 1, #BODY_PARTS do e.pSt[i] = nil; setVis(e.parts[i], false) end
	setVis(e.hpBg, false); setVis(e.hpFill, false); setVis(e.top, false); setVis(e.bot, false); setVis(e.tr, false)
end

local function delVis(p)
	if ST.lockedPlr == p then ST.lockedPlr, ST.aimPt, ST.silentPt = nil, nil, nil end
	CACHE.velMap[p], CACHE.vis[p], CACHE.side[p] = nil, nil, nil
	local e = CACHE.visuals[p]
	if e then
		pcall(function()
			for i = 1, 4 do e.sides[i]:Destroy() end
			for i = 1, #BODY_PARTS do e.parts[i]:Destroy() end
			e.hpBg:Destroy(); e.hpFill:Destroy(); e.top:Destroy(); e.bot:Destroy(); e.tr:Destroy()
		end)
		CACHE.visuals[p] = nil
	end
end
Players.PlayerRemoving:Connect(delVis)

local function drawEspPlayer(p, e, cam, vp, myPos, fovScale, a, now)
	local char = p.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local head = char and char:FindFirstChild("Head")
	if not hum or hum.Health <= 0 or not root or not root:IsA("BasePart") then hideVis(e); return end
	local dist = math.floor((root.Position - myPos).Magnitude + 0.5)
	if dist > ST.espDist then hideVis(e); return end
	local cs, on = cam:WorldToViewportPoint(root.Position)
	if not on or cs.Z <= 0 then hideVis(e); return end
	local ts = cam:WorldToViewportPoint((head and head.Position or root.Position) + Vector3.new(0, 1.35, 0))
	local bs = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.25, 0))
	local bh = math.max(math.abs(bs.Y - ts.Y), 20)
	local bw = math.max(bh * 0.56, 14)
	local lx, ty = cs.X - (bw * 0.5), ts.Y
	e.box = e.box and { l = lerpNum(e.box.l, lx, a), t = lerpNum(e.box.t, ty, a), w = lerpNum(e.box.w, bw, a), h = lerpNum(e.box.h, bh, a) } or { l = lx, t = ty, w = bw, h = bh }
	lx, ty, bw, bh = e.box.l, e.box.t, e.box.w, e.box.h

	local sc = getSide(p, char, now)
	local sCol = sideCol(sc)
	local kn = isKnocked(p, char, hum, root)
	local fCol = ((ST.aim or ST.silent) and ST.lockedPlr == p) and COL.sakura or (kn and COL.knock or sCol)

	if ST.fig then
		local s = e.sides
		local rects = { { lx, ty, bw, 2 }, { lx, ty + bh - 2, bw, 2 }, { lx, ty, 2, bh }, { lx + bw - 2, ty, 2, bh } }
		for i = 1, 4 do setVis(s[i], true); s[i].BackgroundColor3 = fCol; s[i].Position = UDim2.new(0, rects[i][1], 0, rects[i][2]); s[i].Size = UDim2.new(0, rects[i][3], 0, rects[i][4]) end
		for i, pn in ipairs(BODY_PARTS) do
			local part = char:FindFirstChild(pn); local pf = e.parts[i]
			if part and part:IsA("BasePart") then
				local pCs, pOn = cam:WorldToViewportPoint(part.CFrame.Position)
				if pOn and pCs.Z > 0.1 then
					local inv = fovScale / pCs.Z
					local pw, ph = math.max(part.Size.X * inv, 3), math.max(part.Size.Y * inv, 3)
					local upS = cam:WorldToViewportPoint(part.CFrame.Position + (part.CFrame.UpVector * 1.2))
					local rot = upS.Z > 0.1 and (math.deg(math.atan2(upS.Y - pCs.Y, upS.X - pCs.X)) + 90) or 0
					local st = e.pSt[i]
					st = st and { x = lerpNum(st.x, pCs.X, a), y = lerpNum(st.y, pCs.Y, a), w = lerpNum(st.w, pw, a), h = lerpNum(st.h, ph, a), r = lerpAng(st.r, rot, a) } or { x = pCs.X, y = pCs.Y, w = pw, h = ph, r = rot }
					e.pSt[i] = st; setVis(pf, true); pf.BackgroundColor3 = fCol; pf.Position = UDim2.new(0, st.x, 0, st.y); pf.Size = UDim2.new(0, st.w, 0, st.h); pf.Rotation = st.r
				else e.pSt[i] = nil; setVis(pf, false) end
			else e.pSt[i] = nil; setVis(pf, false) end
		end
	else
		for i = 1, 4 do setVis(e.sides[i], false) end
		for i = 1, #BODY_PARTS do e.pSt[i] = nil; setVis(e.parts[i], false) end
	end

	local hr = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
	e.hpR = e.hpR and lerpNum(e.hpR, hr, a) or hr
	local hbh = math.max(bh, 12); local hbx = lx - 8
	setVis(e.hpBg, true); e.hpBg.Position = UDim2.new(0, hbx, 0, ty); e.hpBg.Size = UDim2.new(0, 4, 0, hbh)
	local fh = math.max(math.floor((hbh - 2) * e.hpR + 0.5), e.hpR > 0.01 and 2 or 0)
	local hCol = fCol == COL.sakura and COL.sakura or (e.hpR > 0.55 and COL.hpHi or (e.hpR > 0.25 and COL.hpMid or COL.hpLo))
	setVis(e.hpFill, fh > 0); e.hpFill.BackgroundColor3 = hCol; e.hpFill.Position = UDim2.new(0, hbx + 1, 0, ty + hbh - 1 - fh); e.hpFill.Size = UDim2.new(0, 2, 0, fh)

	if ST.nameTag then
		local dn = (p.DisplayName ~= "" and p.DisplayName ~= p.Name) and (p.DisplayName .. " (@" .. p.Name .. ")") or p.Name
		local tx, tyy = lx + (bw * 0.5), math.max(ty - 6, 20)
		e.tPos = e.tPos and { x = lerpNum(e.tPos.x, tx, a), y = lerpNum(e.tPos.y, tyy, a) } or { x = tx, y = tyy }
		setVis(e.top, true); e.top.Text = " " .. dn .. " "; e.top.TextColor3 = sCol; e.top.Size = UDim2.new(0, math.max(bw + 110, 126), 0, 18); e.top.Position = UDim2.new(0, e.tPos.x, 0, e.tPos.y)
	else setVis(e.top, false) end

	local bx, by = lx + (bw * 0.5), math.min(ty + bh + 5, vp.Y - 22)
	e.bPos = e.bPos and { x = lerpNum(e.bPos.x, bx, a), y = lerpNum(e.bPos.y, by, a) } or { x = bx, y = by }
	setVis(e.bot, true); e.bot.Text = string.format(" %d stud%s ", dist, kn and " • [KNOCK]" or ""); e.bot.TextColor3 = sCol; e.bot.Size = UDim2.new(0, math.max(bw + 34, 76), 0, 18); e.bot.Position = UDim2.new(0, e.bPos.x, 0, e.bPos.y)

	local trGoal = { x1 = vp.X * 0.5, y1 = vp.Y, x2 = cs.X, y2 = bs.Y }
	e.trPos = e.trPos and { x1 = lerpNum(e.trPos.x1, trGoal.x1, a), y1 = lerpNum(e.trPos.y1, trGoal.y1, a), x2 = lerpNum(e.trPos.x2, trGoal.x2, a), y2 = lerpNum(e.trPos.y2, trGoal.y2, a) } or trGoal
	local dx, dy = e.trPos.x2 - e.trPos.x1, e.trPos.y2 - e.trPos.y1
	local len = math.sqrt((dx * dx) + (dy * dy))
	setVis(e.tr, len >= 2)
	if len >= 2 then e.tr.BackgroundColor3 = fCol; e.tr.Position = UDim2.new(0, (e.trPos.x1 + e.trPos.x2) * 0.5, 0, (e.trPos.y1 + e.trPos.y2) * 0.5); e.tr.Size = UDim2.new(0, len, 0, 1.5); e.tr.Rotation = math.deg(math.atan2(dy, dx)) end
end

local function refreshBtns()
	noclipBtn.Text = ST.noclip and "Noclip: ON" or "Noclip: OFF"; noclipBtn.BackgroundColor3 = ST.noclip and COL.on or COL.bgBtn
	vehNoclipBtn.Text = ST.vehNoclip and "Veh Noclip: ON" or "Veh Noclip: OFF"; vehNoclipBtn.BackgroundColor3 = ST.vehNoclip and COL.on or COL.bgBtn
	vehPassBtn.Text = ST.vehBulletPass and "Bullet Pass: ON" or "Bullet Pass: OFF"; vehPassBtn.BackgroundColor3 = ST.vehBulletPass and COL.on or COL.bgBtn
	dmg50Btn.Text = ST.dmg50 and "Dmg 50: ON" or "Dmg 50: OFF"; dmg50Btn.BackgroundColor3 = ST.dmg50 and COL.on or COL.bgBtn
	antiLockBtn.Text = ST.antiLock and "Anti-Lock: ON" or "Anti-Lock: OFF"; antiLockBtn.BackgroundColor3 = ST.antiLock and COL.on or COL.bgBtn
	aimBtn.Text = ST.aim and "Head Aim (RMB): ON" or "Head Aim (RMB): OFF"; aimBtn.BackgroundColor3 = ST.aim and COL.on or COL.bgBtn
	silentBtn.Text = ST.silent and "Silent Aim: ON" or "Silent Aim: OFF"; silentBtn.BackgroundColor3 = ST.silent and COL.on or COL.bgBtn
	modeBtn.Text = ST.snap and "Mode: Snap" or "Mode: Smooth"; modeBtn.BackgroundColor3 = ST.snap and COL.red or COL.bgBtn
	wallBtn.Text = ST.wall and "Wall Check: ON" or "Wall Check: OFF"; wallBtn.BackgroundColor3 = ST.wall and COL.on or COL.bgBtn
	knockBtn.Text = ST.skipKnock and "Skip Knock: ON" or "Skip Knock: OFF"; knockBtn.BackgroundColor3 = ST.skipKnock and COL.on or COL.bgBtn
	leadBtn.Text = ST.lead and "Prediksi: ON" or "Prediksi: OFF"; leadBtn.BackgroundColor3 = ST.lead and COL.on or COL.bgBtn
	dropBtn.Text = ST.drop and "Drop Comp: ON" or "Drop Comp: OFF"; dropBtn.BackgroundColor3 = ST.drop and COL.on or COL.bgBtn
	espBtn.Text = ST.esp and "Full-Body ESP: ON" or "Full-Body ESP: OFF"; espBtn.BackgroundColor3 = ST.esp and COL.on or COL.bgBtn
	figBtn.Text = ST.fig and "Box & Figur: ON" or "Box & Figur: OFF"; figBtn.BackgroundColor3 = ST.fig and COL.on or COL.bgBtn
	nameBtn.Text = ST.nameTag and "Nama: ON" or "Nama: OFF"; nameBtn.BackgroundColor3 = ST.nameTag and COL.on or COL.bgBtn
	syncMiscUI()
end

onClick(mulBtn, function() ST.mult = math.floor((math.min(ST.mult * 1.25, 3.0) * 100) + 0.5) / 100; saveCfg(false) end)
onClick(resetBtn, function() ST.mult = 1.0; saveCfg(false) end)
onClick(noclipBtn, function() ST.noclip = not ST.noclip; if not ST.noclip then restoreNoclip() else stepNoclip(plr.Character) end; refreshBtns(); saveCfg(false) end)
onClick(vehNoclipBtn, function() ST.vehNoclip = not ST.vehNoclip; if not ST.vehNoclip then restoreVeh() else stepVeh(plr.Character) end; refreshBtns(); saveCfg(false) end)
onClick(vehPassBtn, function() ST.vehBulletPass = not ST.vehBulletPass; applyVehPass(ST.vehBulletPass); refreshBtns(); saveCfg(false) end)
onClick(dmg50Btn, function() ST.dmg50 = not ST.dmg50; applyDmg50(ST.dmg50); refreshBtns(); saveCfg(false) end)
onClick(antiLockBtn, function() ST.antiLock = not ST.antiLock; local c = plr.Character; if ST.antiLock then stepAntiLock(c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")) else clearAntiLock(c) end; refreshBtns(); saveCfg(false) end)
onClick(aimBtn, function() ST.aim = not ST.aim; if not ST.aim then ST.lockedPlr, ST.aimPt = nil, nil end; refreshBtns(); saveCfg(false) end)
onClick(silentBtn, function() ST.silent = not ST.silent; if ST.silent then scanSilent() else ST.silentPt = nil; if not ST.rmb then ST.lockedPlr = nil end end; refreshBtns(); saveCfg(false) end)
onClick(modeBtn, function() ST.snap = not ST.snap; refreshBtns(); saveCfg(false) end)
onClick(aimYMinusBtn, function() setAimY(ST.aimY - 0.1); saveCfg(false) end)
onClick(aimYPlusBtn, function() setAimY(ST.aimY + 0.1); saveCfg(false) end)
onClick(wallBtn, function() ST.wall = not ST.wall; table.clear(CACHE.vis); refreshBtns(); saveCfg(false) end)
onClick(knockBtn, function() ST.skipKnock = not ST.skipKnock; refreshBtns(); saveCfg(false) end)
onClick(leadBtn, function() ST.lead = not ST.lead; refreshBtns(); saveCfg(false) end)
onClick(dropBtn, function() ST.drop = not ST.drop; refreshBtns(); saveCfg(false) end)
onClick(minusBtn, function() ST.fov = math.max(ST.fov - 20, 40); syncMiscUI(); saveCfg(false) end)
onClick(plusBtn, function() ST.fov = math.min(ST.fov + 20, 450); syncMiscUI(); saveCfg(false) end)
onClick(espBtn, function() ST.esp = not ST.esp; if not ST.esp then for _, e in pairs(CACHE.visuals) do hideVis(e) end end; refreshBtns(); saveCfg(false) end)
onClick(espDistMinusBtn, function() ST.espDist = math.max(ST.espDist - 25, 40); syncMiscUI(); saveCfg(false) end)
onClick(espDistPlusBtn, function() ST.espDist = math.min(ST.espDist + 25, 500); syncMiscUI(); saveCfg(false) end)
onClick(figBtn, function() ST.fig = not ST.fig; refreshBtns(); saveCfg(false) end)
onClick(nameBtn, function() ST.nameTag = not ST.nameTag; refreshBtns(); saveCfg(false) end)
onClick(saveCfgBtn, function() saveCfg(true) end)
onClick(resetCfgBtn, function()
	ST.mult, ST.noclip, ST.vehNoclip, ST.vehBulletPass, ST.dmg50, ST.antiLock, ST.aim, ST.silent, ST.silentPt, ST.snap, ST.wall, ST.skipKnock, ST.lead, ST.drop, ST.fov, ST.esp, ST.espDist, ST.fig, ST.nameTag = 1.0, false, false, false, false, false, false, false, nil, true, true, true, false, false, 140, true, 250, true, true
	clearAntiLock(plr.Character); restoreNoclip(); restoreVeh(); restoreVehPass(); restoreDmg50(); setAimY(0.0); ST.lockedPlr, ST.aimPt = nil, nil; refreshBtns(); saveCfg(false)
	noteLbl.Text = "Config direset ke bawaan."
end)

plr.CharacterAdded:Connect(function(nc)
	ST.lockedPlr, ST.aimPt, ST.silentPt = nil, nil, nil
	table.clear(CACHE.noclipParts); table.clear(CACHE.vehParts); table.clear(CACHE.vis)
	if ST.antiLock then stepAntiLock(nc, nc:FindFirstChild("HumanoidRootPart"), nc:FindFirstChildOfClass("Humanoid")) end
end)

local function hookZone(p)
	if not p:IsA("BasePart") then return end
	p.Touched:Connect(function(hit)
		local c = plr.Character
		local zn = p:GetAttribute("ZoneName")
		if c and hit:IsDescendantOf(c) and typeof(zn) == "string" and zn ~= "" and zn ~= ST.zone then ST.zone = zn; zoneLbl.Text = "Zona: " .. zn end
	end)
end
local zf = WS:FindFirstChild("Zones")
if zf then for _, ch in ipairs(zf:GetChildren()) do hookZone(ch) end; zf.ChildAdded:Connect(hookZone) end

UIS.InputBegan:Connect(function(inp, gp)
	if inp.UserInputType == Enum.UserInputType.MouseButton2 then ST.rmb = true end
	if not gp and inp.KeyCode == Enum.KeyCode.Insert then mainFrame.Visible = not mainFrame.Visible; syncMiscUI() end
end)
UIS.InputEnded:Connect(function(inp)
	if inp.UserInputType == Enum.UserInputType.MouseButton2 then ST.rmb = false; if not ST.silent then ST.lockedPlr, ST.aimPt = nil, nil end end
end)

local accT, accU, accV = 0, 0, 0
RunSvc.RenderStepped:Connect(function(dt)
	local cam = WS.CurrentCamera; local now = os.clock(); accT += dt
	if accT >= 0.015 then
		local sd = accT; accT = 0
		local holdR = ST.rmb or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if (ST.silent or (ST.aim and holdR)) and cam then
			local h, rp = pickTarget(cam, cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5, now)
			ST.lockedPlr = rp
			if h and rp then
				local pt = aimPoint(rp, h, rp.Character, cam.CFrame.Position, sd)
				ST.silentPt = ST.silent and pt or nil; ST.aimPt = (ST.aim and holdR) and pt or nil
				aimTargetLbl.Text = (ST.aim and holdR) and ("Aim Target: " .. rp.Name .. " [LOCKED]") or ("Silent Target: " .. rp.Name)
			else ST.silentPt, ST.aimPt = nil, nil; aimTargetLbl.Text = (ST.aim and holdR) and "Aim Target: - [RMB]" or "Silent Target: -" end
		else
			ST.silentPt, ST.aimPt = nil, nil; if not holdR then ST.lockedPlr = nil end
			aimTargetLbl.Text = ST.aim and "Aim Target: - (Hold RMB)" or "Aim Target: -"
		end
	end
	if cam and ST.aim and ST.aimPt then
		setVis(centerDot, true)
		local lcf = CFrame.lookAt(cam.CFrame.Position, ST.aimPt)
		cam.CFrame = ST.snap and lcf or cam.CFrame:Lerp(lcf, math.clamp(dt * 45, 0, 1))
	else setVis(centerDot, false) end

	if cam and ST.esp then
		local myR = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		local myP = (myR and myR:IsA("BasePart")) and myR.Position or cam.CFrame.Position
		local vp = cam.ViewportSize; local fs = vp.Y / (2 * math.tan(math.rad(math.max(cam.FieldOfView, 1) * 0.5))); local a = math.clamp(dt * 28, 0.25, 1)
		local act = {}
		for _, p in ipairs(Players:GetPlayers()) do if p ~= plr then act[p] = true; drawEspPlayer(p, getVis(p), cam, vp, myP, fs, a, now) end end
		for p in pairs(CACHE.visuals) do if not act[p] then delVis(p) end end
	else for _, e in pairs(CACHE.visuals) do hideVis(e) end end

	if mainFrame.Visible then
		for i = 1, #CACHE.petals do
			local it = CACHE.petals[i]; it.y += it.vy * dt
			if it.y > PANEL_H + 12 then it.y = -12; it.x = (i * 67) % (PANEL_W - 24) end
			it.f.Position = UDim2.new(0, it.x + (math.sin((now * 1.4) + it.ph) * it.amp), 0, it.y)
			it.f.Rotation = (it.f.Rotation + (it.rot * dt)) % 360
		end
		accU += dt
		if accU >= 0.1 then
			accU = 0; local r = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			local v = r and r.AssemblyLinearVelocity or Vector3.zero
			speedLbl.Text = string.format("Speed: %d | Mult: %.2fx", math.floor(math.sqrt((v.X * v.X) + (v.Z * v.Z)) + 0.5), ST.mult)
		end
	end
end)

RunSvc.Heartbeat:Connect(function(dt)
	local c = plr.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); local r = c and c:FindFirstChild("HumanoidRootPart")
	if ST.antiLock and c then stepAntiLock(c, r, h) end
	if ST.noclip and c then stepNoclip(c) end
	accV += dt
	if accV >= 0.6 then
		accV = 0
		if ST.vehBulletPass then applyVehPass(true) end
	end
	local m = ST.vehNoclip and c and stepVeh(c) or nil
	if not ST.vehNoclip and next(CACHE.vehOrig) ~= nil then restoreVeh() end
	local actV = (m ~= nil and #CACHE.vehParts > 0)
	fixSlopeAndPush(c, r, h, m, actV)
	if not actV and ST.mult > 1.0 and h and r then
		local md = h.MoveDirection; local mag = math.sqrt((md.X * md.X) + (md.Z * md.Z))
		if mag > 0.05 then
			local b = h.WalkSpeed > 0 and h.WalkSpeed or 16
			local cv = r.AssemblyLinearVelocity; local a = math.clamp(dt * 8, 0, 1)
			r.AssemblyLinearVelocity = Vector3.new(lerpNum(cv.X, (md.X / mag) * b * ST.mult, a), cv.Y, lerpNum(cv.Z, (md.Z / mag) * b * ST.mult, a))
		end
	end
end)

loadCfg(); refreshBtns()
if ST.antiLock then local c = plr.Character; stepAntiLock(c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")) end
if ST.silent then scanSilent() end
if ST.noclip then stepNoclip(plr.Character) end
if ST.vehNoclip then stepVeh(plr.Character) end
if ST.vehBulletPass then applyVehPass(true) end
if ST.dmg50 then applyDmg50(true) end

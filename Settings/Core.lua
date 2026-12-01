local _, ns = ...

local SettingsUI = {}
SettingsUI.pages = {}
ns.Settings = SettingsUI

function SettingsUI:AddPage(page)
	self.pages[#self.pages + 1] = page
end

function SettingsUI:GetPage(key)
	for i = 1, #self.pages do
		if self.pages[i].key == key then
			return self.pages[i]
		end
	end
end

local function FitWidth(canvas)
	local width = canvas:GetWidth()
	if width and width > 40 and canvas.inner then
		canvas.inner:SetWidth(width - 40)
	end
end

function SettingsUI:Refresh()
	if not ns.UI then
		return
	end
	ns.UI.ApplyStyle()
	if not self.pages then
		return
	end
	for i = 1, #self.pages do
		local page = self.pages[i]
		if page.built and page.refresh and page.canvas then
			page.refresh(page.canvas)
		end
	end
end

function SettingsUI:Start()
	if self.started or not ns.db then
		return
	end
	self.started = true

	local rootCanvas
	for i = 1, #self.pages do
		local page = self.pages[i]
		local canvas = ns.UI.NewCanvas(page.withIcon)
		canvas:Hide()
		page.canvas = canvas
		page.built = false
		canvas:SetScript("OnShow", function(shown)
			FitWidth(shown)
			if not page.built then
				page.build(shown)
				page.built = true
			end
			if page.refresh then
				page.refresh(shown)
			end
		end)
		if page.root and not rootCanvas then
			rootCanvas = canvas
		end
	end
	self.rootCanvas = rootCanvas
	if rootCanvas then
		rootCanvas.name = "Zephyr"
	end

	ns.UI.ApplyStyle()

	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterCanvasLayoutSubcategory and Settings.RegisterAddOnCategory then
		local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, rootCanvas, "Zephyr")
		if ok and category then
			SettingsUI.category = category
			pcall(Settings.RegisterAddOnCategory, category)
			local function AddSub(frame, name)
				local added, sub = pcall(Settings.RegisterCanvasLayoutSubcategory, category, frame, name)
				if added and sub then
					pcall(Settings.RegisterAddOnCategory, sub)
				end
			end
			for i = 1, #self.pages do
				local page = self.pages[i]
				if not page.root then
					AddSub(page.canvas, page.title)
				end
			end
		end
	elseif InterfaceOptions_AddCategory and rootCanvas then
		InterfaceOptions_AddCategory(rootCanvas)
	end

	local listener = CreateFrame("Frame")
	listener:Hide()
	listener:RegisterEvent("GET_ITEM_INFO_RECEIVED")
	listener:SetScript("OnEvent", function()
		local lists = SettingsUI:GetPage("lists")
		if lists and lists.built and lists.canvas and lists.canvas:IsShown() and lists.refresh then
			lists.refresh(lists.canvas)
		end
	end)
end

function SettingsUI:Open()
	self:Start()
	if not self.rootCanvas then
		return
	end
	if Settings and Settings.OpenToCategory then
		local category = SettingsUI.category
		if category then
			-- Retail-style Settings wants the category ID; older builds take the object.
			local id = category.GetID and category:GetID() or category.ID
			if id and pcall(Settings.OpenToCategory, id) then
				return
			end
			if pcall(Settings.OpenToCategory, category) then
				return
			end
		end
		if pcall(Settings.OpenToCategory, "Zephyr") then
			return
		end
	end
	if InterfaceOptionsFrame_OpenToCategory then
		InterfaceOptionsFrame_OpenToCategory(self.rootCanvas)
		InterfaceOptionsFrame_OpenToCategory(self.rootCanvas)
	end
end

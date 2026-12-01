local _, ns = ...

-- Web links in chat become clickable (click shows the address ready to copy), and a small
-- button on the chat window shows its recent lines in a copyable box.

local LINK_TYPE = "zephyrurl"
local LINK_COLOR = "|cff7ec8e3"
local COPY_LINES = 300

local CHAT_EVENTS = {
	"CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM",
	"CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER",
	"CHAT_MSG_RAID_WARNING", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_CHANNEL",
	"CHAT_MSG_BN_WHISPER", "CHAT_MSG_BN_WHISPER_INFORM", "CHAT_MSG_INSTANCE_CHAT",
	"CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_SYSTEM",
}

local function IsAddress(word)
	return word:match("^https?://%S+") or word:match("^www%.%w[%w%-]*%.%S+")
end

local function Linkify(message)
	return (message:gsub("(%S+)", function(word)
		if word:find("|", 1, true) or not IsAddress(word) then
			return nil
		end
		return LINK_COLOR .. "|H" .. LINK_TYPE .. ":" .. word .. "|h[" .. word .. "]|h|r"
	end))
end

local function Filter(_, _, message, ...)
	if not ns:ModuleOn("chat") or type(message) ~= "string" or ns:IsSecret(message) then
		return false
	end
	if not message:find("://", 1, true) and not message:find("www.", 1, true) then
		return false
	end
	return false, Linkify(message), ...
end

local function ShowAddress(address)
	if not address or address == "" then
		return
	end
	if ns.UI and ns.UI.TextPopup then
		ns.UI.TextPopup("Link (Ctrl+C to copy)", address, { editable = false })
	else
		ns:Print(address)
	end
end

local function AddressFrom(...)
	for i = 1, select("#", ...) do
		local value = select(i, ...)
		if type(value) == "string" then
			local address = value:match(LINK_TYPE .. ":([^|]+)")
			if address then
				return address
			end
		elseif type(value) == "table" and type(value.options) == "string" then
			return value.options
		end
	end
	return nil
end

-- Forever: replacing link-click functions taints every link click, so use the link handler API.
local function InstallLinkHandler()
	if LinkUtil and LinkUtil.RegisterLinkHandler then
		pcall(LinkUtil.RegisterLinkHandler, LINK_TYPE, function(...)
			ShowAddress(AddressFrom(...))
		end)
		return
	end
	for i = 1, NUM_CHAT_WINDOWS or 10 do
		local frame = _G["ChatFrame" .. i]
		if frame and frame.HookScript then
			frame:HookScript("OnHyperlinkClick", function(_, link)
				if type(link) == "string" and link:sub(1, #LINK_TYPE + 1) == LINK_TYPE .. ":" then
					ShowAddress(link:sub(#LINK_TYPE + 2))
				end
			end)
		end
	end
end

local function PlainText(text)
	text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	text = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
	return text
end

local function CopyChat(frame)
	frame = frame or (SELECTED_CHAT_FRAME or DEFAULT_CHAT_FRAME)
	if not frame or not frame.GetNumMessages or not frame.GetMessageInfo then
		ns:Print("This chat window cannot be copied.")
		return
	end
	local count = frame:GetNumMessages() or 0
	local first = math.max(1, count - COPY_LINES + 1)
	local lines = {}
	for i = first, count do
		local text = frame:GetMessageInfo(i)
		if type(text) == "string" and not ns:IsSecret(text) then
			lines[#lines + 1] = PlainText(text)
		end
	end
	if #lines == 0 then
		ns:Print("Nothing to copy.")
		return
	end
	ns.UI.TextPopup("Chat (Ctrl+C to copy)", table.concat(lines, "\n"), { editable = false })
end

local copyButtons = {}

local function UpdateButtons()
	local show = ns:ModuleOn("chat") and ns:ModuleOption("chat", "copyButton")
	for i = 1, #copyButtons do
		copyButtons[i]:SetShown(show and true or false)
	end
end

local function AddCopyButton(frame)
	local button = CreateFrame("Button", nil, frame)
	button:SetSize(18, 18)
	button:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, 0)
	button:SetFrameLevel(frame:GetFrameLevel() + 5)
	button:SetNormalTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
	button:SetAlpha(0.35)
	button:SetScript("OnEnter", function(self)
		self:SetAlpha(1)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:SetText("Copy chat")
		GameTooltip:AddLine("Shows this window's recent lines so you can copy them.", 1, 1, 1, true)
		GameTooltip:Show()
	end)
	button:SetScript("OnLeave", function(self)
		self:SetAlpha(0.35)
		GameTooltip:Hide()
	end)
	button:SetScript("OnClick", function()
		CopyChat(frame)
	end)
	copyButtons[#copyButtons + 1] = button
end

ns:RegisterModule({
	key = "chat",
	name = "Chat links and copy",
	desc = "Web addresses in chat become clickable so you can copy them, and a small button copies the chat window.",
	never = "Nothing is opened or sent; the address is only shown for you to copy.",
	default = true,
	options = {
		{ key = "copyButton", name = "Copy button on chat windows", default = true },
	},
	commands = {
		copychat = function()
			CopyChat()
		end,
	},
	start = function()
		if ChatFrame_AddMessageEventFilter then
			for i = 1, #CHAT_EVENTS do
				pcall(ChatFrame_AddMessageEventFilter, CHAT_EVENTS[i], Filter)
			end
		end
		InstallLinkHandler()
		for i = 1, NUM_CHAT_WINDOWS or 10 do
			local frame = _G["ChatFrame" .. i]
			if frame then
				AddCopyButton(frame)
			end
		end
		UpdateButtons()
	end,
	refresh = UpdateButtons,
})

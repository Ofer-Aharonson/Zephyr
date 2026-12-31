local _, ns = ...

-- What opens on top of everything: a yes/no question, and the shell for a small window.

function ns.UI.Confirm(text, onAccept)
	if not StaticPopupDialogs.ZEPHYR_CONFIRM then
		StaticPopupDialogs.ZEPHYR_CONFIRM = {
			-- The message goes in as an argument: a % in a profile name would break the pattern.
			text = "%s",
			button1 = YES,
			button2 = CANCEL,
			OnAccept = function(dialog, data)
				local fn = StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept
				if not fn and type(data) == "table" then
					fn = data.onAccept
				end
				if not fn and dialog and dialog.data then
					fn = dialog.data.onAccept
				end
				StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept = nil
				if fn then
					fn()
				end
			end,
			timeout = 0,
			whileDead = true,
			hideOnEscape = true,
			preferredIndex = 3,
		}
	end
	StaticPopupDialogs.ZEPHYR_CONFIRM.onAccept = onAccept
	local dialog = StaticPopup_Show("ZEPHYR_CONFIRM", text)
	if dialog then
		dialog.data = { onAccept = onAccept }
	end
end

-- Drag anywhere to move. onMoved runs when the player lets go.
function ns.UI.MakeMovable(window, onMoved)
	window:EnableMouse(true)
	window:SetMovable(true)
	window:SetClampedToScreen(true)
	window:RegisterForDrag("LeftButton")
	window:SetScript("OnDragStart", function(self)
		self:StartMoving()
	end)
	window:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		-- StartMoving hands the position to the game's layout file; Zephyr places it itself.
		self:SetUserPlaced(false)
		if onMoved then
			onMoved()
		end
	end)
end

-- An empty movable window with a close button, in the same style as the Zephyr window; set its
-- title with SetTitle. Escape closes it, which is why it needs a global name. Starts hidden.
function ns.UI.Window(name, width, height)
	local window = CreateFrame("Frame", name, UIParent, "DefaultPanelTemplate")
	window:Hide()
	window:SetSize(width, height)
	window:SetPoint("CENTER")
	window:SetFrameStrata("DIALOG")
	window:SetToplevel(true)
	ns.UI.MakeMovable(window)
	UISpecialFrames[#UISpecialFrames + 1] = name
	local close = CreateFrame("Button", nil, window, "UIPanelCloseButtonDefaultAnchors")
	close:SetScript("OnClick", function()
		window:Hide()
	end)
	return window
end

local _, ns = ...

function ns:Say(kind, message)
	if ns.History then
		ns.History:Action(kind, tostring(message))
	end
	local mode = "chat"
	if ns.db and type(ns.db.output) == "table" and ns.db.output[kind] then
		mode = ns.db.output[kind]
	end
	if mode ~= "chat" and mode ~= "float" and mode ~= "off" then
		mode = "chat"
	end
	if mode == "off" then
		return
	end
	if mode == "float" and UIErrorsFrame then
		UIErrorsFrame:AddMessage(tostring(message), 0.49, 0.78, 0.89)
		return
	end
	ns:Print(message)
end

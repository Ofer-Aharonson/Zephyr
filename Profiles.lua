local _, ns = ...

-- Profile text is encoded and parsed by hand. It is never run as code.

local B64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local B64_MAP = {}
for i = 1, #B64 do
	B64_MAP[B64:sub(i, i)] = i - 1
end

local CORNERS = {
	TOPLEFT = true,
	TOPRIGHT = true,
	BOTTOMLEFT = true,
	BOTTOMRIGHT = true,
}

local OUTPUT_FIELDS = {
	sell = true,
	repair = true,
	restock = true,
	mail = true,
	info = true,
}

local function EncodeBase64(data)
	local out = {}
	local len = #data
	local i = 1
	while i <= len do
		local a = data:byte(i)
		local b = data:byte(i + 1)
		local c = data:byte(i + 2)
		local n = a * 65536
		if b then
			n = n + b * 256
		end
		if c then
			n = n + c
		end
		local c1 = math.floor(n / 262144) % 64
		local c2 = math.floor(n / 4096) % 64
		local c3 = math.floor(n / 64) % 64
		local c4 = n % 64
		out[#out + 1] = B64:sub(c1 + 1, c1 + 1)
		out[#out + 1] = B64:sub(c2 + 1, c2 + 1)
		if b then
			out[#out + 1] = B64:sub(c3 + 1, c3 + 1)
		else
			out[#out + 1] = "="
		end
		if c then
			out[#out + 1] = B64:sub(c4 + 1, c4 + 1)
		else
			out[#out + 1] = "="
		end
		i = i + 3
	end
	return table.concat(out)
end

local function DecodeBase64(data)
	if type(data) ~= "string" or data == "" then
		return nil
	end
	data = data:gsub("%s+", "")
	if #data == 0 or #data % 4 ~= 0 then
		return nil
	end
	local out = {}
	for i = 1, #data, 4 do
		local a = data:sub(i, i)
		local b = data:sub(i + 1, i + 1)
		local c = data:sub(i + 2, i + 2)
		local d = data:sub(i + 3, i + 3)
		local va = B64_MAP[a]
		local vb = B64_MAP[b]
		if not va or not vb then
			return nil
		end
		if c == "=" and d ~= "=" then
			return nil
		end
		local vc = B64_MAP[c]
		local vd = B64_MAP[d]
		if c ~= "=" and not vc then
			return nil
		end
		if d ~= "=" and not vd then
			return nil
		end
		out[#out + 1] = string.char(va * 4 + math.floor(vb / 16))
		if c ~= "=" then
			out[#out + 1] = string.char((vb % 16) * 16 + math.floor(vc / 4))
			if d ~= "=" then
				out[#out + 1] = string.char((vc % 4) * 64 + vd)
			end
		end
	end
	return table.concat(out)
end

local function Escape(text)
	text = text:gsub("\\", "\\\\")
	text = text:gsub("\"", "\\\"")
	text = text:gsub("\n", "\\n")
	text = text:gsub("\r", "\\r")
	text = text:gsub("\t", "\\t")
	return text
end

local function Finite(number)
	return type(number) == "number" and number == number and number ~= math.huge and number ~= -math.huge
end

local function FormatNumber(number)
	if not Finite(number) then
		return nil
	end
	if number == math.floor(number) and number > -1e15 and number < 1e15 then
		return string.format("%.0f", number)
	end
	local text = string.format("%.6f", number)
	text = text:gsub("0+$", "")
	text = text:gsub("%.$", "")
	if text == "" or text == "-" then
		return nil
	end
	return text
end

local function Serialize(value, depth, seen)
	local kind = type(value)
	if kind == "number" then
		return FormatNumber(value)
	elseif kind == "boolean" then
		if value then
			return "true"
		end
		return "false"
	elseif kind == "string" then
		return "\"" .. Escape(value) .. "\""
	elseif kind == "table" then
		if depth > 12 or seen[value] then
			return nil
		end
		seen[value] = true
		local parts = {}
		for key, entry in pairs(value) do
			local keyText
			if type(key) == "string" then
				keyText = "\"" .. Escape(key) .. "\""
			elseif type(key) == "number" then
				keyText = FormatNumber(key)
			end
			if keyText then
				local encoded = Serialize(entry, depth + 1, seen)
				if encoded then
					parts[#parts + 1] = "[" .. keyText .. "]=" .. encoded
				end
			end
		end
		return "{" .. table.concat(parts, ",") .. "}"
	end
	return nil
end

local function ParsePayload(text)
	local i = 1
	local n = #text
	local entries = 0
	local ParseValue

	local function Peek()
		return text:sub(i, i)
	end

	local function Next()
		local c = text:sub(i, i)
		i = i + 1
		return c
	end

	local function Skip()
		while i <= n do
			local c = text:sub(i, i)
			if c ~= " " and c ~= "\n" and c ~= "\r" and c ~= "\t" then
				return
			end
			i = i + 1
		end
	end

	local function ParseString()
		if Next() ~= "\"" then
			return nil, "bad string"
		end
		local parts = {}
		while i <= n do
			local c = Next()
			if c == "\"" then
				return table.concat(parts)
			elseif c == "\\" then
				if i > n then
					return nil, "bad string"
				end
				local e = Next()
				if e == "n" then
					parts[#parts + 1] = "\n"
				elseif e == "r" then
					parts[#parts + 1] = "\r"
				elseif e == "t" then
					parts[#parts + 1] = "\t"
				elseif e == "\\" or e == "\"" then
					parts[#parts + 1] = e
				else
					return nil, "bad string"
				end
			else
				parts[#parts + 1] = c
			end
		end
		return nil, "bad string"
	end

	local function ParseNumber()
		local start = i
		if Peek() == "-" then
			i = i + 1
		end
		local saw = false
		while i <= n do
			local c = text:sub(i, i)
			if c < "0" or c > "9" then
				break
			end
			saw = true
			i = i + 1
		end
		if i <= n and text:sub(i, i) == "." then
			i = i + 1
			local frac = false
			while i <= n do
				local c = text:sub(i, i)
				if c < "0" or c > "9" then
					break
				end
				frac = true
				i = i + 1
			end
			if not frac then
				return nil, "bad number"
			end
		end
		if not saw then
			return nil, "bad number"
		end
		local number = tonumber(text:sub(start, i - 1))
		if not number then
			return nil, "bad number"
		end
		return number
	end

	local function ParseBoolean()
		if text:sub(i, i + 3) == "true" then
			local after = text:sub(i + 4, i + 4)
			if after == "" or not after:match("[%w_]") then
				i = i + 4
				return true
			end
		end
		if text:sub(i, i + 4) == "false" then
			local after = text:sub(i + 5, i + 5)
			if after == "" or not after:match("[%w_]") then
				i = i + 5
				return false
			end
		end
		return nil, "bad value"
	end

	local function ParseTable(depth)
		if depth > 8 then
			return nil, "too deep"
		end
		if Next() ~= "{" then
			return nil, "bad table"
		end
		local tbl = {}
		Skip()
		if Peek() == "}" then
			i = i + 1
			return tbl
		end
		while true do
			entries = entries + 1
			if entries > 5000 then
				return nil, "too many entries"
			end
			Skip()
			if Next() ~= "[" then
				return nil, "bad key"
			end
			local key, keyErr = ParseValue(depth + 1)
			if keyErr then
				return nil, keyErr
			end
			if type(key) ~= "string" and type(key) ~= "number" then
				return nil, "bad key"
			end
			Skip()
			if Next() ~= "]" then
				return nil, "bad entry"
			end
			Skip()
			if Next() ~= "=" then
				return nil, "bad entry"
			end
			local value, valueErr = ParseValue(depth + 1)
			if valueErr then
				return nil, valueErr
			end
			tbl[key] = value
			Skip()
			local sep = Next()
			if sep == "}" then
				return tbl
			end
			if sep ~= "," then
				return nil, "bad table"
			end
		end
	end

	ParseValue = function(depth)
		Skip()
		local c = Peek()
		if c == "\"" then
			return ParseString()
		elseif c == "{" then
			return ParseTable(depth)
		elseif c == "t" or c == "f" then
			return ParseBoolean()
		elseif c == "-" or (c >= "0" and c <= "9") then
			return ParseNumber()
		end
		return nil, "bad value"
	end

	local value, err = ParseValue(1)
	if err then
		return nil, err
	end
	Skip()
	if i <= n then
		return nil, "trailing data"
	end
	if type(value) ~= "table" then
		return nil, "bad profile"
	end
	return value
end

local function Bump(counter)
	counter.n = counter.n + 1
	return counter.n > 5000
end

local function PositiveId(number)
	return Finite(number) and number > 0 and number == math.floor(number) and number < 1000000000
end

local function ValidateItemSet(value, counter)
	if type(value) ~= "table" then
		return nil
	end
	local set = {}
	for key, flag in pairs(value) do
		if Bump(counter) then
			return nil, "That profile is too large."
		end
		if PositiveId(key) and flag == true then
			set[key] = true
		end
	end
	return set
end

local function ValidateRestockList(value, counter)
	if type(value) ~= "table" then
		return nil
	end
	local list = {}
	for index = 1, #value do
		if Bump(counter) then
			return nil, "That profile is too large."
		end
		local entry = value[index]
		if type(entry) == "table" then
			local id = entry.id
			local count = entry.count
			if PositiveId(id) and Finite(count) and count >= 1 and count <= 9999 and count == math.floor(count) then
				list[#list + 1] = { id = id, count = count }
			end
		end
	end
	return list
end

local function ValidateOutput(value, counter)
	if type(value) ~= "table" then
		return nil
	end
	local out = {}
	local any = false
	for field, entry in pairs(value) do
		if Bump(counter) then
			return nil, "That profile is too large."
		end
		if OUTPUT_FIELDS[field] and (entry == "chat" or entry == "float" or entry == "off") then
			out[field] = entry
			any = true
		end
	end
	if not any then
		return nil
	end
	return out
end

local AcceptField
local ValidateNode

ValidateNode = function(template, incoming, depth, counter, path)
	if depth > 8 then
		return nil, "That profile is too nested."
	end
	if type(incoming) ~= "table" then
		return nil, "Could not read that profile."
	end
	if type(template) ~= "table" then
		template = {}
	end
	local out = {}
	for key, value in pairs(incoming) do
		if Bump(counter) then
			return nil, "That profile is too large."
		end
		if type(key) == "string" or type(key) == "number" then
			local child = path .. "/" .. tostring(key)
			local keep, saved, err = AcceptField(template, key, value, depth, counter, child)
			if err then
				return nil, err
			end
			if keep then
				out[key] = saved
			end
		end
	end
	return out
end

AcceptField = function(template, key, value, depth, counter, child)
	if type(value) == "number" and not Finite(value) then
		return false, nil, nil
	end
	if child == "/output" then
		local output, err = ValidateOutput(value, counter)
		if err then
			return false, nil, err
		end
		if output then
			return true, output, nil
		end
		return false, nil, nil
	end
	if child == "/vendor/neverSell" or child == "/vendor/alwaysSell" then
		local set, err = ValidateItemSet(value, counter)
		if err then
			return false, nil, err
		end
		if set then
			return true, set, nil
		end
		return false, nil, nil
	end
	if child == "/vendor/restock/list" then
		local list, err = ValidateRestockList(value, counter)
		if err then
			return false, nil, err
		end
		if list then
			return true, list, nil
		end
		return false, nil, nil
	end
	if child == "/vendor/restock" and type(value) == "table" then
		local base = template[key]
		if type(base) ~= "table" then
			base = { enabled = true, list = {} }
		end
		local nested, err = ValidateNode(base, value, depth + 1, counter, child)
		if err then
			return false, nil, err
		end
		return true, nested or {}, nil
	end
	if child == "/vendor/markCorner" then
		if type(value) == "string" and CORNERS[value] then
			return true, value, nil
		end
		return false, nil, nil
	end
	if child == "/ui/style" then
		if value == "parchment" or value == "plain" then
			return true, value, nil
		end
		return false, nil, nil
	end
	if child == "/vendor/keepMarks" and type(value) == "boolean" then
		return true, value, nil
	end
	if (child == "/vendor/markSize" or child == "/vendor/sellWarnAbove") and Finite(value) then
		return true, value, nil
	end

	local tmpl = template[key]
	if type(tmpl) == "table" then
		if type(value) ~= "table" then
			return false, nil, nil
		end
		local nested, err = ValidateNode(tmpl, value, depth + 1, counter, child)
		if err then
			return false, nil, err
		end
		if nested then
			return true, nested, nil
		end
		return false, nil, nil
	end
	if tmpl ~= nil and type(tmpl) ~= "table" and type(tmpl) == type(value) then
		return true, value, nil
	end
	return false, nil, nil
end

local function IsListKey(key)
	return key == "neverSell" or key == "alwaysSell" or key == "list"
end

local function ApplyClean(dst, src)
	for key, value in pairs(src) do
		if type(value) == "table" then
			if type(dst[key]) ~= "table" or IsListKey(key) then
				dst[key] = {}
			end
			if IsListKey(key) then
				local target = dst[key]
				for itemKey, itemValue in pairs(value) do
					if type(itemValue) == "table" then
						target[itemKey] = { id = itemValue.id, count = itemValue.count }
					else
						target[itemKey] = itemValue
					end
				end
			else
				ApplyClean(dst[key], value)
			end
		else
			dst[key] = value
		end
	end
end

local function ImportName(name)
	if type(name) ~= "string" then
		name = ""
	end
	name = strtrim(name)
	if name == "" then
		name = "Imported"
	end
	local length = (strlenutf8 and strlenutf8(name)) or #name
	if length > 50 then
		return nil, "That name is too long."
	end
	return name
end

local function ProfileExists(name)
	local names = ns:ProfileNames()
	for i = 1, #names do
		if names[i] == name then
			return true
		end
	end
	return false
end

local function ParseReason(err)
	if err == "too deep" then
		return "That profile is too nested."
	end
	if err == "too many entries" then
		return "That profile is too large."
	end
	return "Could not read that profile."
end

function ns:ExportProfile()
	if type(ns.db) ~= "table" then
		return "ZEPHYR1:"
	end
	local payload = Serialize(ns.db, 1, {})
	if type(payload) ~= "string" then
		payload = "{}"
	end
	return "ZEPHYR1:" .. EncodeBase64(payload)
end

function ns:ImportProfile(text, name)
	if type(text) ~= "string" then
		return false, "Nothing to import."
	end
	if #text > 100000 then
		return false, "That text is too long."
	end
	text = strtrim(text)
	if text:sub(1, 8) ~= "ZEPHYR1:" then
		return false, "That is not a Zephyr profile."
	end
	local payload = DecodeBase64(text:sub(9))
	if type(payload) ~= "string" then
		return false, "Could not read that profile."
	end
	if #payload > 100000 then
		return false, "That text is too long."
	end
	local decoded, err = ParsePayload(payload)
	if type(decoded) ~= "table" then
		return false, ParseReason(err)
	end
	if type(ns.db) ~= "table" then
		return false, "Not ready."
	end
	local clean, validateErr = ValidateNode(ns.db, decoded, 1, { n = 0 }, "")
	if type(clean) ~= "table" then
		return false, validateErr or "Could not read that profile."
	end
	local profileName, nameErr = ImportName(name)
	if not profileName then
		return false, nameErr or "That name is not valid."
	end
	if ProfileExists(profileName) then
		return false, "A profile named " .. profileName .. " already exists."
	end
	if not ns:NewProfile(profileName) or type(ns.db) ~= "table" then
		return false, "Could not create " .. profileName .. "."
	end
	ApplyClean(ns.db, clean)
	ns:OnOptionsChanged()
	return true, "Imported " .. profileName .. "."
end

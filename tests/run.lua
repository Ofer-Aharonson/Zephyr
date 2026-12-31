-- Test runner. From the repo root:  lua tests/run.lua
-- Plain Lua 5.1, no libraries. Each spec file returns function(T, World) and registers tests
-- with T.test(name, fn). A test builds its own World.new(), so tests never share state.

local root = (arg and arg[0] or "tests/run.lua"):gsub("tests[/\\]run%.lua$", "")

local SPECS = {
	"smoke",
	"vendor",
	"mail",
	"quest",
	"characters",
	"xp",
	"rewards",
	"bank",
	"altmail",
	"find",
	"window",
}

local World = dofile(root .. "tests/wow.lua")
World.root = root

local T = { tests = {} }

function T.test(name, fn)
	T.tests[#T.tests + 1] = { name = name, fn = fn }
end

function T.eq(actual, expected, what)
	if actual ~= expected then
		error((what or "value") .. ": expected " .. tostring(expected) .. ", got " .. tostring(actual), 2)
	end
end

function T.ok(value, what)
	if not value then
		error((what or "expected a true value"), 2)
	end
end

function T.no(value, what)
	if value then
		error((what or "expected a false value"), 2)
	end
end

for _, name in ipairs(SPECS) do
	local before = #T.tests
	dofile(root .. "tests/" .. name .. "_spec.lua")(T, World)
	for i = before + 1, #T.tests do
		T.tests[i].name = name .. ": " .. T.tests[i].name
	end
end

local failed = 0
for _, case in ipairs(T.tests) do
	local ok, err = xpcall(case.fn, function(message)
		return debug.traceback(tostring(message), 2)
	end)
	if ok then
		print("ok    " .. case.name)
	else
		failed = failed + 1
		print("FAIL  " .. case.name)
		print("      " .. tostring(err):gsub("\n", "\n      "))
	end
end

print(string.format("%d tests, %d failed", #T.tests, failed))
if failed > 0 then
	os.exit(1)
end

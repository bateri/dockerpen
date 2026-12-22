-- The pane given to a command and taken back, as the view that comes back hears of it.

local pencere = require("pencere")
local t = require("t")
local boot_api = require("api.boot")
local handoff = require("terminal.handoff")

local task, time = pencere.task, pencere.time

t.test("a view that asks before the program has heard how the command ended is told all the same", function()
	local session = {}
	local shell = handoff.new(session)
	session.desk = shell.desk
	-- The view is on show again, and asks, while the program has not heard yet.
	shell.give = function(_, kind, _, name)
		time.sleep(0.05)
		session.returned = { kind = kind, name = name, status = 3, ms = 50 }
	end
	local given = task.spawn(function()
		shell:run("shell", "a", "web")
	end)
	time.sleep(0.01)
	local boot = boot_api.calls(session).boot
	local told = boot(nil)
	given:wait()
	t.ok(told.returned, "how it ended is in the answer")
	t.eq(told.returned.kind, "shell")
	t.eq(told.returned.name, "web")
	t.eq(told.returned.status, 3)
	t.eq(boot(nil).returned, nil, "and it is told once")
end)

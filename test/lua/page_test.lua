-- The page, run against the kit's page API: what it asks of its program, what it shows of what it
-- is told, what its keys and clicks do. Nothing is laid out here (that is the terminal's), so what is
-- looked at is the tree the page hands out and the messages it says; how it looks is not tested.

local pencere = require("pencere")
local t = require("t")
local kit = require("kit")
local data = require("data")

local PRELUDE = pencere.env.get("PENCERE_PRELUDE")
local PAGE = pencere.env.get("DOCKERPEN_PAGE")

-- The page, started, booted by a program that says `boot` and lists the shop's containers. `options.library`
-- is what the program's library holds of a page that was before this one (`Kit:left`).
local function opened(options)
	options = options or {}
	local k = kit.start(PRELUDE, PAGE, { library = options.library })
	k:render(options.width or 1300, options.height or 760, 100)
	k:answer("boot", options.boot or data.boot)
	k:render(options.width or 1300, options.height or 760, 100.5)
	k:push("containers", { containers = options.containers or data.shop(), engine = data.engine })
	k:render(options.width or 1300, options.height or 760, 101)
	return k
end

local function page_texts(k)
	return kit.texts(k.root)
end

-- The texts of a page as one run of words, for a sentence the page wraps into several lines.
local function words(texts)
	return { table.concat(texts, " ") }
end

t.test("the page asks its program what it is, then listens to what changes", function()
	local k = kit.start(PRELUDE, PAGE)
	k:render(1300, 760, 100)
	t.eq(#k:calls_of("boot"), 1)
	t.eq(#k:calls_of("pencere.kept"), 1, "and what it left its program, once")
	k:answer("boot", data.boot)
	k:render(1300, 760, 100.5)
	for _, topic in ipairs({ "containers", "events", "jobs", "stats" }) do
		t.ok(k:subscribed(topic), "listens to " .. topic)
	end
	t.ok(not k:subscribed("logs"), "no log is read until one is on show")
end)

t.test("containers are listed by project, with their state in words and not in colour alone", function()
	local k = opened()
	local texts = page_texts(k)
	for _, word in ipairs({
		"shop",
		"api",
		"starting",
		"unhealthy",
		"exited 1",
		"up 3m",
		"2m ago",
		"Standalone",
		"toolbox",
		"up 1h",
	}) do
		t.has(texts, word)
	end
	t.has(
		texts,
		"4/5 up · 2 with issues",
		"a project says how many of its containers are up, and how many are in trouble"
	)
	t.lacks(texts, "site", "a project that does not run is folded away on the first start")
	t.has(texts, "blog")
	t.lacks(texts, "shop-api-1", "a container of a project goes by its service")
end)

t.test("the filters count what they show", function()
	local k = opened()
	local texts = page_texts(k)
	t.has(texts, "Issues")
	t.has(texts, "5 running · 7 total")
	k:key("f")
	k:render(1300, 760, 102)
	texts = page_texts(k)
	t.has(texts, "api")
	t.lacks(texts, "mailer", "the filter after All is Running")
	k:key("f")
	k:key("f")
	k:render(1300, 760, 103)
	texts = page_texts(k)
	t.has(texts, "mailer", "Issues shows what exited with a failure")
	t.has(texts, "search", "and what is unhealthy")
	t.lacks(texts, "web")
end)

-- What a screen reader is told of an element: the kit's meta for it (what the host's `accessible` reads).
local function meta_of(k, id)
	local element = kit.find(k.root, id)
	t.ok(element, id .. " is on the page")
	return element.meta
end

t.test("the filter that is on is the one chosen to a screen reader, and not by its fill alone", function()
	local k = opened()
	t.eq(meta_of(k, "filter:all").selected, true, "All is on at the start")
	t.eq(meta_of(k, "filter:all").role, "tab")
	t.ok(not meta_of(k, "filter:running").selected, "Running is not")
	k:key("f")
	k:render(1300, 760, 102)
	t.eq(meta_of(k, "filter:running").selected, true, "Running is on after f")
	t.ok(not meta_of(k, "filter:all").selected, "and All is not")
end)

t.test("the rail names its sections and says which is open, expanded and as icons alone", function()
	for _, narrow in ipairs({ false, true }) do
		local k = opened({ width = narrow and 700 or 1300 })
		local how = narrow and "icons alone" or "expanded"
		for _, section in ipairs({ "containers", "images", "volumes", "networks", "activity", "system" }) do
			local meta = meta_of(k, "sec:" .. section)
			t.eq(meta.role, "tab", section .. " is a tab, " .. how)
			t.eq(meta.selected, section == "containers", section .. ": the open one is chosen, " .. how)
		end
		if narrow then
			t.eq(meta_of(k, "sec:images").label, "Images", "an icon alone has its name")
			t.eq(meta_of(k, "sec:system").label, "System")
		end
		k:key("2")
		k:render(narrow and 700 or 1300, 760, 102)
		t.eq(meta_of(k, "sec:images").selected, true, "the section that was opened is chosen, " .. how)
		t.ok(not meta_of(k, "sec:containers").selected, "and the one left is not, " .. how)
	end
end)

t.test("a button that stays down says whether it is, to a screen reader", function()
	local k = opened()
	t.eq(meta_of(k, "group").checked, true, "grouping by project starts on")
	t.eq(meta_of(k, "group").role, "switch")
	k:click("group")
	k:render(1300, 760, 102)
	t.eq(meta_of(k, "group").checked, false, "and is off once it is pressed")
end)

t.test("a stopped project is opened by its row", function()
	local k = opened()
	t.lacks(page_texts(k), "site")
	k:click("row:group:blog")
	k:render(1300, 760, 102)
	t.has(page_texts(k), "site")
end)

t.test("the text of the host's field filters the list, by name, image and port", function()
	local k = opened()
	k:text("web")
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(texts, "web")
	t.lacks(texts, "api")
	k:text("3000")
	k:render(1300, 760, 103)
	texts = page_texts(k)
	t.has(texts, "api", "a published port is found")
	t.lacks(texts, "web")
	k:text("nothing of the kind")
	k:render(1300, 760, 104)
	t.has(page_texts(k), "No container matches “nothing of the kind”")
end)

t.test("the keys move the cursor and a container's detail opens beside the list", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(texts, "Overview")
	t.has(texts, "Environment")
	t.has(texts, "Restart")
	t.eq(#k:calls_of("detail"), 1, "the container is asked about once")
	t.eq(k:last_call("detail").params.id, data.id("a"))
	t.has(texts, "shop-api-1", "its name heads the detail")
	t.has(texts, "toolbox", "the list is still there beside it")
	k:answer("detail", data.detail)
	k:render(1300, 760, 102.5)
	texts = page_texts(k)
	t.has(texts, "node:22-alpine")
	t.has(texts, "on-failure:3")
	t.has(texts, "not published · ", "a port that is exposed and not published")
	t.has(texts, "9229/tcp", "a port that is exposed and not published")
	k:key("escape")
	k:render(1300, 760, 103)
	t.lacks(page_texts(k), "Overview", "Esc closes the detail")
end)

t.test("in a narrow pane the detail takes the place of the list, and the rail is a strip", function()
	local k = opened({ width = 600, height = 380 })
	t.has(page_texts(k), "Containers")
	k:key("down")
	k:key("enter")
	k:render(600, 380, 102)
	local texts = page_texts(k)
	t.has(texts, "Overview")
	t.lacks(texts, "Standalone", "the list is not drawn under it")
	k:key("escape")
	k:render(600, 380, 103)
	t.has(page_texts(k), "Standalone", "Esc goes back to the list")
end)

t.test("s stops what runs and starts what does not, with one call, and the row says it is busy", function()
	local k = opened()
	k:key("down")
	k:key("s")
	local call = k:last_call("act")
	t.eq(call.params, { ids = { data.id("a") }, action = "stop" })
	k:render(1300, 760, 102)
	t.has(page_texts(k), "stopping")
	k:answer("act", { outcomes = { { id = data.id("a"), name = "shop-api-1", ok = true } } })
	k:render(1300, 760, 103)
	t.has(page_texts(k), "Stopped shop-api-1")
	t.has(page_texts(k), "Start again", "a stop can be taken back")
	k:click("toast.action:1")
	t.eq(k:last_call("act").params, { ids = { data.id("a") }, action = "start" })
	-- The same from the keyboard.
	local again = opened()
	again:key("down")
	again:key("s")
	again:answer("act", { outcomes = { { id = data.id("a"), name = "shop-api-1", ok = true } } })
	again:key("z")
	t.eq(again:last_call("act").params, { ids = { data.id("a") }, action = "start" })
end)

t.test("what is marked is acted on together", function()
	local k = opened()
	k:key("down")
	k:key("space")
	k:key("down")
	k:key("space")
	k:key("r")
	t.eq(k:last_call("act").params, { ids = { data.id("a"), data.id("c") }, action = "restart" })
	k:render(1300, 760, 102)
	t.has(page_texts(k), "restarting")
end)

t.test("a row's own verb acts on that row only", function()
	local k = opened()
	k:key("down")
	k:key("space")
	k:click("verb:" .. data.id("b"))
	t.eq(k:last_call("act").params, { ids = { data.id("b") }, action = "stop" })
end)

t.test("a project's row stands for all of its containers", function()
	local k = opened()
	k:key("s")
	local call = k:last_call("act")
	t.eq(call.params.action, "stop", "something of it runs, so it is stopped")
	t.eq(#call.params.ids, 4, "the four that run, the stopped one is left")
	k:click("verb:group:shop")
	t.eq(#k:last_call("act").params.ids, 4)
end)

t.test("removing asks first, and says what goes with it", function()
	local k = opened()
	k:key("down")
	k:key("d")
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(texts, "Remove shop-api-1?")
	t.has(texts, "Also remove anonymous volumes", "and what goes with it can be chosen")
	t.has(texts, "Cancel")
	t.eq(#k:calls_of("act"), 0, "nothing was asked of docker")
	k:key("n")
	k:render(1300, 760, 103)
	t.lacks(page_texts(k), "Remove shop-api-1?")
	t.eq(#k:calls_of("act"), 0, "no answers it")
	k:key("d")
	k:key("enter")
	t.eq(k:last_call("act").params, { ids = { data.id("a") }, action = "remove", force = true })
end)

t.test("kill asks first too, and only for what runs", function()
	local k = opened()
	k:key("down")
	k:key("down")
	k:key("down")
	k:key("down")
	k:key("down")
	k:key("space")
	k:key("K")
	k:render(1300, 760, 102)
	t.has(page_texts(k), "Kill shop-web-1?")
	t.eq(#k:calls_of("act"), 0)
end)

t.test("the pane goes to a shell only for a container that runs", function()
	local k = opened()
	k:key("down")
	k:key("e")
	t.eq(k:last_call("handoff").params, { kind = "shell", id = data.id("a"), name = "shop-api-1" })
	k:key("F")
	t.eq(k:last_call("handoff").params, { kind = "logs", id = data.id("a"), name = "shop-api-1" })
	local before = #k:calls_of("handoff")
	k:click("row:group:blog")
	k:key("down")
	k:key("e")
	k:render(1300, 760, 102)
	t.eq(#k:calls_of("handoff"), before, "a container that is not running is not asked for a shell")
end)

t.test("a terminal that cannot hand its pane over is told so and not asked", function()
	local k = opened({ boot = { version = "0.2.1", time = 1, hostname = "mac", remote = false, handoff = false } })
	k:key("down")
	k:key("e")
	t.eq(#k:calls_of("handoff"), 0)
	k:render(1300, 760, 102)
	t.has(page_texts(k), "No terminal to hand over")
end)

t.test("docker that is not there is said, with what to do", function()
	local k = kit.start(PRELUDE, PAGE)
	k:render(1300, 760, 100)
	k:answer("boot", data.boot)
	k:render(1300, 760, 100.5)
	k:push(
		"containers",
		{ containers = {}, failure = { code = "docker-missing", message = "There is no docker command on the PATH." } }
	)
	k:render(1300, 760, 101)
	local texts = page_texts(k)
	t.has(texts, "There is no docker command")
	t.has(words(texts), "dockerpen runs the docker command. Install Docker, or put docker on the PATH.")
	k:push(
		"containers",
		{ containers = {}, failure = { code = "engine-down", message = "Cannot connect to the Docker daemon" } }
	)
	k:render(1300, 760, 102)
	texts = page_texts(k)
	t.has(texts, "Docker is not reachable")
	t.has(words(texts), "Start Docker (or OrbStack, Colima or Podman) and dockerpen carries on by itself.")
end)

t.test("a list that was there stays when docker goes away, with the reason over it", function()
	local k = opened()
	k:push("containers", { containers = data.shop(), failure = { code = "engine-down", message = "gone" } })
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(texts, "api")
	t.has(texts, "Docker is not reachable: gone — this is the list as it was.")
end)

t.test("what the engine reports that is news is told as a toast, wherever the person is", function()
	local k = opened()
	k:key("2")
	k:push("events", {
		items = {
			{ seq = 1, type = "container", action = "start", id = data.id("a"), name = "shop-api-1", words = "start" },
			{
				seq = 2,
				type = "container",
				action = "die",
				id = data.id("e"),
				name = "shop-mailer-1",
				detail = { exitCode = "1" },
				words = "exited with code 1",
				notice = "died",
			},
		},
	})
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(words(texts), "shop-mailer-1 exited with code 1")
	t.lacks(texts, "shop-api-1 start", "a start is not news")
	k:render(1300, 760, 120)
	t.lacks(words(page_texts(k)), "shop-mailer-1 exited with code 1", "a toast goes after a while")
	k:key("6")
	k:render(1300, 760, 121)
	t.has(page_texts(k), "shop-mailer-1 stopped with exit 1", "and Activity keeps what happened")
end)

t.test("the readings are listened to only while the containers are on show", function()
	local k = opened()
	t.ok(k:subscribed("stats"))
	k:key("2")
	t.ok(not k:subscribed("stats"), "not on the images")
	k:key("1")
	t.ok(k:subscribed("stats"), "and again on the containers")
end)

t.test("a running container shows what it uses", function()
	local k = opened()
	k:push("stats", {
		samples = {
			{
				id = string.rep("a", 12),
				name = "shop-api-1",
				cpu = 12.5,
				memory = 50541363,
				memory_limit = 536870912,
				net_in = 1500,
				net_out = 2100,
				disk_read = 0,
				disk_write = 4096,
				pids = 11,
			},
		},
	})
	k:render(1300, 760, 102)
	t.has(page_texts(k), "12.5%")
	t.has(page_texts(k), "48.2MiB")
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 103)
	k:answer("detail", data.detail)
	k:render(1300, 760, 103.5)
	local texts = page_texts(k)
	t.has(texts, "of 512 MiB")
	t.has(texts, "↓ 1.5 KB/s")
	t.has(texts, "11", "the processes it runs")
end)

-- ---- the log -------------------------------------------------------------------------------------

local function with_log(lines)
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	k:key("l")
	k:render(1300, 760, 103)
	-- Long enough on the clock for the container to have been looked at.
	k:render(1300, 760, 104)
	local sub = k:calls_of("detail")
	assert(#sub == 1)
	k:render(1300, 760, 105)
	for first = 1, lines, 500 do
		k:push("logs", data.log_batch(first, math.min(500, lines - first + 1)))
	end
	k:render(1300, 760, 106)
	return k
end

t.test("the log is asked for when the tab is open and not before", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	t.ok(not k:subscribed("logs"))
	k:key("l")
	k:render(1300, 760, 103)
	t.ok(k:subscribed("logs"))
	local sub
	for _, message in ipairs(k:all_told()) do
		if message.subscribe and message.subscribe.topic == "logs" then
			sub = message.subscribe
		end
	end
	t.eq(sub.params, { id = data.id("a"), tail = 10000 })
	k:command("detail-previous-tab")
	k:render(1300, 760, 104)
	t.ok(not k:subscribed("logs"), "and given up when it is closed")
end)

t.test("a log of fifty thousand lines is a window of elements, with the end of it on show", function()
	local k = with_log(50000)
	local texts = page_texts(k)
	local last = "GET /api/orders/50000 200"
	local found = false
	for _, text in ipairs(texts) do
		if string.find(text, last, 1, true) then
			found = true
		end
	end
	t.ok(found, "the last line is on show while it follows")
	-- The lines made are a window at the end: as many of fifty thousand as of five thousand.
	local made = function(page)
		local count = 0
		for _, text in ipairs(page_texts(page)) do
			if string.find(text, "GET /api/orders/", 1, true) then
				count += 1
			end
		end
		return count
	end
	t.eq(made(k), made(with_log(5000)), "the lines made do not grow with the log")
	t.ok(made(k) < 300, "a few screens of lines are made, not fifty thousand: " .. made(k))
	t.lacks(texts, "GET /api/orders/100 200", "the first lines are not made")
end)

t.test("scrolling up stops following, and the lines that come are counted", function()
	local k = with_log(2000)
	-- The terminal knows how far the log reaches and scrolls it; the page is told where it went.
	k.extents.log = { content = 34000, view = 560 }
	k:move_to("log", 0, 34000)
	k:wheel("log", 0, -400)
	k:push("logs", data.log_batch(2001, 30))
	k:render(1300, 760, 107)
	t.has(page_texts(k), "30 new lines")
	k:key("end")
	k:render(1300, 760, 108)
	t.lacks(page_texts(k), "30 new lines")
end)

-- What the page last asked the host of the box `id`.
local function last_ask(k, id)
	for index = #k.asks, 1, -1 do
		if k.asks[index].id == id then
			return k.asks[index]
		end
	end
	return nil
end

t.test("a followed log is held at the end of its box, and the host's word of it keeps it followed", function()
	local k = with_log(2000)
	-- The box as the terminal lays it out: the lines, and the room above and below them.
	k.extents.log = { content = 4 + 2000 * 18 + 10, view = 560 }
	k:settle()
	k:push("logs", data.log_batch(2001, 30))
	k.extents.log.content += 30 * 18
	k:render(1300, 760, 107)
	t.ok(last_ask(k, "log").y >= k.extents.log.content - 560, "the page asks for the end of the box")
	t.eq(k.offsets.log.y, k.extents.log.content - 560, "and the host is there")
	-- The host tells the page where the box went, as it does of every box it moved.
	k:event({ type = "scrolled", boxes = { { id = "log", x = 0, y = k.offsets.log.y } } })
	k:render(1300, 760, 108)
	t.lacks(page_texts(k), "Follow", "it is still followed: there is no way back to the end to offer")
	k:wheel("log", 0, -200)
	k:render(1300, 760, 109)
	t.has(page_texts(k), "Follow", "scrolled up, it is not")
end)

t.test("the room kept for the lines of a log not made is what they take wrapped, tabs and all", function()
	local k = with_log(1)
	-- Three tabs and sixty characters: within the sixty-five a row of the log has room for as they are
	-- written, past them as they are shown (a tab is four spaces), so two rows each.
	local texts, clocks = {}, {}
	for n = 1, 2000 do
		texts[n], clocks[n] = "\t\t\t" .. string.rep("x", 60), ""
	end
	k:push("logs", { texts = texts, clocks = clocks, streams = string.rep("o", 2000), last = "2026-10-25T10:00:00Z" })
	k:render(1300, 760, 107)
	-- The room above the lines made (the 4 above the first line, and the lines not made), the lines
	-- made at the end of the log, the room below them.
	local kids = kit.find(k.root, "log").kids
	local made = #kids - 2
	t.ok(made < 2000, "the lines made are a window: " .. made)
	t.eq(kids[2].style.height, 2 * 18, "a line made is two rows")
	t.eq(kids[1].style.height, 4 + 18 + (2000 - made) * 2 * 18, "and so is each of those above it, as room")
end)

t.test("a long line is wrapped into rows that hold all of it", function()
	local k = with_log(1)
	-- A hundred and fifty characters: rows of sixty-five, sixty-five and twenty.
	local long = string.rep("0123456789", 15)
	k:push("logs", { texts = { long }, clocks = { "" }, streams = "o", last = "2026-10-25T10:00:00Z" })
	k:render(1300, 760, 107)
	local texts = page_texts(k)
	t.has(texts, string.sub(long, 1, 65))
	t.has(texts, string.sub(long, 66, 130), "the second row goes on where the first stopped")
	t.has(texts, string.sub(long, 131, 150), "and the last holds the rest")
end)

t.test("a link in a log is its words", function()
	local k = with_log(1)
	local linked = "see \27]8;;https://example.com/guide\27\\the guide\27]8;;\27\\ first"
	k:push("logs", { texts = { linked }, clocks = { "" }, streams = "o", last = "2026-10-25T10:00:00Z" })
	k:render(1300, 760, 107)
	t.has(page_texts(k), "see the guide first")
	t.lacks(page_texts(k), "example.com")
end)

t.test("the wheel across reads a log to the right a character for its width, and not while it wraps", function()
	local k = with_log(20)
	local function first_words()
		for _, text in ipairs(page_texts(k)) do
			if string.find(text, "/20 200", 1, true) then
				return text
			end
		end
		return ""
	end
	local reply = k:event({ type = "wheel", x = 900, y = 400, dx = 40, dy = 0 })
	t.eq(reply.redraw, false, "the lines wrap: there is nothing to the right of them")
	k:key("w")
	k:render(1300, 760, 107)
	t.eq(first_words(), "  GET /api/orders/20 200", "and they are read from their start once they do not")
	-- Six characters of the log's size, and a little.
	reply = k:event({ type = "wheel", x = 900, y = 400, dx = 6 * 12 * 0.62 + 1, dy = 0 })
	t.eq(reply.redraw, true)
	k:render(1300, 760, 108)
	t.eq(first_words(), "GET /api/orders/20 200", "six characters, across the two runs the line is in")
end)

t.test("the log is searched through the host's field, and n goes to the next match", function()
	local k = with_log(1000)
	k:render(1300, 760, 107)
	k:text("ERROR")
	for step = 1, 6 do
		k:render(1300, 760, 107 + step)
	end
	t.has(page_texts(k), "10/10", "the search begins at the latest match")
	k:key("n")
	k:render(1300, 760, 115)
	t.has(page_texts(k), "1/10", "n goes on, and round")
	k:key("N")
	k:key("N")
	k:render(1300, 760, 116)
	t.has(page_texts(k), "9/10")
end)

-- A log searched for "ERROR": the field has the keyboard, and the search has found its ten.
local function searched_log()
	local k = with_log(1000)
	k:render(1300, 760, 107)
	k:key("/")
	k:text("ERROR")
	for step = 1, 6 do
		k:render(1300, 760, 107 + step)
	end
	return k
end

-- The elements from the root down to the one named `id`.
local function path_to(root, id)
	local path = {}
	local function walk(element)
		path[#path + 1] = element
		if element.meta and element.meta.id == id then
			return true
		end
		for _, child in ipairs(element.kids or {}) do
			if walk(child) then
				return true
			end
		end
		path[#path] = nil
		return false
	end
	assert(walk(root), "nothing on the page is named " .. id)
	return path
end

-- Whether the element named `a` stands on the line of the one named `b`: the box that holds `b`
-- holds `a` too. (`b` is the one of its name on the page; another box can share `a`'s.)
local function on_one_line(root, a, b)
	local to_b = path_to(root, b)
	return kit.find(to_b[#to_b - 1], a) ~= nil
end

t.test("a searched log's bar keeps to its width, with the way through what it found", function()
	local k = searched_log()
	local pressable = kit.pressables(k.root)
	t.ok(pressable["l:prev"] and pressable["l:next"] and pressable["l:only"], "the one before, after, and only them")
	t.ok(not on_one_line(k.root, "field", "l:follow"), "a narrow log has its switches under the search")
	k:render(2000, 760, 114)
	t.ok(on_one_line(k.root, "field", "l:follow"), "a wide one has them beside it")
	k:text("")
	k:render(1300, 760, 115)
	t.ok(not kit.pressables(k.root)["l:prev"], "no search, no way through it")
	t.ok(not on_one_line(k.root, "field", "l:follow"), "and the bar keeps its shape as a search begins and ends")
end)

t.test("⏎ and the arrows in a log's search go through the matches, and the words stay in the field", function()
	local k = searched_log()
	t.has(page_texts(k), "10/10")
	local reply = k:key("enter")
	t.ok(reply.keyboard ~= "page", "the field keeps the keyboard")
	k:render(1300, 760, 114)
	t.has(page_texts(k), "1/10", "⏎ goes on, and round")
	k:key("up")
	k:render(1300, 760, 115)
	t.has(page_texts(k), "10/10", "↑ goes back")
	k:key("enter", { shift = true })
	k:render(1300, 760, 116)
	t.has(page_texts(k), "9/10", "and ⇧⏎")
	k:key("down")
	k:render(1300, 760, 117)
	t.has(page_texts(k), "10/10", "↓ goes on")
	k:click("l:prev")
	k:render(1300, 760, 118)
	t.has(page_texts(k), "9/10", "and the buttons")
	k:click("l:next")
	k:render(1300, 760, 119)
	t.has(page_texts(k), "10/10")
end)

t.test("with only the matches on show, n goes to a match among them, as tall as it is wrapped", function()
	local k = with_log(1)
	-- Every twentieth line is a long error, four rows wrapped; the rest are short.
	local texts, clocks = {}, {}
	for n = 1, 200 do
		texts[n] = n % 20 == 0 and ("ERROR " .. string.rep("x", 200)) or ("INFO line " .. n)
		clocks[n] = ""
	end
	k:push("logs", { texts = texts, clocks = clocks, streams = string.rep("o", 200), last = "2026-10-25T10:00:00Z" })
	k:render(1300, 760, 107)
	k:text("ERROR")
	for step = 1, 4 do
		k:render(1300, 760, 107 + step)
	end
	k:click("l:only")
	k:render(1300, 760, 112)
	t.has(page_texts(k), "10/10")
	-- How tall a match is: the list is the room above them, the ten, and the room below.
	local tall = 0
	for _, kid in ipairs(kit.find(k.root, "log").kids) do
		tall += kid.style.height or 0
	end
	tall = (tall - 4 - 10) / 10
	t.ok(tall > 18, "a match takes rows: " .. tall)
	for _ = 1, 5 do
		k:key("n")
	end
	local fifth = last_ask(k, "log").y
	k:key("n")
	t.eq(last_ask(k, "log").y - fifth, tall, "the next is a match further down, not twenty lines of the log")
end)

t.test("with only the matches on show, the room kept for those not made is what they take wrapped", function()
	local k = with_log(1)
	local texts, clocks = {}, {}
	for n = 1, 2000 do
		texts[n] = n % 20 == 0 and ("ERROR " .. string.rep("x", 200)) or ("INFO line " .. n)
		clocks[n] = ""
	end
	k:push("logs", { texts = texts, clocks = clocks, streams = string.rep("o", 2000), last = "2026-10-25T10:00:00Z" })
	k:render(1300, 760, 107)
	k:text("ERROR")
	k:render(1300, 760, 108)
	k:render(1300, 760, 109)
	k:click("l:only")
	k:render(1300, 760, 110)
	k:settle()
	k:render(1300, 760, 111)
	local kids = kit.find(k.root, "log").kids
	local made = #kids - 2
	t.ok(made > 0 and made < 100, "the hundred matches are a window of them: " .. made)
	local tall = kids[2].style.height
	t.ok(tall > 18, "a match takes rows: " .. tall)
	local whole = 0
	for _, kid in ipairs(kids) do
		whole += kid.style.height or 0
	end
	t.eq(whole, 4 + 100 * tall + 10, "the room above, the hundred as tall as they are, the room below")
end)

t.test("a log is read to the right, a few characters at a time", function()
	local k = with_log(20)
	local function first_words()
		for _, text in ipairs(page_texts(k)) do
			if string.find(text, "/20 200", 1, true) then
				return text
			end
		end
		return ""
	end
	k:key("w")
	k:render(1300, 760, 106.5)
	t.eq(first_words(), "  GET /api/orders/20 200")
	k:key("right", { shift = true })
	k:render(1300, 760, 107)
	t.eq(first_words(), "rders/20 200", "sixteen characters, across the two runs the line is in")
	k:key("0")
	k:render(1300, 760, 108)
	t.eq(first_words(), "  GET /api/orders/20 200")
end)

t.test("timestamps are shown when asked for", function()
	local k = with_log(100)
	t.lacks(page_texts(k), "14:01:30.000")
	k:key("t")
	k:render(1300, 760, 107)
	t.has(page_texts(k), "14:01:30.000")
end)

t.test("a log that ended says so, and a container that is back goes on from its last line", function()
	local k = with_log(10)
	k:push("logs", { ended = { code = 0, message = "" } })
	k:push("containers", {
		containers = (function()
			local list = data.shop()
			list[1].state, list[1].status = "exited", "Exited (0) 1 second ago"
			return list
		end)(),
		engine = data.engine,
	})
	k:render(1300, 760, 107)
	t.has(page_texts(k), "It is not running: the log does not go on.")
	k:push("containers", { containers = data.shop(), engine = data.engine })
	k:render(1300, 760, 112)
	local last
	for _, message in ipairs(k:all_told()) do
		if message.subscribe and message.subscribe.topic == "logs" then
			last = message.subscribe
		end
	end
	t.ok(last.params.since ~= nil, "the log is followed again from where it was")
	t.eq(last.params.tail, nil)
end)

-- ---- the other tabs ------------------------------------------------------------------------------------

t.test("the environment hides what looks secret until it is asked for", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	k:answer("detail", data.detail)
	k:command("detail-next-tab")
	k:command("detail-next-tab")
	k:render(1300, 760, 103)
	local texts = page_texts(k)
	t.has(texts, "PORT")
	t.has(texts, "3000")
	t.lacks(texts, "hunter2")
	t.has(texts, "Reveal")
	k:key("v")
	k:render(1300, 760, 104)
	-- The value wraps in its column, as it did; its first line holds the password.
	t.has(page_texts(k), "postgres://shop:hunter2@")
end)

t.test("the processes are asked for while they are looked at, and again after a while", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	k:command("detail-next-tab")
	k:command("detail-next-tab")
	k:command("detail-next-tab")
	k:render(1300, 760, 103)
	t.eq(#k:calls_of("processes"), 1)
	k:answer(
		"processes",
		{ titles = { "PID", "USER", "TIME", "COMMAND" }, rows = { { "42", "node", "0:01", "node server.js" } } }
	)
	k:render(1300, 760, 104)
	t.has(page_texts(k), "node server.js")
	t.eq(#k:calls_of("processes"), 1, "not again at once")
	k:render(1300, 760, 106)
	t.eq(#k:calls_of("processes"), 2, "and again after two seconds")
end)

t.test("a container with thousands of processes and a variable of a megabyte stays a page the kit takes", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	local detail = {}
	for key, value in pairs(data.detail) do
		detail[key] = value
	end
	detail.env = { { key = "BIG", value = string.rep("x", 1000000) } }
	for n = 1, 600 do
		detail.env[#detail.env + 1] = { key = "V" .. n, value = "v" }
	end
	k:answer("detail", detail)
	k:command("detail-next-tab")
	k:command("detail-next-tab")
	k:render(1300, 760, 103)
	t.ok(kit.count(k.root) < 20000, "elements: " .. kit.count(k.root))
	for _, text in ipairs(page_texts(k)) do
		t.ok(#text < 65536, "a line of text is cut: " .. #text)
	end
	t.has(page_texts(k), "and 101 more", "the variables that do not fit are counted")
	k:command("detail-next-tab")
	k:render(1300, 760, 104)
	local rows = {}
	for n = 1, 5000 do
		rows[n] = { tostring(n), "root", "0:00", "sleep " .. n }
	end
	k:answer("processes", { titles = { "PID", "USER", "TIME", "COMMAND" }, rows = rows })
	k:render(1300, 760, 105)
	t.ok(kit.count(k.root) < 20000, "elements: " .. kit.count(k.root))
	t.has(page_texts(k), "and 4700 more")
end)

t.test("inspect is the engine's answer, a line at a time", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	k:answer("detail", data.detail)
	k:key("i")
	k:render(1300, 760, 103)
	local texts = page_texts(k)
	t.has(texts, '        "Id"')
	t.has(texts, ": ")
end)

-- The engine's answer about a container, a thousand lines long.
local function with_long_inspect()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	local long = {}
	for key, value in pairs(data.detail) do
		long[key] = value
	end
	long.lines = {}
	for n = 1, 1000 do
		long.lines[n] = '  "Key' .. n .. '": ' .. n
	end
	k:answer("detail", long)
	k:key("i")
	k.extents["detail.inspect"] = { content = 12 + 1000 * 19 + 8, view = 480 }
	k:render(1300, 760, 103)
	k:settle()
	k:render(1300, 760, 104)
	return k
end

t.test("a long answer is made as it is scrolled to, and not at every turn of the wheel", function()
	local k = with_long_inspect()
	t.has(page_texts(k), '  "Key1"')
	t.lacks(page_texts(k), '  "Key600"', "the lines far below are not made")
	local reply = k:wheel("detail.inspect", 0, 38)
	t.eq(reply.redraw, false, "two lines down: the host moved the lines made, and nothing is made again")
	reply = k:wheel("detail.inspect", 0, 600 * 19)
	t.eq(reply.redraw, true, "far down: past the lines made")
	k:render(1300, 760, 105)
	t.has(page_texts(k), '  "Key600"', "and the lines there are made")
end)

t.test("why a container stopped, in words", function()
	local k = opened()
	k:key("down")
	k:key("down")
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	local stopped = {}
	for key, value in pairs(data.detail) do
		stopped[key] = value
	end
	stopped.state = {
		status = "exited",
		running = false,
		oom_killed = true,
		exit_code = 137,
		error = "",
		finished_at = 1792925790,
	}
	k:answer("detail", stopped)
	k:render(1300, 760, 103)
	local texts = page_texts(k)
	t.has(texts, "Killed for running out of memory")
end)

-- ---- images, volumes, networks, the disk ------------------------------------------------------------

local IMAGES = {
	{
		id = "999999999999",
		tags = { "node:22-alpine", "node:lts" },
		size = 180000000,
		created = 1792000000,
		dangling = false,
		containers = { "shop-api-1" },
		running = 1,
	},
	{
		id = "888888888888",
		tags = { "nginx:alpine" },
		size = 52500000,
		created = 1790000000,
		dangling = false,
		containers = {},
		running = 0,
	},
	{
		id = "777777777777",
		tags = {},
		size = 1060000000,
		created = 1780000000,
		dangling = true,
		containers = {},
		running = 0,
	},
}

t.test("the lists of images, volumes and networks are asked for once the page starts, for the rail", function()
	local k = opened()
	t.eq(#k:calls_of("images"), 1)
	t.eq(#k:calls_of("volumes"), 1)
	t.eq(#k:calls_of("networks"), 1)
	k:answer("images", { images = IMAGES })
	k:answer("volumes", { sized = false, volumes = {} })
	k:render(1300, 760, 102)
	t.eq(#k:calls_of("volume_sizes"), 0, "the volumes' sizes wait until they are on show")
	t.eq(kit.texts(kit.find(k.root, "sec:images")), { "Images", "3" }, "the rail counts the images")
	k:key("2")
	k:render(1300, 760, 103)
	local texts = page_texts(k)
	t.has(texts, "node:22-alpine")
	t.has(texts, "+1", "a second tag")
	t.has(texts, "dangling")
	t.has(texts, "180 MB")
	t.has(texts, "shop-api-1")
	t.has(texts, "3 images · 1.3 GB")
	k:key("3")
	k:key("4")
	k:key("2")
	t.eq(#k:calls_of("images"), 1, "a list that was asked for is not asked for again")
	t.eq(#k:calls_of("volumes"), 1)
	t.eq(#k:calls_of("networks"), 1)
end)

t.test("a section's highlight in the rail comes in and goes as the pointer comes and goes", function()
	local k = opened()
	local function fill()
		local fill = kit.find(k.root, "sec:images").style.fill
		return fill and fill[2] or 0
	end
	k.hit_id = "sec:images"
	t.eq(k:event({ type = "move", x = 60, y = 150 }).redraw, true)
	local _, animating = k:render(1300, 760, 102)
	t.ok(animating, "the page is drawn again while the highlight comes")
	k:render(1300, 760, 102.05)
	local half = fill()
	t.ok(half > 0 and half < 0.06, "half way in: " .. half)
	k:render(1300, 760, 102.1)
	_, animating = k:render(1300, 760, 102.15)
	t.eq(fill(), 0.06, "all the way in")
	t.ok(not animating, "and at rest")
	k.hit_id = nil
	k:event({ type = "leave" })
	k:render(1300, 760, 103)
	k:render(1300, 760, 103.05)
	t.ok(fill() > 0 and fill() < 0.06, "on its way out")
	k:render(1300, 760, 103.1)
	k:render(1300, 760, 103.15)
	t.eq(fill(), 0, "gone")
end)

t.test("the pill under the section on show slides to the one chosen", function()
	local k = opened()
	local function top()
		return kit.find(k.root, "rail.pill").style.inset.top
	end
	t.eq(top(), 10, "under the containers")
	k:key("3")
	local _, animating = k:render(1300, 760, 102)
	t.ok(animating, "it moves")
	t.eq(top(), 10, "from where it was")
	k:render(1300, 760, 102.05)
	t.ok(top() > 10 and top() < 74, "on its way: " .. top())
	k:render(1300, 760, 102.1)
	_, animating = k:render(1300, 760, 102.15)
	t.eq(top(), 74, "under the volumes")
	t.ok(not animating, "and at rest")
end)

t.test("a button's ground comes up under the pointer and goes", function()
	local k = opened()
	local function ground()
		local fill = kit.find(k.root, "sort").style.fill
		return fill and fill[2] or 0
	end
	t.eq(ground(), 0)
	k.hit_id = "sort"
	k:event({ type = "move", x = 1300, y = 160 })
	k:render(1300, 760, 102)
	k:render(1300, 760, 102.05)
	t.ok(ground() > 0 and ground() < 0.06, "half way: " .. ground())
	k:render(1300, 760, 102.1)
	k:render(1300, 760, 102.15)
	t.eq(ground(), 0.06)
	k.hit_id = nil
	k:event({ type = "leave" })
	for _, at in ipairs({ 103, 103.05, 103.1, 103.15 }) do
		k:render(1300, 760, at)
	end
	t.eq(ground(), 0, "gone")
end)

t.test("the keys the field gives the page leave it, and in the palette the arrows choose", function()
	local k = opened()
	local reply = k:key(":")
	t.eq(reply.keyboard, { field = "field.room" }, "the palette asks for the field by its name")
	k:render(1300, 760, 102)
	t.ok(kit.named(k.root, "field.room"), "the room of the field is named")
	k:text("con")
	k:render(1300, 760, 103)
	-- While the words are in the field, the arrows move the palette and the keyboard stays.
	reply = k:key("down")
	t.eq(reply.keyboard, nil)
	-- Esc leaves the field for the page, without closing the palette.
	reply = k:key("escape")
	t.eq(reply.keyboard, "page")
	k:render(1300, 760, 104)
	t.has(page_texts(k), "close", "the palette's foot says Esc closes it now")
	-- The person clicks into the field again: the page is told, and the palette's foot follows.
	k:event({ type = "focus", field = "field.room" })
	k:render(1300, 760, 105)
	t.has(page_texts(k), "to the list")
end)

t.test("a button that is an icon alone says what it does to a screen reader", function()
	local k = opened()
	k:key("down")
	k:render(1300, 760, 102)
	local labels = {}
	local function walk(element)
		if element.meta and element.meta.label then
			labels[#labels + 1] = element.meta.label
		end
		for _, child in ipairs(element.kids or {}) do
			walk(child)
		end
	end
	walk(k.root)
	t.has(labels, "Restart")
	t.has(labels, "More")
end)

t.test("the line between the list and a container is dragged to make the container wider", function()
	local k = opened()
	k:key("down")
	k:key("enter")
	k:render(1300, 760, 102)
	t.ok(kit.find(k.root, "split"), "the line is there")
	k.hit_id = "split"
	local over = k:event({ type = "move", x = 700, y = 300 })
	t.eq(over.cursor, "resize_horizontal", "the pointer says it can be dragged")
	k:event({ type = "press", x = 700, y = 300, button = "left", mods = {} })
	local dragged = k:event({ type = "move", x = 600, y = 300 })
	t.eq(dragged.redraw, true)
	k:event({ type = "release", x = 600, y = 300, button = "left" })
	k.hit_id = nil
	k:render(1300, 760, 103)
	-- The container's side is what is right of where the line was let go.
	local found = false
	local function walk(element)
		for index, child in ipairs(element.kids or {}) do
			if child.meta and child.meta.id == "split" then
				local next_one = element.kids[index + 1]
				t.eq(next_one.style.width, 700, "1300 points less the 600 left of the line")
				found = true
			end
			walk(child)
		end
	end
	walk(k.root)
	t.ok(found)
end)

t.test("a list the program could not make says why", function()
	local k = opened()
	k:key("2")
	k:fail("images", "docker-failed", "something is wrong in here")
	k:render(1300, 760, 102)
	t.has(page_texts(k), "something is wrong in here")
end)

t.test("images are removed after a question, and the list is looked at again", function()
	local k = opened()
	k:key("2")
	k:answer("images", { images = IMAGES })
	k:render(1300, 760, 102)
	k:key("space")
	k:key("d")
	k:render(1300, 760, 103)
	t.has(page_texts(k), "Force, although containers use it", "an image a container uses needs force")
	t.eq(#k:calls_of("image_remove"), 0)
	k:key("y")
	t.eq(k:last_call("image_remove").params, { ids = { "999999999999" }, force = true })
	k:answer("image_remove", { outcomes = { { id = "999999999999", name = "x", ok = true } } })
	k:render(1300, 760, 104)
	k:render(1300, 760, 105)
	t.eq(#k:calls_of("images"), 2, "the list is asked for again")
end)

t.test("the layers of an image are opened under its row", function()
	local k = opened()
	k:key("2")
	k:answer("images", { images = IMAGES })
	k:render(1300, 760, 102)
	k:key("enter")
	k:render(1300, 760, 103)
	t.eq(k:last_call("image_layers").params, { id = "999999999999" })
	k:answer(
		"image_layers",
		{ layers = { { id = "", created_by = "RUN apk add curl", size = 91700000, comment = "" } } }
	)
	k:render(1300, 760, 104)
	t.has(page_texts(k), "RUN apk add curl")
	t.has(page_texts(k), "91.7 MB")
	t.has(page_texts(k), "nginx:alpine", "the other images stay on show, under it")
	t.has(page_texts(k), "shop-api-1", "and the containers made from it are a click away")
	k:key("escape")
	k:render(1300, 760, 105)
	t.lacks(page_texts(k), "RUN apk add curl")
end)

t.test("a volume's size is counted apart from its list", function()
	local k = opened()
	k:key("3")
	k:answer("volumes", {
		sized = false,
		volumes = {
			{
				name = "shop_db-data",
				driver = "local",
				project = "shop",
				anonymous = false,
				containers = { "shop-db-1" },
			},
		},
	})
	k:render(1300, 760, 102)
	t.has(page_texts(k), "counting")
	t.eq(#k:calls_of("volume_sizes"), 1)
	k:answer("volume_sizes", { sizes = { ["shop_db-data"] = 236000000 } })
	k:render(1300, 760, 103)
	t.has(page_texts(k), "236 MB")
end)

t.test("networks that are Docker's own cannot be removed", function()
	local k = opened()
	k:key("4")
	k:answer("networks", {
		networks = {
			{
				id = "aaaaaaaaaaaa",
				name = "bridge",
				driver = "bridge",
				subnets = { "172.17.0.0/16" },
				containers = {},
				builtin = true,
			},
			{
				id = "bbbbbbbbbbbb",
				name = "shop_default",
				driver = "bridge",
				subnets = { "172.18.0.0/16" },
				containers = { "shop-api-1" },
				builtin = false,
				project = "shop",
			},
		},
	})
	k:render(1300, 760, 102)
	t.has(page_texts(k), "built-in")
	k:key("down")
	k:key("d")
	k:render(1300, 760, 103)
	t.has(page_texts(k), "Nothing to remove")
	t.has(words(page_texts(k)), "Built-in networks and networks with running containers stay.")
	t.eq(#k:calls_of("network_remove"), 0)
end)

local USAGE = {
	images = { count = 5, active = 4, size = 1100000000, reclaimable = 124000000 },
	containers = { count = 7, active = 6, size = 16400, reclaimable = 4100 },
	volumes = { count = 2, active = 1, size = 237000000, reclaimable = 189000000 },
	build_cache = { count = 0, active = 0, size = 0, reclaimable = 0 },
}

t.test("the system says what the disk holds, and a clean-up says what it will free before it frees it", function()
	local k = opened()
	k:key("5")
	k:answer("system", { usage = USAGE, engine = data.engine })
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(texts, "1.3 GB")
	t.has(texts, "313 MB")
	t.has(texts, "can be freed")
	t.has(texts, "124 MB unused")
	t.has(texts, "nothing unused")
	k:key("c")
	k:render(1300, 760, 103)
	texts = page_texts(k)
	t.has(texts, "Clean up")
	t.has(texts, "Stopped containers")
	t.has(texts, "Unused images")
	t.has(texts, "Unused volumes")
	t.has(texts, "189 MB", "each says what it holds")
	t.has(texts, "4.1 KB", "and what is ticked says what it frees")
	t.eq(#k:calls_of("prune"), 0)
	k:key("y")
	t.eq(
		k:last_call("prune").params,
		{ targets = { "containers", "dangling_images", "networks", "build_cache" } },
		"what is ticked at first is what costs nothing that cannot be had again"
	)
end)

t.test("one kind of clean-up from its own card", function()
	local k = opened()
	k:key("5")
	k:answer("system", { usage = USAGE, engine = data.engine })
	k:render(1300, 760, 102)
	k:click("free:volumes")
	k:render(1300, 760, 103)
	t.has(page_texts(k), "Unused volumes")
	t.has(page_texts(k), "189 MB")
	k:key("y")
	t.eq(k:last_call("prune").params, { targets = { "volumes" } })
end)

t.test("pulling an image asks for its name in the host's field, then pulls it", function()
	local k = opened()
	k:click("act:pull")
	k:render(1300, 760, 102)
	t.has(page_texts(k), "Pull an image")
	k:text("redis")
	k:key("enter")
	t.eq(k:last_call("pull").params, { reference = "redis" })
end)

t.test("a job that runs is shown with how far it has come, and its end is told", function()
	local k = opened()
	k:push("jobs", {
		jobs = {
			{
				id = "job1",
				kind = "pull",
				title = "Pull redis",
				state = "running",
				progress = 0.5,
				detail = "abc: Pull complete",
			},
		},
	})
	k:render(1300, 760, 102)
	t.has(page_texts(k), "1 running")
	k:click("jobs")
	k:render(1300, 760, 102.5)
	t.has(page_texts(k), "Pull redis")
	t.has(page_texts(k), "abc: Pull complete")
	k:click("jobs:backdrop")
	k:push(
		"jobs",
		{ jobs = { { id = "job1", kind = "pull", title = "Pull redis", state = "done", progress = 1, detail = "" } } }
	)
	k:render(1300, 760, 103)
	t.has(page_texts(k), "Pull redis")
	t.has(page_texts(k), "1 done")
end)

-- ---- the page keeps itself ------------------------------------------------------------------------------------

-- The terminal starts the page again while the program runs on: a new page over what the program's library
-- holds of the page that was. `options.failed`: the page failed, and the program shows it again.
local function started_again(k, options)
	options = options or {}
	options.library = k:left(options.failed)
	return opened(options)
end

t.test("where the person is is left with the program's library, and found again when the page starts again", function()
	local k = opened()
	k:click("row:group:blog")
	k:click("sorth:cpu")
	k:key("f")
	k:key("f")
	k:key("f")
	k:key("P")
	k:key("down")
	k:key("down")
	k:key("enter")
	k:key("l")
	k:key("t")
	k:render(1300, 760, 102)
	local held = k:held()
	t.eq(held.section, "containers")
	t.eq(held.filter, "issues")
	t.eq(held.sort, "cpu")
	t.eq(held.group, false)
	t.eq(held.folded.blog, false, "the project the person opened")
	t.eq(held.tab, "logs")
	t.eq(held.timestamps, true)
	t.eq(held.detail, k:last_call("detail").params.id, "the container whose detail is open")
	t.ok(held.cursor.containers, "and the row the cursor is on")
	local again = started_again(k)
	again:render(1300, 760, 103)
	t.has(page_texts(again), "follow", "the detail is open on its logs, as it was left")
	t.eq(again:held(), held, "what the new page holds is what the old one left")
	t.eq(#again:calls_of("pencere.keep"), 0, "and it left nothing, for it was not changed")
end)

t.test("the section the person is in is put back", function()
	local k = opened()
	k:key("2")
	k:answer("images", { images = IMAGES })
	k:render(1300, 760, 102)
	t.eq(k:held().section, "images")
	local again = started_again(k)
	again:answer("images", { images = IMAGES })
	again:render(1300, 760, 103)
	t.has(page_texts(again), "3 images · 1.3 GB", "the images are on show")
	t.eq(again:held().section, "images")
end)

t.test("what is folded and what is not, and the filter of the list, are put back", function()
	local k = opened()
	t.lacks(page_texts(k), "site", "a project that does not run is folded away on the first start")
	k:click("row:group:blog")
	k:key("f")
	k:key("f")
	k:key("f")
	k:render(1300, 760, 102)
	t.lacks(page_texts(k), "web", "Issues is the filter on")
	local again = started_again(k)
	again:render(1300, 760, 103)
	t.lacks(page_texts(again), "web", "the filter is on again")
	t.has(page_texts(again), "mailer")
	t.eq(again:held().filter, "issues")
	local third = started_again(opened())
	third:render(1300, 760, 103)
	t.has(page_texts(third), "web", "a page left alone starts with every container")
	t.lacks(page_texts(third), "site", "and the first folds")
	local unfolded = opened()
	unfolded:click("row:group:blog")
	local fourth = started_again(unfolded)
	fourth:render(1300, 760, 103)
	t.has(page_texts(fourth), "site", "the project the person opened stays open")
end)

t.test("the page leaves its memory only when something changed", function()
	local k = opened()
	local count = #k:calls_of("pencere.keep")
	t.ok(count >= 1, "what the page is on is left once it is up")
	k:key("?")
	k:key("escape")
	k:event({ type = "move", x = 10, y = 10 })
	k:render(1300, 760, 102)
	t.eq(#k:calls_of("pencere.keep"), count, "the help, and the pointer, that change nothing of it leave nothing")
	k:key("f")
	t.eq(#k:calls_of("pencere.keep"), count + 1, "a filter changed is left")
end)

t.test("what the page was left is put back as far as it can be trusted", function()
	local gone = data.id("9")
	local again = opened({
		library = {
			held = {
				section = "nowhere",
				tab = 4,
				filter = "all but one",
				sort = "badly",
				group = "yes",
				folded = "all",
				folded_known = true,
				cursor = 3,
				detail = gone,
				timestamps = "on",
			},
		},
	})
	again:render(1300, 760, 103)
	local texts = page_texts(again)
	t.has(texts, "5 running · 7 total", "the containers are listed, and the filter is All")
	t.lacks(texts, "Overview", "no detail is open for a container that is not there")
	local held = again:held()
	t.eq(held.section, "containers")
	t.eq(held.filter, "all")
	t.eq(held.sort, "name")
	t.eq(held.group, true)
	t.eq(held.detail, nil)
	t.eq(held.tab, "overview")
	local nothing = opened({ library = { held = 7 } })
	nothing:render(1300, 760, 103)
	t.has(page_texts(nothing), "5 running · 7 total", "a value that is not a package is none")
end)

t.test("a table the page was left is taken a field at a time", function()
	local first = opened()
	first:key("2")
	first:answer("images", { images = IMAGES })
	first:render(1300, 760, 102)
	first:key("down")
	local image = first:held().cursor.images
	t.ok(image, "the cursor is on a row of the images")
	local again = opened({
		library = {
			held = {
				section = "images",
				folded = { blog = false, shop = "yes", count = 3, nested = { true } },
				folded_known = true,
				cursor = { images = image, nowhere = "x", volumes = { image }, networks = 5 },
			},
		},
	})
	again:answer("images", { images = IMAGES })
	again:render(1300, 760, 103)
	local held = again:held()
	t.eq(held.folded, { blog = false }, "of the folds, the projects with a true or a false")
	t.eq(held.cursor.images, image, "the row of a section that is one of the page's")
	t.eq(held.cursor.nowhere, nil, "and not a section that is not")
	t.eq(held.cursor.volumes, nil, "nor a section with something other than a row's id")
	t.eq(held.cursor.networks, nil)
end)

t.test(
	"a list that came empty with a failure leaves the place where it was, one that came without the container does not",
	function()
		local k = opened()
		k:key("down")
		k:key("down")
		k:key("enter")
		k:render(1300, 760, 102)
		local held = k:held()
		t.ok(held.detail, "a detail is open")
		t.ok(held.cursor.containers, "and the cursor is on a row")
		k:push("containers", { containers = {}, failure = { code = "engine-down", message = "gone" } })
		k:render(1300, 760, 103)
		t.eq(k:held().detail, held.detail, "Docker going away does not close the detail")
		t.eq(k:held().cursor.containers, held.cursor.containers, "nor take the cursor from its row")
		local again = kit.start(PRELUDE, PAGE, { library = k:left() })
		again:render(1300, 760, 104)
		again:answer("boot", data.boot)
		again:render(1300, 760, 104.5)
		again:push("containers", { containers = {}, failure = { code = "engine-down", message = "gone" } })
		again:render(1300, 760, 105)
		t.eq(
			again:held().detail,
			held.detail,
			"a page that starts while Docker starts again keeps the detail it was left"
		)
		t.eq(again:held().cursor.containers, held.cursor.containers)
		again:push("containers", { containers = data.shop(), engine = data.engine })
		again:render(1300, 760, 106)
		t.eq(again:held().detail, held.detail, "and it is open when the containers are back")
		local others = {}
		for _, c in ipairs(data.shop()) do
			if c.id ~= held.detail then
				others[#others + 1] = c
			end
		end
		again:push("containers", { containers = others, engine = data.engine })
		again:render(1300, 760, 107)
		t.eq(again:held().detail, nil, "a list that has not the container closes it")
	end
)

t.test(
	"after the page failed the person's place is not put back, nor left again, but whether a log has its times is",
	function()
		local k = opened()
		k:click("sorth:cpu")
		k:key("P")
		k:key("f")
		k:key("f")
		k:key("f")
		k:key("down")
		k:key("down")
		k:key("enter")
		k:key("l")
		k:key("t")
		k:render(1300, 760, 102)
		local was = k:held()
		t.eq(was.filter, "issues")
		t.ok(was.detail, "the detail was open")
		local again = started_again(k, { failed = true })
		again:render(1300, 760, 103)
		local texts = page_texts(again)
		t.lacks(texts, "follow", "the detail is not open")
		t.lacks(texts, "Overview")
		t.has(texts, "web", "the filter is All, and the list is grouped")
		local held = again:held()
		t.eq(held.detail, nil, "what the program holds of the place is empty at once, without an event")
		t.eq(held.filter, "all")
		t.eq(held.tab, "overview")
		t.eq(held.section, "containers")
		t.eq(held.folded, was.folded, "the folds are the first start's, as the page makes them")
		t.ok(held.cursor.containers ~= was.cursor.containers, "the cursor is where a first start puts it")
		t.eq(held.sort, "name", "the list is sorted as a first start sorts it")
		t.eq(held.group, true, "and grouped")
		t.eq(held.timestamps, true, "but whether a log has its times is put back")
		local third = started_again(again)
		third:render(1300, 760, 104)
		t.lacks(page_texts(third), "follow", "the next start puts back no detail either")
		t.eq(third:held().detail, nil)
	end
)

t.test("the page is not on until the program has said what it is and its library what the page left", function()
	local function waiting()
		local k = kit.start(PRELUDE, PAGE, { manual = true })
		k:render(1300, 760, 100)
		return k
	end
	local k = waiting()
	k:answer("boot", data.boot)
	k:render(1300, 760, 100.5)
	t.ok(not k:subscribed("containers"), "the program has answered, and the library has not")
	k:key("f")
	t.eq(#k:calls_of("pencere.keep"), 0, "nothing is left before the library has given back what it holds")
	k:answer_library()
	k:render(1300, 760, 101)
	t.ok(k:subscribed("containers"), "both have answered")
	local m = waiting()
	m:answer_library()
	m:render(1300, 760, 100.5)
	t.ok(not m:subscribed("containers"), "the library has answered, and the program has not")
	m:key("f")
	t.eq(#m:calls_of("pencere.keep"), 0)
	m:answer("boot", data.boot)
	m:render(1300, 760, 101)
	t.ok(m:subscribed("containers"), "both have answered")
	t.ok(#m:calls_of("pencere.keep") >= 1, "and what the page is on is left")
	t.eq(#m:calls_of("boot"), 1, "the program is asked what it is once")
end)

t.test("the page that does not hear its library's answer goes on, and leaves nothing", function()
	local k = kit.start(PRELUDE, PAGE, { manual = true })
	k:render(1300, 760, 100)
	k:answer("boot", data.boot)
	k:fail("pencere.kept", "not-found", "no such call")
	k:render(1300, 760, 101)
	t.ok(k:subscribed("containers"), "a program with no such call is a program with nothing kept")
	k:key("f")
	t.eq(#k:calls_of("pencere.keep"), 0)
end)

t.test("a name on the command line finds its container, by name, service or the start of its id", function()
	local k = opened({ boot = { version = "0.2.1", time = 1, hostname = "mac", handoff = true, focus = "web" } })
	k:render(1300, 760, 102)
	t.has(page_texts(k), "Overview")
	t.eq(k:last_call("detail").params.id, data.id("b"))
	local missing =
		opened({ boot = { version = "0.2.1", time = 1, hostname = "mac", handoff = true, focus = "nothing" } })
	missing:render(1300, 760, 102)
	t.has(page_texts(missing), "There is no container nothing")
end)

t.test("what came back from a shell is told", function()
	local k = opened({
		boot = {
			version = "0.2.1",
			time = 1,
			hostname = "mac",
			handoff = true,
			returned = { kind = "shell", name = "shop-api-1", status = 0, duration = 12000 },
		},
	})
	t.has(words(page_texts(k)), "The shell in shop-api-1 ended after 12s")
end)

t.test("everything has a key: the help lists them, and ? opens it", function()
	local k = opened()
	k:key("?")
	k:render(1300, 760, 102)
	local texts = page_texts(k)
	t.has(texts, "Keyboard shortcuts")
	t.has(texts, "Start or stop")
	t.has(texts, "Shell in the terminal")
	k:key("escape")
	k:render(1300, 760, 103)
	t.lacks(page_texts(k), "Keyboard shortcuts")
end)

t.test("the page does not outgrow what a page may be: a window of the list with many containers", function()
	local function page_of(count)
		local many = {}
		for n = 1, count do
			many[#many + 1] = data.container(
				"a",
				"box-" .. n,
				{ id = string.rep("a", 60) .. string.format("%04d", n), short = "x" .. n }
			)
		end
		local k = opened({ containers = many })
		k:render(1300, 760, 102)
		return k
	end
	local k = page_of(3000)
	t.has(page_texts(k), "3000 total")
	-- As many elements for three thousand containers as for three hundred: the rows near what is in
	-- view are made, not the list.
	t.eq(kit.count(k.root), kit.count(page_of(300).root), "the page does not grow with the list")
	t.ok(kit.count(k.root) < 3000, "elements: " .. kit.count(k.root))
end)

t.test("the keys ask the host to scroll the log: lines at once, a page over a moment", function()
	local k = with_log(2000)
	k.extents.log = { content = 34000, view = 560 }
	k:move_to("log", 0, 20000)
	k:event({ type = "scrolled", boxes = { { id = "log", x = 0, y = 20000 } } })
	k:key("k")
	t.eq(k.asks[#k.asks].id, "log")
	t.eq(k.asks[#k.asks].animate, false, "three lines up, at once")
	t.ok(k.offsets.log.y < 20000, "up")
	k:key("page_up")
	t.eq(k.asks[#k.asks].animate, true, "a page, as the Mac's views go one")
end)

t.test("the published port of a container is opened, and the button beside it copies its address", function()
	local k = opened()
	local address = "http://localhost:3000"
	k:key("down")
	local reply = k:key("o")
	t.eq(reply.open, { url = address, outside = false }, "in what the person chose for addresses")
	t.eq(reply.copy, nil, "and nothing is copied")
	k:key("enter")
	k:render(1300, 760, 102)
	k:answer("detail", data.detail)
	k:render(1300, 760, 102.5)
	t.eq(k:click("port:3000").open, { url = address, outside = false }, "the Open button of its row")
	reply = k:click("copyport:3000")
	t.eq(reply.copy, address)
	t.eq(reply.open, nil, "copying opens nothing")
	k:render(1300, 760, 103)
	t.has(page_texts(k), "Copied " .. address)
end)

t.test("a container that publishes no port has nothing to open, and says so", function()
	local k = opened()
	k:key("down")
	k:key("down")
	t.eq(k:key("o").open, nil)
	k:render(1300, 760, 102)
	t.has(page_texts(k), "shop-db-1 publishes no port")
end)

-- The place of the line of a menu the page asked for that says `title`.
local function line_of(menu, title)
	for index, entry in ipairs(menu.entries) do
		if type(entry) == "table" and entry.title == title then
			return index
		end
	end
	error("the menu has no line " .. title)
end

t.test("a pick runs the line of the menu the person was shown, not of the last the page asked for", function()
	local k = opened()
	k:key("down")
	local shown = k:key(".").menu
	t.ok(shown and shown.serial, "the menu of the row the cursor is on, with the kit's number for it")
	local copy = line_of(shown, "Copy the id")
	-- The sort menu is asked for while that one is up: the host does not show it, and the person
	-- picks from the first.
	local asked = k:click("sort").menu
	t.ok(asked and asked.serial ~= shown.serial, "another menu is asked for")
	t.eq(k:event({ type = "menu", serial = shown.serial, index = copy }).copy, data.id("a"), "its own line is done")
	t.eq(k:event({ type = "menu", serial = shown.serial, index = copy }), nil, "a menu is picked from once")
	t.eq(k:event({ type = "menu", index = copy }), nil, "a pick of no menu the kit knows is not told the page")
	-- The other is picked from by its own number, and the sort it chose is the one marked next.
	k:event({ type = "menu", serial = asked.serial, index = line_of(asked, "   CPU") })
	local again = k:click("sort").menu
	line_of(again, "✓ CPU")
end)

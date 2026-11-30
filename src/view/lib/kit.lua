-- What every file of the page shares of the kit: its builders, a colour with an opacity, the one
-- `Ui` that remembers the pointer of the page between frames, and how far the host has each box
-- scrolled. The host scrolls a box (the wheel, the trackpad, its bars, as the Mac does) and tells
-- the page where it went; the page asks for a box to go somewhere.
local b = pencere

-- How far the host has the box named `id` scrolled down, points.
local function offset(id)
	local y = b.layout.scroll_offset(id)
	return y
end

-- Asks the host to scroll the box named `id` down to `y` (past the end is the end), over a moment
-- where `animate`, before the page is next laid out.
local function scroll_to(id, y, animate)
	b.layout.scroll_to(id, { y = math.max(y, 0), animate = animate == true })
end

-- Whether the terminal's kit counts a box's border in the room of the box (`pencere.has`). A kit that
-- does not know the name gives a border no room of its own. Asked once.
local border_box
local function counts_border()
	if border_box == nil then
		border_box = b.has ~= nil and b.has("layout.border_box") == true
	end
	return border_box
end

-- The padding of a box with a border `width` wide (1) that leaves what it holds `room` points from its edge.
-- Where the border takes room, a box that is as large as what it holds is that much larger than it was
-- with the same padding (2 points taller for a border of 1), and the padding gives it back.
local function inside(room, width)
	if counts_border() then
		return math.max(room - (width or 1), 0)
	end
	return room
end

-- How far out a box that is `absolute` is inset to stand `room` points outside the box it is in, which has
-- a border `width` wide (1): where the border takes room, it stands against the box less its border.
local function outside(room, width)
	if counts_border() then
		return room + (width or 1)
	end
	return room
end

return {
	b = b,
	alpha = b.alpha,
	ui = b.Ui.new(),
	offset = offset,
	scroll_to = scroll_to,
	inside = inside,
	outside = outside,
}

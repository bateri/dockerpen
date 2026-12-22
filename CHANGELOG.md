# Changelog

Every change a user of dockerpen would notice, newest first. The format is
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[semantic versioning](https://semver.org/): while dockerpen is `0.x`, a minor release may
change what the previous one did.

## [Unreleased]

### Added

- **Previous and next tab of the details have a second pair of keys, `8` and `9`**, and `[` and `]` work on a keyboard that types them with `⌥` (a Turkish one: `⌥8` and `⌥9`), where they did not.

### Changed

- **`o` and a port's Open button open the published port**, in what you chose in bateri for links. They copied its address before; the copy button beside Open still does.
- Needs a bateri that opens `lua` 0.2 pages.

### Fixed

- The message that says how a shell or a followed log ended is no longer missing now and then when the page comes back.
- **Cards and boxes are the size they were in the newest bateri.** They grew by two points there, so the last
  line of a container's overview (its limits) fell below the window, and the chosen filter, section or row
  moved the ones beside it by a point or two.
- **A page error no longer brings the same screen back.** When the page fails and starts again it opens
  on the list, not on the container it was showing.
- A screen reader, and an agent that reads the pane, hear the rail's six icons by name and which
  section is open, which filter is on (Running, Issues) and whether grouping by project and the other
  buttons that stay down are on. They were told by colour and fill alone, so the icons were nameless and
  the filter was not there to be read.
  The command palette, the dialogs and the sheet of keys are read as dialogs, with the page behind them
  left out of what is read, and the dimmed part around them is not read (it was an unnamed button); the
  palette lists "Close". A container's row lists its Stop or Start, Restart and Logs for a screen reader or
  an agent to do on it. The sort button and the column heads no longer share a name, the boxes that mark a
  row, the buttons that open an image's layers and the line that resizes the detail have one.

## [0.6.1] - 2026-11-10

### Changed

- dockerpen's icon is a sailing boat, in place of the three stacked bars: its mast and its full
  sail are a D, and the foot of the sail follows the curve of the hull under it. The bars went
  faint at a tab's size and stood too near the bars of other programs.

## [0.6.0] - 2026-11-09

### Added

- **Releases carry a signed `app.json`.** A terminal that follows dockerpen (bateri, from its list of
  apps) reads it to find the newest file it can open and to know the file is the one the maintainer
  released. `make sums` writes it and its signature beside `SHA256SUMS`, and the release checks
  refuse a release without them.

### Changed

- Building from source asks for Rust 1.99 (it was 1.88).

## [0.5.0] - 2026-11-03

### Fixed

- A pick from a context menu or the sort menu runs the line the person was shown. The terminal
  shows one menu at a time and not one asked for while another is up, and the page read a pick
  against the last menu it had asked for, so a line of the menu on show could do what a line of
  another menu does, or nothing. The page now acts on the line the terminal tells back.
- The lists, the log and a container's Inspect keep up with a fast scroll, up as well as down: the
  rows two screens ahead of the way they go are made already (at the end of the log, two screens
  and a half above it), and they are made again only near the end of those, not at every turn of
  the wheel.
- Inspect scrolled past its first screen showed nothing below until something else on the page
  changed: the lines that came into view were not made as it scrolled.
- Wrapping cut a long line of a log at the width of the log instead of carrying it on: the row
  under it was kept for the rest, and left empty.
- A followed log stays followed: it was taken to a little short of its end, which the page then
  read as being scrolled up, so following stopped as soon as a line came (the Follow button
  flickered in and out, and took a few presses to hold).
- Wrapped lines with tabs (a stack trace) took more rows than the log kept room for, so the lines
  jumped as the log scrolled; a link a program writes into its log is now its words, not the
  escape around them.
- The wheel or trackpad across a log moves its lines a character for each character's width,
  not a character for each point, so a scroll up or down no longer throws them sideways; and it
  does nothing while they wrap, where it used to leave them shifted for when wrapping was turned
  off. Turning wrapping off shows the lines from their start.
- Searching a log no longer pushes the end of its bar off the side of the detail: where the detail
  is narrow, the switches and the verbs stand on a line under the search, with a search or without
  one, so the log does not move down as you start to type.
- With only the matching lines on show, `n` and `N` go to the match among them, where they went to
  its place in the whole log; and a match that wraps takes the rows it needs there, where the rows
  ran into each other.

### Changed

- The way through what a log's search found: beside the count, ↑ and ↓ go to the match before and
  after (round from the last to the first), and a filter button shows only the lines that match.
  In the field ⏎ and ↓ go to the next match and ⇧⏎ and ↑ to the one before, the words staying in
  the field (esc leaves it); out of it `n` and `N` do, and the line of keys says so. Showing only
  the matches, or all the lines again, keeps the match on show where it is.

- dockerpen's page is held to the pencere kit: the gate builds the `pencere` command from the
  same pencere commit as its stand-in terminal and prelude, and the Lua test host offers the drag
  queries the prelude asks for.

- Labels, hints and messages no longer end in an ellipsis: the context menu says Kill and Remove,
  the palette says Pull an image and Clean up and asks for a command, a container or an image, the
  filter field asks for a name, an image or a port, and what the page says while it waits reads
  "stopping" and "Reading the container". Only a line that was cut short to fit still ends in one.

## [0.4.0] - 2026-10-26

### Fixed

- The rail counts the images, volumes and networks from the start, instead of showing the keys
  of the sections (2 to 6) beside them until each had been opened. Their sizes are still
  counted only when the volumes are on show.
- What the pointer is over fades in and out instead of switching at once, as it did before the
  native page: the rail's sections, buttons, tabs, the filters, rows of every list, the palette,
  the keys at the bottom and the choices of a dialog. The pill under the section on show slides to
  the one chosen. Under Reduce Motion nothing moves.
- Words that brighten under the pointer do so as smoothly as their ground, and the page is as large
  as your terminal's text (with ⌘+ and ⌘− in bateri).
- The filter field widens smoothly as you type in it and gets a soft accent ring, as it did
  before the native page, instead of jumping wider at once.
- The rows of the container list move as they did before the native page: opening or closing a
  compose project, sorting or filtering slides the rows to their new places, and rows fade in from
  a little below as they come and out as they go. Under Reduce Motion nothing moves.
- The sections of the rail and the buttons that are an icon alone show a tooltip with their name
  and the key that does the same (Containers 1, Restart r, Logs l).
- A number beside a section in the rail is always how many there are; the key that goes to the
  section is no longer shown beside System and Activity, where it read as a count.
- The line between the list and a container's detail can be dragged to make either wider.
- In the palette, ↑ and ↓ choose while what you typed stays in the field; ⏎, Esc and ⇥ leave the
  field as before.
- A screen reader reads the buttons that are an icon alone by what they do (Restart, Logs, More…).

## [0.3.0] - 2026-10-25

### Changed

- dockerpen is now one native file instead of a Node package: the program is Lua, the
  interface is drawn by your terminal in its own font and theme (a page of the pencere kit, no
  web view), and there is nothing to install but the file and Docker. It is made for macOS on
  Apple silicon and for Linux on `arm64` and `x86_64`, and is taken from the releases of this
  repository, not from npm.
- It runs the `docker` command instead of talking to the engine's socket, so it reaches the
  engine the way `docker` does for you: the current Docker context, `DOCKER_HOST`, a rootless
  Docker, OrbStack, Colima, Rancher Desktop and Podman's `docker` all work with nothing to set
  up. It needs `docker` on the `PATH`, and says so when it is not there, and says when there is
  no engine to talk to and carries on by itself when there is again.
- Nothing runs while nothing is shown: one `docker events` runs while the interface is up, one
  `docker stats` only while the containers are on show, a container's log only while its log is,
  and none of them while a shell has the pane.
- A log is a window of rows, so a container's log of a hundred thousand lines scrolls and is
  searched as easily as one of a hundred. The charts are the last thirty readings.
- A project's row stands for all of its containers: `s`, `r` and `p`, and the button on the row,
  act on them together.

### Added

- **One line installs it.** `curl -fsSL https://raw.githubusercontent.com/bateri/dockerpen/main/install.sh | sh`
  puts the newest release in `~/.local/bin` after checking it against the release's `SHA256SUMS`
  (`DOCKERPEN_VERSION` takes a version, `DOCKERPEN_INSTALL` another directory). A file `curl`
  fetches is not quarantined by macOS, as a browser's download is.
- Each file of a release carries an attestation of the workflow that built it
  (`gh attestation verify <file> --repo bateri/dockerpen`).

- `dockerpen --text` prints the containers as text, whatever the terminal is, and `--help` and
  `--version` say what they say.
- `z` takes back the last stop from the keyboard, as the button on the toast does.
- `⇧→` and `⇧←` read the lines of a log further to the right and back, and `0` returns them to
  their start.
- The log of a container that was stopped and started again goes on from the line it ended
  with, without the lines before it a second time.

### Fixed

- The interface is drawn as the first dockerpen drew it, again, where the native page had drifted
  from it: sizes, spacing, colours and weights of the list, the rail, the status line, the
  container's detail and log, the other lists, System, Activity, the dialogs, the help and the
  palette. Text that the first dockerpen wrapped wraps again (the engine's numbers in the rail,
  empty screens, dialogs, toasts, the help) instead of running past its box, and a toolbar that
  has no room cuts at its edge. Each list's field says what it filters ("Filter images"), also
  while you type in it (the terminal's field shows the page's words), and so do the palette's, the
  log's, the environment's and the pull dialog's. Wrapped text breaks where your terminal's font
  says, not by a guess at the width of a character.
- A password inside a URL in a container's environment (`postgres://user:secret@…`) is hidden
  again until it is revealed.

### Removed

- The MCP server: `show_docker` and the tools a model could call (`list_containers`,
  `container_logs`, `disk_usage`) are not in this one.
- The command palette, and opening a published port in the browser: a page of the kit has one
  text field to give and cannot ask its terminal to open a link.
- Dragging the edge of the detail to resize it, and the pulse and the spinner a row had while a
  container ran or was changing state: a row says it in a word (`stopping…`), and its colour.

## [0.2.1] - 2026-10-22

### Fixed

- The icons, checkboxes and layers button in the first column of the image, volume and network
  lists sit on the middle of their row, where a container's dot sits in its list, instead of on
  the text's baseline and further left.

## [0.2.0] - 2026-10-22

### Added

- dockerpen's icon, its mark of three stacked containers, beside its name above the view in a
  terminal that draws program icons (bateri), and beside the server in MCP clients that show
  them. It comes for a dark ground and a light one, as PNGs inside the program, since a terminal
  draws only the icons it is given and fetches none.

### Changed

- The rail starts with the sections: the mark, the name and the user and machine at its top are
  gone, since the terminal says them above the view (its strip in bateri names the program, with
  its icon, and the machine it runs on), as an MCP Apps host names the app it shows.
- A selected row of the image, volume and network lists is outlined whole, as in the container
  list, instead of marked by a bar at its left.

### Fixed

- The first row of a list no longer touches the line under the list's header when it is hovered
  or selected: every list keeps the same gap there, and keeps it while rows scroll under the
  header.
- A row chosen with the keys in the image, volume and network lists is no longer left under
  their header when the list scrolls to show it.

## [0.1.1] - 2026-10-22

### Fixed

- ⌃C no longer leaves the pane on the alternate screen when dockerpen runs under something that
  passes the interrupt on, as `npx dockerpen` and `npm start` do: the second interrupt could end
  it between saying goodbye to the terminal and giving the screen back. It takes
  `@pencere/sdk` 0.1.1, which keeps listening until the terminal is given back.

## [0.1.0] - 2026-10-22

### Added

- Containers grouped by compose project, with their state, health, CPU, memory, published
  ports and uptime; filters for running, stopped and those with issues; start, stop, restart,
  pause, kill and remove for one container, a project or several marked ones, and a stop that
  can be undone.
- The detail of a container: live CPU, memory and network charts, why it stopped, health
  checks, ports, networks, mounts and labels; its logs with the program's colours, search and
  follow; its environment with secret-looking values hidden; its processes; the engine's
  whole answer.
- A shell in a container (`e`) and its logs as they come (`F`) in the terminal itself: the
  interface steps aside and comes back where it was.
- Images with their layers, pull and update; volumes with their size; networks; the disk
  Docker takes and a clean-up that says what it frees; the engine's events, and a toast when a
  container dies, runs out of memory or turns unhealthy.
- Everything by keyboard and by mouse alike, a command palette (`:`), and colours and font
  from the terminal's theme, down to an 80×24 pane.
- As an MCP server: `show_docker` shows the interface in any MCP Apps host, and a model can
  list containers, read logs and look at the disk; what changes something is the person's.
- Speaks version 1 of the pencere wire, through `@pencere/sdk` 0.1.

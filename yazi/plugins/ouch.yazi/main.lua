-- Yazi archive preview and compression plugin using ouch (AGENTS.md 5.3)
-- Supports:
--   - Previewer: `ouch list --tree` with scrolling via seek/peek
--   - Compression: `plugin ouch [ext]` (defaults to .zip; accepts any ouch extension)
--   - Decompression: `plugin ouch decompress` or `plugin ouch decompress-here`

local M = {}

local function split_lines(str)
	local lines = {}
	if not str or str == "" then
		return lines
	end
	for line in (str .. "\n"):gmatch("([^\n]*)\n") do
		lines[#lines + 1] = line:gsub("\r$", "")
	end
	if #lines > 0 and lines[#lines] == "" then
		lines[#lines] = nil
	end
	return lines
end

local function basename(path)
	local clean = path:gsub("/+$", "")
	return clean:match("([^/]+)$") or ""
end

local function join_path(dir, name)
	if dir == "/" then
		return "/" .. name
	end
	return dir:gsub("/+$", "") .. "/" .. name
end

local function strip_ext(name)
	local stem = name:match("^(.+)%.[^.]+$")
	if stem and stem ~= "" then
		return stem
	end
	return name
end

local function default_archive_name(targets, cwd, is_dir, ext)
	ext = (ext and ext ~= "") and ext:gsub("^%.", "") or "zip"
	local base
	if #targets == 1 then
		local name = basename(targets[1])
		base = is_dir and name or strip_ext(name)
	else
		base = basename(cwd)
	end
	if not base or base == "" then
		base = "archive"
	end
	return base .. "." .. ext
end

local get_targets = ya.sync(function()
	local targets = {}
	for _, url in pairs(cx.active.selected) do
		targets[#targets + 1] = tostring(url)
	end
	local had_selection = #targets > 0
	if not had_selection and cx.active.current.hovered then
		targets[1] = tostring(cx.active.current.hovered.url)
	end
	return targets, tostring(cx.active.current.cwd), had_selection
end)

function M:peek(job)
	local path = tostring(job.file.path or job.file.url)
	local limit = math.max(1, job.area.h)
	local skip = math.max(0, job.skip or 0)

	local output, err = Command("ouch")
		:arg({ "list", "--tree", "--yes", "--", path })
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	if not output then
		local msg = string.format("ouch unavailable (%s)\nInstall with: sudo pacman -S ouch", tostring(err))
		ya.preview_widget(job, ui.Text(msg):area(job.area):wrap(ui.Wrap.YES))
		return
	end

	if not output.status.success then
		local msg = output.stderr ~= "" and output.stderr or "ouch failed to list archive contents"
		ya.preview_widget(job, ui.Text(msg):area(job.area):wrap(ui.Wrap.YES))
		return
	end

	local lines = split_lines(output.stdout)
	if skip > 0 and skip >= #lines then
		ya.emit("peek", {
			math.max(0, #lines - limit),
			only_if = job.file.url,
			upper_bound = true,
		})
		return
	end

	if #lines == 0 then
		ya.preview_widget(job, ui.Text("(empty archive)"):area(job.area))
		return
	end

	local visible = {}
	local last = math.min(#lines, skip + limit)
	for i = skip + 1, last do
		visible[#visible + 1] = lines[i]
	end

	ya.preview_widget(job, ui.Text.parse(table.concat(visible, "\n")):area(job.area))
end

function M:seek(job)
	local h = cx.active.current.hovered
	if not h or h.url ~= job.file.url then
		return
	end

	ya.emit("peek", {
		math.max(0, cx.active.preview.skip + job.units),
		only_if = job.file.url,
	})
end

local function decompress(targets, cwd, had_selection, here)
	local args = { "decompress" }
	if here then
		args[#args + 1] = "--here"
	end
	args[#args + 1] = "--"
	for _, path in ipairs(targets) do
		args[#args + 1] = path
	end

	local output, err = Command("ouch")
		:arg(args)
		:cwd(cwd)
		:stdin(Command.NULL)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	if not output then
		ya.notify({
			title = "ouch",
			content = string.format("ouch unavailable (%s)", tostring(err)),
			level = "error",
			timeout = 5,
		})
		return
	end

	if not output.status.success then
		local msg = output.stderr ~= "" and output.stderr or "Decompression failed."
		ya.notify({
			title = "ouch",
			content = msg,
			level = "error",
			timeout = 5,
		})
		return
	end

	if had_selection then
		ya.emit("escape", { select = true })
	end

	local label = #targets == 1 and basename(targets[1]) or string.format("%d archives", #targets)
	ya.notify({
		title = "ouch",
		content = here and string.format("Extracted %s here", label) or string.format("Extracted %s", label),
		level = "info",
		timeout = 3,
	})
end

function M:entry(job)
	local targets, cwd, had_selection = get_targets()
	local mode = job.args and job.args[1]
	if mode == "decompress" or mode == "decompress-here" then
		if #targets == 0 then
			ya.notify({
				title = "ouch",
				content = "No archives selected to decompress.",
				level = "warn",
				timeout = 3,
			})
			return
		end
		decompress(targets, cwd, had_selection, mode == "decompress-here")
		return
	end

	if #targets == 0 then
		ya.notify({
			title = "ouch",
			content = "No files selected to compress.",
			level = "warn",
			timeout = 3,
		})
		return
	end

	local is_dir = false
	if #targets == 1 then
		local cha = fs.cha(Url(targets[1]))
		is_dir = cha ~= nil and cha.is_dir
	end

	local default_name = default_archive_name(targets, cwd, is_dir, job.args and job.args[1])
	local name, event = ya.input({
		title = "Compress to (ouch):",
		value = default_name,
		pos = { "top-center", y = 3, w = 50 },
	})
	if event ~= 1 then
		return
	end

	name = (name or ""):match("^%s*(.-)%s*$")
	if name == "" then
		ya.notify({
			title = "ouch",
			content = "Archive name cannot be empty.",
			level = "warn",
			timeout = 3,
		})
		return
	end

	local output_path = name:sub(1, 1) == "/" and name or join_path(cwd, name)
	if fs.cha(Url(output_path)) then
		local overwrite = ya.confirm({
			pos = { "center", w = 50, h = 8 },
			title = "Overwrite archive?",
			body = ui.Text(string.format("'%s' already exists. Overwrite?", output_path)):wrap(ui.Wrap.YES),
		})
		if not overwrite then
			return
		end
	end

	local args = { "compress", "--yes", "--" }
	for _, path in ipairs(targets) do
		args[#args + 1] = path
	end
	args[#args + 1] = output_path

	local output, err = Command("ouch")
		:arg(args)
		:cwd(cwd)
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	if not output then
		ya.notify({
			title = "ouch",
			content = string.format("ouch unavailable (%s)", tostring(err)),
			level = "error",
			timeout = 5,
		})
		return
	end

	if not output.status.success then
		local msg = output.stderr ~= "" and output.stderr or "Compression failed."
		ya.notify({
			title = "ouch",
			content = msg,
			level = "error",
			timeout = 5,
		})
		return
	end

	if had_selection then
		ya.emit("escape", { select = true })
	end

	ya.notify({
		title = "ouch",
		content = string.format("Compressed to %s", name),
		level = "info",
		timeout = 3,
	})
end

return M

-- Yazi inline image previewer using chafa (AGENTS.md 5.2)
-- Uses Unicode symbol/block rendering for reliable low-res previews in Alacritty.

local M = {}

function M:peek(job)
	local path = tostring(job.file.path or job.file.url)
	local w = math.max(1, job.area.w)
	local h = math.max(1, job.area.h)

	local output, err = Command("chafa")
		:arg({
			"--format=symbols",
			"--colors=full",
			"--symbols=block+border+space-wide-inverted",
			"--animate=off",
			string.format("--size=%dx%d", w, h),
			"--",
			path,
		})
		:stdout(Command.PIPED)
		:stderr(Command.PIPED)
		:output()

	if not output then
		local msg = string.format("chafa unavailable (%s)\nInstall with: sudo pacman -S chafa", tostring(err))
		ya.preview_widget(job, ui.Text(msg):area(job.area):wrap(ui.Wrap.YES))
		return
	end

	if not output.status.success then
		local msg = output.stderr ~= "" and output.stderr or "chafa failed to render image"
		ya.preview_widget(job, ui.Text(msg):area(job.area):wrap(ui.Wrap.YES))
		return
	end

	ya.preview_widget(job, ui.Text.parse(output.stdout):area(job.area))
end

function M:seek() end

return M

return {
	"rcarriga/nvim-notify",
	config = function()
		local notify = require("notify")
		notify.setup({
			render = "minimal",
			timeout = 3000,
			-- Fade target: Normal bg, black when transparent
			background_colour = function()
				local bg = vim.api.nvim_get_hl(0, { name = "Normal" }).bg
				return bg and string.format("#%06x", bg) or "#000000"
			end,
		})
		vim.notify = notify
	end,
}

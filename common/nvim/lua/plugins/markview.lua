return {
	"OXY2DEV/markview.nvim",
	ft = { "markdown", "quarto", "rmd", "typst", "asciidoc", "tex" },
	dependencies = { "nvim-tree/nvim-web-devicons" },
	config = function(_, opts)
		-- Colors from noirbuddy
		local function set_markdown_colors()
			local c = require("noirbuddy.colors").all()
			local pink, soft_pink = c.primary, vim.g.theme_soft or "#ff99cc"
			local hl = vim.api.nvim_set_hl

			local function blend(fg, bg, alpha)
				local function ch(hex, i)
					return tonumber(hex:sub(i, i + 1), 16)
				end
				local out = "#"
				for i = 2, 6, 2 do
					out = out .. string.format("%02x", math.floor(ch(fg, i) * alpha + ch(bg, i) * (1 - alpha) + 0.5))
				end
				return out
			end

			-- Palette (headings 1-6, callouts, checkboxes)
			local palette = { [0] = c.noir_6, pink, soft_pink, c.noir_2, c.noir_3, c.noir_4, c.noir_5 }
			for n = 0, 6 do
				local fg = palette[n]
				local bg = blend(fg, c.background, 0.15)
				hl(0, "MarkviewPalette" .. n, { fg = fg, bg = bg, bold = n > 0 })
				hl(0, "MarkviewPalette" .. n .. "Fg", { fg = fg })
				hl(0, "MarkviewPalette" .. n .. "Bg", { bg = bg })
				hl(0, "MarkviewPalette" .. n .. "Sign", { fg = fg })
			end

			-- Horizontal rule gradient
			for i = 0, 9 do
				hl(0, "MarkviewGradient" .. i, { fg = blend(pink, c.background, i / 9) })
			end

			hl(0, "MarkviewCheckboxChecked", { fg = pink })
			hl(0, "MarkviewCheckboxUnchecked", { fg = c.noir_4 })
			hl(0, "MarkviewBlockQuoteNote", { fg = c.diagnostic_info })
			hl(0, "MarkviewBlockQuoteOk", { fg = c.diff_add })
			hl(0, "MarkviewBlockQuoteSpecial", { fg = c.diagnostic_hint })
			hl(0, "MarkviewBlockQuoteWarn", { fg = c.diagnostic_warning })
			hl(0, "MarkviewBlockQuoteError", { fg = c.diagnostic_error })
			hl(0, "MarkviewCode", { bg = c.noir_9 })
			hl(0, "MarkviewCodeFg", { fg = c.noir_9 })
			hl(0, "MarkviewCodeInfo", { fg = c.noir_4, bg = c.noir_9 })
			hl(0, "MarkviewInlineCode", { fg = soft_pink, bg = c.noir_9 })
			hl(0, "MarkviewTableHeader", { fg = pink, bold = true })
			hl(0, "MarkviewTableBorder", { fg = c.noir_6 })
		end

		set_markdown_colors()
		vim.api.nvim_create_autocmd("ColorScheme", {
			callback = set_markdown_colors,
		})
		require("markview").setup(opts)
		vim.schedule(function()
			vim.cmd("Markview Render")
		end)
	end,

	opts = function()
		local headings = {}
		for n, icon in ipairs({ "󰼏  ", "󰎨  ", "󰼑  ", "󰎲  ", "󰼓  ", "󰎴  " }) do
			headings["heading_" .. n] = {
				style = "label",
				icon = icon,
				hl = "MarkviewHeading" .. n,
				padding_left = " ",
				padding_right = " ",
			}
		end
		return {
			preview = {
				icon_provider = "devicons",
				filetypes = { "markdown", "quarto", "rmd", "typst", "asciidoc", "tex" },
			},
			markdown = {
				headings = headings,
				code_blocks = {
					label_direction = "left",
				},
			},
		}
	end,
}

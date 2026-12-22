local header = [[
      ⢀⣀⣤⣤⣤⣴⠶⠦⢤⣄⣤⣄⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠘⣧⠀⢄⠀⠀⠀⠰⡀⠀⠉⠈⠙⢦⣀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠹⣆⠀⠙⠢⣀⠀⢳⠀⠀⢸⠀⠈⠛⢷⠴⠲⠤⣄⣀⡤⠤⢤⣀⣀⠀⠀⢀⣠⣄⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⣿⠀⠀⠀⠈⠳⢾⡀⠀⠀⡇⢀⡴⠋⠀⣠⣞⣉⣀⠀⢀⣀⣀⣉⠙⢶⡋⠀⠀⠙⢶⡀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠘⢧⡀⠐⠢⠤⠼⠛⢶⣼⢷⣿⠞⢩⠟⠋⣁⡴⠛⣉⣉⠤⢤⣉⡉⠓⠿⣟⠲⢄⡀⠙⣦⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠈⣿⡆⠀⠀⠀⢀⣀⣿⠟⠁⣰⠃⠀⡴⢋⡴⠊⣁⣀⣀⠀⠀⠙⢿⠲⢾⡆⠀⠈⠙⢺⡷⣦⡀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠈⠻⢦⣈⠉⣩⣿⡁⠀⡞⢻⠀⢸⠃⢸⣅⡞⠁⠀⠸⣝⣦⠀⠈⡇⠈⣷⠀⠀⠀⢠⡇⠀⣹⡆⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⣴⠛⠋⠁⠀⠳⡄⠻⡌⠳⣼⣤⡏⠙⢧⡀⢀⣀⡼⢈⣧⣀⡿⢡⠟⠀⠆⠀⢨⣧⣠⡟⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠹⡆⠀⠀⠀⠀⠻⣄⠈⢻⣦⣍⣳⣤⣀⣙⣶⣶⡯⠭⠤⠤⠾⣿⣶⡾⠀⣠⠟⠹⡟⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⣿⠀⠀⢇⠀⠀⢹⣦⡀⠙⢦⡉⠙⠓⠶⠦⠤⠤⠴⠒⠛⢩⡿⠋⣀⡼⠁⠀⢠⣧⣄⣀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⣿⠀⠀⠈⠳⣄⡀⣧⠉⠳⢤⡙⢦⡀⠀⠀⠀⠀⠀⣠⠞⣉⣠⠾⠛⠁⣀⣴⠟⣀⠀⠉⢿⣆⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⠘⢷⣄⠀⠀⠀⠙⠻⠦⣄⣤⣽⠶⠿⠦⠴⠖⠒⠛⠛⣉⣁⣠⣤⡶⠛⢩⡟⠉⠀⠀⠀⠀⠉⠳⣄⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⠀⣀⣨⣿⣶⣤⣄⡀⠀⠀⠉⠙⠛⠿⠿⣿⣛⠛⠋⠉⠉⠁⠀⣼⠀⠀⣼⣧⣀⣠⠴⠒⠊⠉⠀⢼⡇⠀⠀
      ⠀⠀⠀⠀⠀⣀⡴⠟⠉⠀⡀⠀⠸⡏⠉⠙⠒⠶⠤⠤⠤⠴⣾⠙⣧⠀⠀⠀⠀⢠⡇⠀⢰⡏⢻⡉⠙⠒⠢⠤⣀⡀⠀⠹⣆⠀
      ⠀⠀⠀⣠⠞⠉⠀⣀⠀⠀⠈⠉⢓⣿⣄⠀⠀⠀⠀⠀⠀⠀⢻⣄⠈⢧⡀⠀⢀⣾⣤⢶⡏⠀⠀⠳⡄⠀⠀⠀⠀⠀⢀⣀⡽⠆
      ⠀⠀⢨⡟⠁⠀⠀⠀⠈⠙⣲⡶⢿⠁⢻⢦⣀⠀⠀⠀⠀⠀⠀⠈⠳⣜⡇⣠⠟⠁⠀⠠⣿⣤⣴⡤⣤⣤⡶⠖⠚⠛⠉⠁⠀⠀
      ⠀⢠⡟⠀⠠⠤⠤⣤⡴⢾⠉⠀⢸⠀⠸⠀⣹⠗⠦⣤⣀⣀⣀⣀⣠⡼⣿⠉⠑⠦⣀⠀⢹⡄⠈⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⢺⡇⠀⠀⢀⠔⠋⠀⡏⠀⠀⠄⢀⡀⣴⠏⠀⠀⠀⢹⡍⠉⠀⠀⡰⢻⣆⠀⠀⠀⠁⠀⣷⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⣼⠀⢀⠖⠁⠀⠀⠸⠀⢀⣄⣠⠞⠟⠁⠀⠀⠀⠀⠘⣷⡆⠀⡰⠁⠈⡏⠙⢦⡀⠀⣰⠿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⣿⣀⣀⣤⠤⣶⣤⠴⠚⠉⠛⠁⠀⠀⠀⠀⠀⠀⠀⠀⠀⢻⡔⠁⠀⠀⢻⠀⠀⠘⢂⡿⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠻⣦⡀⠀⠸⡄⠀⣰⣿⠃⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠈⠻⣆⠈⠀⣰⠏⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
      ⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠘⢷⣼⠋⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀⠀
                                                    
 ███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗ 
 ████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║ 
 ██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║ 
 ██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║ 
 ██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║ 
 ╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝ ]]

return {
	"folke/snacks.nvim",
	priority = 1000,
	lazy = false,
	config = function(_, opts)
		require("snacks").setup(opts)
		local function set_colors()
			vim.api.nvim_set_hl(0, "SnacksPickerToggle", { fg = require("noirbuddy.colors").all().primary })
		end
		set_colors()
		vim.api.nvim_create_autocmd("ColorScheme", { callback = set_colors })
	end,
	opts = {
		-- Dashboard
		dashboard = {
			preset = {
				header = header,
				keys = {
					{ icon = " ", key = "e", desc = "New file", action = ":ene | startinsert" },
					{ icon = " ", key = "r", desc = "Recent", action = ":lua Snacks.picker.recent()" },
					{ icon = "󰈞 ", key = "f", desc = "Find file", action = ":lua Snacks.picker.files()" },
					{ icon = " ", key = "g", desc = "Search text", action = ":lua Snacks.picker.grep()" },
					{ icon = " ", key = "S", desc = "Sessions", action = ":AutoSession search" },
					{ icon = " ", key = "z", desc = "Toggle terminal", action = ":lua Snacks.terminal.toggle()" },
					{ icon = " ", key = "p", desc = "Plugins", action = ":Lazy" },
					{ icon = " ", key = "s", desc = "Settings", action = ":e $MYVIMRC | cd %:p:h" },
					{ icon = " ", key = "m", desc = "Keymaps", action = ":lua Snacks.picker.keymaps()" },
					{ icon = " ", key = "h", desc = "Help", action = ":help" },
					{ icon = " ", key = "q", desc = "Quit", action = ":qa" },
				},
			},
			sections = {
				{ section = "header" },
				{ section = "keys", gap = 1, padding = 1 },
			},
		},

		-- Notifications
		notifier = {
			style = "compact",
			timeout = 3000,
		},

		-- Picker
		picker = {
			ui_select = true,
			exclude = { "node_modules", "dist", "build", "target", ".cache" },
			sources = {
				files = { hidden = true, layout = { preset = "dropdown" } },
				grep = { hidden = true, layout = { preset = "dropdown" } },
				explorer = {
					hidden = false,
					ignored = true,
					exclude = { ".git" },
					layout = { layout = { width = 36 } },
				},
			},
		},

		-- Big files (over 5 MB)
		bigfile = {
			size = 5 * 1024 * 1024,
			line_length = math.huge,
		},

		-- File explorer
		explorer = {},

		-- Floating terminal
		terminal = {
			win = { position = "float", width = 0.8, height = 0.8 },
		},

		-- Images (float at cursor, local files only)
		image = {
			doc = {
				inline = false,
				float = true,
				max_height = 20,
			},
			math = { enabled = false },
			resolve = function(_, src)
				if src:find("^%w%w+://") then
					return "/nonexistent/remote-image"
				end
			end,
		},
	},
}

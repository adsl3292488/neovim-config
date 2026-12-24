return {
	{
		"zbirenbaum/copilot.lua",
		config = true,
		lazy = false,
		opts = {
			panel = {
				enabled = true,
				auto_refresh = true,
				keymap = {
					jump_prev = "[[",
					jump_next = "]]",
					accept = "<CR>",
					refresh = "gr",
					open = "<M-CR>",
				},
				layout = {
					position = "bottom", -- | top | left | right | horizontal | vertical
					ratio = 0.4,
				},
			},
			suggestion = {
				enabled = true,
				auto_trigger = true,
				hide_during_completion = true,
				debounce = 75,
				keymap = {
					accept = "<C-\\>",
					accept_word = "<C-L>",
					accept_line = "<C-H>",
					next = "<C-K>",
					prev = "<C-J>",
					dismiss = "<C-D>",
				},
			},
			filetypes = {
				yaml = false,
				markdown = false,
				help = false,
				gitcommit = true,
				gitrebase = false,
				hgcommit = false,
				svn = false,
				cvs = false,
				lua = true,
				["."] = false,
			},
			copilot_node_command = 'node', -- Node.js version must be > 22.x
			server_opts_overrides = {},
		},
		keys = {
			{ "<leader>cc", "<cmd>Copilot panel<CR>", mode = "n" },
		},
	},
	{
		"CopilotC-Nvim/CopilotChat.nvim",
		dependencies = {
			{ "nvim-lua/plenary.nvim", branch = "master" },
		},
		build = "make tiktoken",
		opts = function()
			local profile_cache_path = vim.fn.stdpath("cache") .. "/copilot_profile.json"

			local function load_last_profile()
				local file = io.open(profile_cache_path, "r")
				if file then
					local content = file:read("*a")
					file:close()
					local ok, data = pcall(vim.fn.json_decode, content)
					if ok and data and data.profile then
						return data.profile
					end
				end
				return nil
			end

			local function save_profile(profile)
				local file = io.open(profile_cache_path, 'w')
				if file then
					file:write(vim.fn.json_encode({ profile = profile }))
					file:close()
				end
			end

			vim.api.nvim_create_user_command("CopilotProfileReset", function()
				os.remove(profile_cache_path)
				vim.notify("Copilot profile reset!", vim.log.levels.INFO)
			end, {})

			local prompt_profiles = require("config.copilot_prompt")

			vim.api.nvim_create_user_command("CopilotPrompts", function(opts)
				local profile = opts.args
				if prompt_profiles[profile] then
					require("CopilotChat").setup({ prompts = prompt_profiles[profile] })
					save_profile(profile)
					vim.notify("Switched to profile '" .. profile .. "'!", vim.log.levels.INFO)
				else
					vim.notify("Profile '" .. profile .. "' not found!", vim.log.levels.ERROR)
				end
			end, {
				nargs = 1,
				complete = function()
					return vim.tbl_keys(prompt_profiles)
				end
			})

			local last_profile = load_last_profile()
			if last_profile and prompt_profiles[last_profile] then
				return {
					prompts = prompt_profiles[last_profile],
					-- model = "claude-sonnet-5"
					highlight_headers = false,
					separator = '---',
				}
			else
				return {
					prompts = prompt_profiles.technical,
					-- model = "claude-sonnet-5"
					highlight_headers = false,
					separator = '---',
				}
			end
		end,
		keys = {
			{ "<F4>",       "<cmd> CopilotChatToggle<CR>",       mode = { "n", "v", "i" }, desc = "Toggle Copilot Chat" },
			{ "<leader>ce", "<cmd> CopilotChatExplain<CR>",      mode = { "n", "v" },      desc = "CopilotChat explain code" },
			{ "<leader>cr", "<cmd> CopilotChatRefactor<CR>",     mode = { "n", "v" },      desc = "CopilotChat refactor code" },
			{ "<leader>cv", "<cmd> CopilotChatReview<CR>",       mode = { "n", "v" },      desc = "CopilotChat review code" },
			{ "<leader>co", "<cmd> CopilotChatOptimize<CR>",     mode = { "n", "v" },      desc = "Copilot Chat optimize code" },
			{ "<leader>cn", "<cmd> CopilotChatBetterNaming<CR>", mode = { "n", "v" },      desc = "CopilotChat better naming" },
			{ "<leader>cf", "<cmd> CopilotChatFixError<CR>",     mode = { "n", "v" },      desc = "CopilotChat fix error" },
			{ "<leader>ct", "<cmd> CopilotChatTests<CR>",        mode = { "n", "v" },      desc = "CopilotChat tests" },
			{ "<leader>cs", "<cmd> CopilotChatStop<CR>",         mode = { "n" },           desc = "CopilotChat stop" },
			{
				"<leader>cl",
				function()
					local history_path = vim.fn.stdpath("data") .. "/copilotchat_history"
					local files = vim.fn.glob(history_path .. "/*", false, true)
					if #files == 0 then
						vim.notify("No saved CopilotChat sessions found", vim.log.levels.WARN)
						return
					end
					local names = {}
					for _, f in ipairs(files) do
						table.insert(names, vim.fn.fnamemodify(f, ":t:r"))
					end
					vim.ui.select(names, { prompt = "Select CopilotChat session to load:" }, function(choice)
						if choice then
							vim.cmd("CopilotChatLoad " .. choice)
						end
					end)
				end,
				mode = { "n" },
				desc = "CopilotChat load",
			},
			{
				"<leader>cp",
				function()
					vim.ui.input({ prompt = "Save chat as: " }, function(name)
						if name and name ~= "" then
							vim.cmd("CopilotChatSave " .. name)
						end
					end)
				end,
				mode = { "n" },
				desc = "CopilotChat save"
			},
			{
				"<leader>cd",
				function()
					local history_path = vim.fn.stdpath("data") .. "/copilotchat_history"
					local files = vim.fn.glob(history_path .. "/*", false, true)
					if #files == 0 then
						vim.notify("No saved CopilotChat sessions found", vim.log.levels.WARN)
						return
					end
					local names = {}
					for _, f in ipairs(files) do
						table.insert(names, vim.fn.fnamemodify(f, ":t:r"))
					end
					vim.ui.select(names, { prompt = "Select CopilotChat session to delete:" }, function(choice)
						if not choice then
							return
						end
						vim.ui.input({ prompt = "Delete '" .. choice .. "'? (y/N): " }, function(confirm)
							if confirm and confirm:lower() == "y" then
								local target = history_path .. "/" .. choice
								local ok = os.remove(target)
								if not ok then
									ok = os.remove(target .. ".json")
								end
								if ok then
									vim.notify("Deleted session '" .. choice .. "'", vim.log.levels.INFO)
								else
									vim.notify("Failed to delete '" .. choice .. "'", vim.log.levels.ERROR)
								end
							end
						end)
					end)
				end,
				mode = { "n" },
				desc = "CopilotChat delete saved session",
			},
		}
	},
	-- CodeCompanion: AI-powered coding assistant with agents and tools
	-- Uses GitHub Copilot as the default adapter
	{
		"olimorris/codecompanion.nvim",
		version = "^19.0.0",
		dependencies = {
			"nvim-lua/plenary.nvim",
			"nvim-treesitter/nvim-treesitter",
		},
		opts = {
			adapters = {
				copilot = function()
					return require("codecompanion.adapters").extend("copilot", {})
				end,
			},
			interactions = {
				chat = {
					adapter = "copilot",
				},
				inline = {
					adapter = "copilot",
				},
			},
			display = {
				chat = {
					window = {
						layout = "vertical",
						position = "right",
						border = "single",
						width = 0.3,
						height = 1.0,
					},
				},
				inline = {
					diffstrategy = "internal",
				},
			},
			providers = {
				pickers = "default",
			},
			prompt_library = require("config.codecompanion_prompt"),
		},
		keys = {
			{ "<F3>",       "<cmd>CodeCompanionChat Toggle<cr>", mode = { "n", "v", "i" }, desc = "CodeCompanion Chat Toggle" },
			{ "<leader>aa", "<cmd>CodeCompanionActions<cr>",     mode = { "n", "v" },      desc = "CodeCompanion Actions" },
			{ "<leader>ai", "<cmd>CodeCompanionChat<cr>",        mode = { "n", "v" },      desc = "CodeCompanion New Chat" },
		},
	},

	-- Render Markdown: Beautiful markdown rendering in chat buffer
	{
		"MeanderingProgrammer/render-markdown.nvim",
		ft = { "markdown", "codecompanion", "codecompanion_chat_input", "copilot-chat" },
		opts = {
			file_types = { "markdown", "codecompanion", "codecompanion_chat_input", "copilot-chat" },
		},
	},

	-- Image Pasting: Paste images from clipboard into chat buffer
	{
		"HakonHarnes/img-clip.nvim",
		event = "VeryLazy",
		opts = {
			filetypes = {
				codecompanion = {
					prompt_for_file_name = false,
					template = "[Image]($FILE_PATH)",
					use_absolute_path = true,
				},
			},
		},
	},
}

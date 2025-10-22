-- abbterm.nvim
local M = {}

-- The core state table.
-- We will store the status of each terminal buffer here.
-- The key is the buffer number, and the value is a table with its state.
-- Example: { [5] = { mode = "Terminal-Normal" } }
local terminals_state = {}

local function update_terminal_state(bufnr, mode)
	if not terminals_state[bufnr] then
		terminals_state[bufnr] = {}
	end
	terminals_state[bufnr]["mode"] = mode
end

-- updates the terminal based on the last recorded state
local function update_terminals()
	for bufnr, data in pairs(terminals_state) do
		if vim.api.nvim_buf_is_valid(bufnr) then
			if data["mode"] == "t" then
				vim.api.nvim_buf_set_option(bufnr, "number", false)
				vim.api.nvim_buf_set_option(bufnr, "relativenumber", false)
			else
				vim.api.nvim_buf_set_option(bufnr, "number", true)
				vim.api.nvim_buf_set_option(bufnr, "relativenumber", true)
			end
		end
	end
end

function RecordTermNTMode()
	if vim.api.nvim_buf_get_option(bufnr, "buftype") ~= "terminal" then
		return
	end
	bufnr = vim.api.nvim_get_current_buf()
	update_terminal_state(bufnr, "nt")
	update_terminals()
end

-- this should be equivalent ta "tnoremap <C-w>N <C-\\><C-n> <Cmd>DoSomething"
vim.api.nvim_set_keymap("t", "<C-w>N", "<C-\\><C-n>:lua RecordTermNTMode()<CR>", { noremap = true })

-- Create a dedicated autocommand group to ensure our autocommands can be
-- cleared and reloaded cleanly.
local group = vim.api.nvim_create_augroup("ABBTerm", { clear = true })

-- TODO: when closing clean the old terminals
vim.api.nvim_create_autocmd("TermOpen", {
	group = group,
	pattern = "term://*",
	callback = function(args)
		vim.cmd("startinsert")
		update_terminal_state(args.buf, "t")
		update_terminals()
	end,
})

vim.api.nvim_create_autocmd("ModeChanged", {
	group = group,
	pattern = "*:t",
	callback = function(args)
		bufnr = vim.api.nvim_get_current_buf()
		update_terminal_state(bufnr, "t")
		update_terminals()
	end,
})

vim.api.nvim_create_autocmd("BufEnter", {
	group = group,
	pattern = "term://*",
	callback = function(args)
		bufnr = vim.api.nvim_get_current_buf()
		if terminals_state[bufnr]["mode"] == "t" then
			vim.cmd("startinsert")
		else
			-- go to normal mode
			vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("<C-\\><C-n>", true, false, true), "n", true)
		end
		update_terminals()
	end,
})

vim.api.nvim_create_autocmd("BufLeave", {
	group = group,
	pattern = "term://*",
	callback = function(args)
		bufnr = vim.api.nvim_get_current_buf()
		if terminals_state[bufnr]["mode"] == "t" then
			-- Set the cursor to the beginning of the last line so that the terminal can keep scrolling
			win = vim.api.nvim_get_current_win()
			last_line = vim.api.nvim_buf_line_count(bufnr)
			vim.api.nvim_win_set_cursor(win, { last_line, 0 })
		end

		update_terminals()
	end,
})

--- Public function to get the current status of all tracked terminals.
--- It cleans up any invalid buffers before returning the state.
--- @return table: The current state of all terminals.
function M.get_status()
	local active_terminals = {}
	for bufnr, data in pairs(terminals_state) do
		-- Only include terminals that are still open and have a valid buffer.
		if data.is_open and vim.api.nvim_buf_is_valid(bufnr) then
			active_terminals[bufnr] = data
		end
	end
	terminals_state = active_terminals -- Update the main state table.
	return terminals_state
end

-- For convenience, let's add a user command to easily inspect the current status.
vim.api.nvim_create_user_command("TerminalStatus", function()
	local status = M.get_status()
	if not status or vim.tbl_isempty(status) then
		print("No active terminals are being tracked.")
	else
		print("Tracked Terminal Status:")
		-- `vim.inspect` provides a readable printout of Lua tables.
		print(vim.inspect(status))
	end
end, {
	-- You can add a description for :help
	desc = "Show the status of tracked terminals",
})

function M.setup(opts)
	-- Default options
	local default_opts = {
		-- Add your default options here
	}
	opts = vim.tbl_deep_extend("force", default_opts, opts or {})
	-- Plugin setup logic here
	print("abbterm.nvim setup complete")
end

return M

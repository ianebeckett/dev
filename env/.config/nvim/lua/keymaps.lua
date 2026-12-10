vim.keymap.set('i', '<C-c>', '<esc>')
vim.keymap.set('n', 'Q', '<nop>')

vim.keymap.set({ 'i', 'c' }, '<C-BS>', '<C-w>', { desc = 'Cut previous word' })
vim.keymap.set('n', '<C-BS>', 'cb', { desc = 'Cut previous word' })
-- terminal fallbacks
vim.keymap.set({ 'i', 'c' }, '<C-h>', '<C-w>', { desc = 'Cut previous word' })
vim.keymap.set('n', '<C-h>', 'cb', { desc = 'Cut previous word' })

vim.keymap.set('i', '<C-Del>', function()
    return vim.fn.col('.') <= #vim.api.nvim_get_current_line() and '<C-o>"_dw' or ''
end, { expr = true, desc = 'Delete next word' })
vim.keymap.set('n', '<C-Del>', '"_dw', { desc = 'Delete next word' })

-- Open the current file's directory in the selected browser.
vim.keymap.set('n', '<leader>pv', vim.g.has_nvim_dir and '<Plug>(nvim-dir-up)' or vim.cmd.Ex)

--vim split window management
--if the cursor is not moving, you probably didn't press the keys quickly enough
vim.keymap.set('n', '<C-w>v', '<C-w>v<C-w>l', { desc = 'Move cursor when splitting window'})
vim.keymap.set('n', '<C-w>s', '<C-w>s<C-w>j', { desc = 'Move cursor when splitting window'})

--center cursor after jumping
vim.keymap.set('n', '<C-d>', '<C-d>zz')
vim.keymap.set('n', '<C-u>', '<C-u>zz')
vim.keymap.set('n', '<C-o>', '<C-o>zz')
vim.keymap.set('n', '<C-i>', '<C-i>zz')
vim.keymap.set('n', '<C-]>', '<C-d>zz')
vim.keymap.set('n', 'n', 'nzzzv')
vim.keymap.set('n', 'N', 'Nzzzv')

--replace selected text with clipboard contents
--try with ve<leader>p to replace a word
vim.keymap.set('x', '<leader>p', '"_dP')
--delete without overwriting clipboard
vim.keymap.set({ 'n', 'v' }, '<leader>d', '\'_d')

--quickfix list navigation
vim.keymap.set('n', '<C-j>', '<Cmd>cnext<CR>zz')
vim.keymap.set('n', '<C-k>', '<Cmd>cprev<CR>zz')

--chmod +x current file without leaving vim
vim.keymap.set('n', '<leader>x', '<Cmd>!chmod +x %<cr>', { silent = true })

-- Source stuff
--vim.keymap.set("n", "<leader>xl", "<cmd>.lua<CR>", { desc = "Execute the current line" })
--vim.keymap.set("n", "<leader>xf", "<cmd>source %<CR>", { desc = "Execute the current file" })

vim.keymap.set('n', '<leader>u', vim.cmd.Undotree)

-- Make U opposite to u.
vim.keymap.set('n', 'U', '<C-r>', { desc = 'Redo' })

vim.keymap.set('n', '<C-b>', '<C-a>', { desc = 'Increment number' })

function Date()
    local row = vim.api.nvim_get_current_line()
    local col = vim.api.nvim_win_get_cursor(0)[2]
    local date = row:sub(0, col) .. '# ' .. os.date('%a %d %b %Y')
    vim.api.nvim_set_current_line(date)
    vim.api.nvim_feedkeys('o', 'n', true)
end
vim.keymap.set('n', '<leader>dl', '<cmd>lua Date()<cr>', { desc = '[d]ate [l]ine' })

-- stay in in visual mode when adjusting indentation
vim.keymap.set("v", "<", "<gv")
vim.keymap.set("v", ">", ">gv")

-- Move selected lines and keep them selected.
vim.keymap.set('x', '<C-j>', ":move '>+1<CR>gv", { desc = 'Move selected lines down' })
vim.keymap.set('x', '<C-k>', ":move '<-2<CR>gv", { desc = 'Move selected lines up' })

vim.keymap.set('n', '<leader>lm', function()
    local history = vim.api.nvim_exec2('messages', { output = true }).output
    local lines = vim.split(history, '\n', { plain = true })
    local buf = vim.api.nvim_create_buf(false, true)
    vim.bo[buf].bufhidden = 'wipe'
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    local win = vim.api.nvim_open_win(buf, true, { split = 'below' })
    vim.api.nvim_win_set_cursor(win, { #lines, 0 })
    vim.keymap.set('n', 'q', '<Cmd>close<CR>', { buffer = buf, desc = 'Close messages' })
end, { desc = 'List messages' })

vim.keymap.set('n', 'ym', function()
    local message = vim.fn.trim(vim.fn.execute('1messages'), '\n')
    vim.fn.setreg(vim.v.register, message)
    local msg = string.format("yanked message", filename)
    vim.notify(msg)
end, { desc = 'Yank the last Neovim message' })

vim.keymap.set("n", "yf", function()
    local filename =  vim.fn.expand("%")
	vim.fn.setreg("+", filename)
    local msg = string.format("yanked %s", filename)
    vim.notify(msg)
end, { desc = "Yank the current buffer's path (usually relative to cwd)" })

vim.keymap.set("n", "yp", function()
    local filename =  vim.fn.expand("%:p")
	vim.fn.setreg("+", filename)
    local msg = string.format("yanked %s", filename)
    vim.notify(msg)
end, { desc = "Yank the current buffer's path (usually relative to cwd)" })

vim.keymap.set("n", "<leader>td", function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = "Toggle diagnostics" })

vim.keymap.set("n", "<leader>tn", function()
    local option = vim.opt.relativenumber --[[@as vim.Option]]
    vim.opt.relativenumber = not option:get()
end, { desc = "Toggle relative line number" })

local telescope = require('telescope')
local actions = require('telescope.actions')
local builtin = require('telescope.builtin')

telescope.setup {
    defaults = {
        layout_strategy = 'horizontal',
        path_display = { 'truncate' },
        mappings = {
            i = {
                ['<C-q>'] = actions.send_selected_to_qflist + actions.open_qflist,
            },
        },
    },
    pickers = {
        grep_string = {
            layout_strategy = 'vertical',
        },
        live_grep = {
            layout_strategy = 'vertical',
        },
        help_tags = {
            layout_strategy = 'center',
            previewer = false,
        },
        find_files = {
            layout_strategy = 'center',
            previewer = false,
        },
        git_files = {
            layout_strategy = 'center',
            previewer = false,
        },
        git_commits = {
            layout_strategy = 'horizontal',
            sorting_strategy = 'ascending',
        },
        git_bcommits = {
            layout_strategy = 'horizontal',
            sorting_strategy = 'ascending',
        },
    },
}

-- Greps, in order of specificity
-- grep for word under the cursor
vim.keymap.set('n', '<leader>pws', function() local word = vim.fn.expand("<cword>") builtin.grep_string({ search = word }) end)
-- grep for WORD under the cursor
vim.keymap.set('n', '<leader>pWs', function() local word = vim.fn.expand("<cWORD>") builtin.grep_string({ search = word }) end)
-- grep for
vim.keymap.set('n', '<leader>ps', function() builtin.grep_string({ search = vim.fn.input("Grep > ") }) end)
vim.keymap.set('n', '<leader>pg', builtin.live_grep, { desc = '[p]roject [g]rep' })

-- Symbol Navigation
vim.keymap.set('n', '<leader>ts', builtin.treesitter, { desc = '[T]reesitter [S]ymbols' })
vim.keymap.set('n', '<leader>ds', builtin.lsp_document_symbols, { desc = '[D]ocument [S]ymbols (LSP)' })
vim.keymap.set('n', '<leader>ws', builtin.lsp_dynamic_workspace_symbols, { desc = '[W]orkspace [S]ymbols (LSP)' })
-- Press Ctrl-Space in the dynamic picker to freeze the current results and fuzzy-refine them locally.

-- Find Files
vim.keymap.set('n', '<leader>vh', builtin.help_tags, { desc = 'neo[v]im [h]elp docs' })
vim.keymap.set('n', '<leader>pf', builtin.find_files, { desc = '[p]roject [f]iles' })
vim.keymap.set('n', '<leader>gf', builtin.git_files, { desc = '[g]it [f]iles' })
vim.keymap.set('n', '<leader>gl', builtin.git_commits, { desc = '[g]it [l]og' })

vim.keymap.set('n', '<leader>qf', builtin.quickfix, { desc = '[Q]uick[Fix]' })
vim.keymap.set('n', '<leader>sr', builtin.resume, { desc = '[S]earch [R]esume' })

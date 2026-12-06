-- check status
-- lua vim.print(vim.pack.get())
-- delete a package by name
-- lua vim.pack.del({<name>})
-- it will reinstall unless it's been removed from vim.pack.add()
vim.pack.add(
    {
        'https://github.com/rose-pine/neovim.git',
        'https://github.com/lewis6991/gitsigns.nvim.git',
        'https://github.com/tpope/vim-fugitive.git',
        'https://github.com/nvim-treesitter/nvim-treesitter.git',
        'https://github.com/folke/lazydev.nvim',
        'https://github.com/saghen/blink.cmp.git',
        'https://github.com/lervag/vimtex.git',
        'https://github.com/nvim-lua/plenary.nvim.git',
        'https://github.com/chentoast/marks.nvim.git',
        { --depends on plenary, ripgrep, fd; replace with mini.pick or other
            src = 'https://github.com/nvim-telescope/telescope.nvim.git',
            version = vim.version.range('^0.2.0'),
        },
        { --depends on plenary; replace with grapple.nvim
            src = 'https://github.com/ThePrimeagen/harpoon',
            version = 'harpoon2',
        },
        {
            src = 'https://github.com/nvim-treesitter/nvim-treesitter-textobjects.git',
            version = 'main',
        },
        {
            src = 'https://github.com/L3MON4D3/LuaSnip.git',
            version = vim.version.range( '^2.4.1'),
        },
    },
    { confirm = false }
)

if not vim.g.has_nvim_dir then return end

vim.opt_local.number = false
vim.opt_local.relativenumber = false

local buf = vim.api.nvim_get_current_buf()
local dir = vim.api.nvim_buf_get_name(buf)

local function map(lhs, rhs, desc)
    vim.keymap.set('n', lhs, rhs, { buffer = buf, silent = true, nowait = true, desc = desc })
end

local function current_path(allow_parent)
    -- The listing adds a slash to directories and displays newlines as NULs.
    local name = vim.api.nvim_get_current_line():gsub('/$', ''):gsub('%z', '\n')
    if name == '..' and allow_parent then return vim.fs.dirname(vim.fs.normalize(dir, { plain = true })) end
    if name == '' or name == '.' or name == '..' or name:find('/', 1, true) then return end
    return vim.fs.joinpath(dir, name)
end

local function open(cmd, path)
    if path then vim.cmd[cmd]({ args = { path }, magic = { file = false, bar = false } }) end
end

local function reload()
    if vim.api.nvim_buf_is_loaded(buf) then vim.api.nvim_buf_call(buf, vim.cmd.edit) end
end

map('v', function() open('vsplit', current_path(true)) end, 'Open in vertical split')
-- map('o', function() open('split', current_path(true)) end, 'Open in horizontal split')
-- map('t', function() open('tabedit', current_path(true)) end, 'Open in new tab')
map('<C-l>', '<Plug>(nvim-dir-reload)', 'Refresh directory')

local function input_path(name)
    if not name or name == '' then return end
    return vim.fn.isabsolutepath(name) == 1 and name or vim.fs.joinpath(dir, name)
end

map('%', function()
    local path = input_path(vim.fn.input('Enter filename: '))
    if not path then return end
    vim.fn.mkdir(vim.fs.dirname(path), 'p')
    open('edit', path)
end, 'Create new file')

map('d', function()
    local name = vim.fn.input('Please give directory name: ')
    local path = input_path(name)
    if not path then return end
    if vim.fn.isdirectory(path) == 1 then
        return vim.notify(('<%s> is already a directory!'):format(name), vim.log.levels.WARN)
    elseif vim.fn.getftype(path) ~= '' then
        return vim.notify(('<%s> is already a file!'):format(name), vim.log.levels.WARN)
    end
    vim.fn.mkdir(path, 'p')
    reload()
end, 'Create new directory')

-- Acknowledge the missing path before autoread reports our own change as E211.
local function check_removed_path(path)
    for _, id in ipairs(vim.api.nvim_list_bufs()) do
        if vim.api.nvim_buf_is_loaded(id) and vim.bo[id].buftype == '' then
            local name = vim.api.nvim_buf_get_name(id)
            if name == path or vim.startswith(name, path .. '/') then
                vim.cmd.checktime({ args = { tostring(id) }, mods = { silent = true, emsg_silent = true } })
            end
        end
    end
end

map('R', function()
    local path = current_path()
    if not path then return end
    local dest = input_path(vim.fn.input('Moving ' .. vim.fn.strtrans(path) .. ' to : ', path))
    if not dest or dest == path then return end
    if vim.uv.fs_lstat(dest) then
        vim.notify('Destination already exists: ' .. dest, vim.log.levels.WARN)
        return
    end
    local ok, err = vim.uv.fs_rename(path, dest)
    if not ok then return vim.notify('Rename failed: ' .. tostring(err), vim.log.levels.ERROR) end
    check_removed_path(path)
    reload()
end, 'Rename file or directory')

map('D', function()
    local path = current_path()
    if not path then return end
    local stat, err = vim.uv.fs_lstat(path)
    if not stat then return vim.notify(err, vim.log.levels.ERROR) end
    local is_dir = stat.type == 'directory'
    local action = is_dir and '*recursive* deletion of directory' or 'deletion of file'
    local name = vim.fn.strtrans(vim.fs.basename(path)) .. (is_dir and '/' or '')
    local reply = vim.fn.input(('Confirm %s <%s> [{y(es)},n(o),a(ll)]: '):format(action, name))
    -- Match netrw's case-sensitive abbreviations for yes and all.
    if vim.fn.match(reply, [[\C^\%(y\%[es]\|a\%[ll]\)$]]) < 0 then return end
    if vim.fn.delete(path, is_dir and 'rf' or '') ~= 0 then
        return vim.notify('Delete failed: ' .. path, vim.log.levels.ERROR)
    end
    check_removed_path(path)
    reload()
end, 'Delete file or directory')

if not vim.g.has_nvim_dir then return end

local function child_path(name)
    if name == '' or name == '.' or name == '..' or name:find('/', 1, true) then
        return nil
    end
    return vim.fs.joinpath(vim.api.nvim_buf_get_name(0), name)
end

local function refresh_or_report(ok, err)
    if ok then
        vim.cmd.edit()
    else
        vim.notify(err, vim.log.levels.ERROR)
    end
end

vim.keymap.set('n', 'd', function()
    local name = vim.fn.input('New directory name: ')
    if name == '' then return end
    local path = child_path(name)
    if not path then
        vim.notify('Enter a single directory name.', vim.log.levels.WARN)
        return
    end
    refresh_or_report(vim.uv.fs_mkdir(path, 511)) -- 0777, subject to umask
end, { buffer = true, nowait = true, desc = 'Create directory' })

vim.keymap.set('n', 'D', function()
    -- The listing adds a slash to directories and displays newlines as NULs.
    local name = vim.api.nvim_get_current_line():gsub('/$', ''):gsub('%z', '\n')
    local path = child_path(name)
    if not path or vim.fn.confirm('Delete ' .. vim.fn.strtrans(path) .. '?', '&Yes\n&No', 2) ~= 1 then return end

    local stat, err = vim.uv.fs_lstat(path)
    if not stat then return refresh_or_report(nil, err) end
    -- rmdir only removes empty directories; unlink never follows symlinks.
    local remove = stat.type == 'directory' and vim.uv.fs_rmdir or vim.uv.fs_unlink
    refresh_or_report(remove(path))
end, { buffer = true, nowait = true, desc = 'Delete file or empty directory' })

---@brief
--- To configure typescript language server, add a
--- [`tsconfig.json`](https://www.typescriptlang.org/docs/handbook/tsconfig-json.html) or
--- [`jsconfig.json`](https://code.visualstudio.com/docs/languages/jsconfig) to the root of your
--- project.
---
--- Here's an example that disables type checking in JavaScript files.
---
--- ```json
--- {
---   "compilerOptions": {
---     "module": "commonjs",
---     "target": "es6",
---     "checkJs": false
---   },
---   "exclude": [
---     "node_modules"
---   ]
--- }
--- ```
---
--- Use the `:LspTypescriptSourceAction` command to see "whole file" ("source") code-actions such as:
--- - organize imports
--- - remove unused code

local function read_package(path)
  local ok, package = pcall(function()
    return vim.json.decode(table.concat(vim.fn.readfile(path), '\n'))
  end)
  return ok and type(package) == 'table' and package or {}
end

local function legacy_adapter(root)
  local dir = root
  while dir do
    local command = vim.fs.joinpath(dir, 'node_modules/.bin/typescript-language-server')
    if vim.fn.executable(command) == 1 then
      return { command, '--stdio' }
    end
    if vim.uv.fs_lstat(command)
      or vim.uv.fs_stat(vim.fs.joinpath(dir, 'node_modules/typescript-language-server')) then
      return nil, 'Project-local typescript-language-server is incomplete or not executable; reinstall it.'
    end
    local parent = vim.fs.dirname(dir)
    if parent == dir then break end
    dir = parent
  end
  local command = vim.fn.exepath('typescript-language-server')
  if command ~= '' then
    return { command, '--stdio' }
  end
  return nil, 'TypeScript 6 and earlier require typescript-language-server; install the adapter locally or on PATH.'
end

local function workspace_typescript_server(root)
  -- Match typescript-language-server's workspace lookup, including package-manager SDKs.
  local module_folders = {
    'node_modules/typescript/lib',
    '.vscode/pnpify/typescript/lib',
    '.yarn/sdks/typescript/lib',
    '.pnpm/sdks/typescript/lib',
  }
  local dir = root
  while dir do
    for _, folder in ipairs(module_folders) do
      local lib = vim.fs.joinpath(dir, folder)
      if vim.uv.fs_stat(lib) then
        local package = read_package(vim.fs.joinpath(vim.fs.dirname(lib), 'package.json'))
        -- Use the nearest workspace installation, never a global TypeScript fallback.
        local major = type(package.version) == 'string'
          and tonumber(package.version:match('^(%d+)%.'))
        if not major then
          return nil
        end
        if major >= 7 then
          -- TypeScript 7 provides native LSP through its own compiler launcher.
          local launcher = type(package.bin) == 'table' and package.bin.tsc or package.bin
          if type(launcher) == 'string' then
            local path = vim.fs.joinpath(vim.fs.dirname(lib), launcher)
            if vim.fn.filereadable(path) == 1 then
              return { cmd = { 'node', path, '--lsp', '--stdio' } }
            end
          end
          return nil
        end
        local tsserver = vim.fs.joinpath(lib, 'tsserver.js')
        if vim.fn.filereadable(tsserver) == 1 then
          local command, reason = legacy_adapter(root)
          if not command then return nil, reason end
          return { cmd = command, tsserver = tsserver }
        end
        -- An incomplete nearest installation must not silently select a parent SDK.
        return nil
      end
    end
    local parent = vim.fs.dirname(dir)
    if parent == dir then
      break
    end
    dir = parent
  end
  return false
end

local missing_typescript_notified = {}

---@type vim.lsp.Config
return {

  init_options = { hostInfo = 'neovim' },

  cmd = function(dispatchers, config)
    local server, reason = workspace_typescript_server(config.root_dir)
    assert(server, reason or 'No compatible workspace TypeScript language server found')
    config.init_options = vim.deepcopy(config.init_options or {})
    if server.tsserver then
      config.init_options.tsserver = config.init_options.tsserver or {}
      config.init_options.tsserver.path = server.tsserver
      config.init_options.tsserver.fallbackPath = nil
    else
      config.init_options.tsserver = nil
    end
    return vim.lsp.rpc.start(server.cmd, dispatchers, {
      cwd = config.root_dir,
      env = config.cmd_env,
    })
  end,

  filetypes = {
    'javascript',
    'javascriptreact',
    'javascript.jsx',
    'typescript',
    'typescriptreact',
    'typescript.tsx',
  },

  root_dir = function(bufnr, on_dir)
    local filename = vim.api.nvim_buf_get_name(bufnr)
    if filename == '' then
      return
    end
    local buffer_dir = vim.fs.dirname(filename)
    -- Prefer a shared lockfile root for monorepos, then the nearest project marker.
    local root_markers = {
      { 'package-lock.json', 'yarn.lock', 'pnpm-lock.yaml', 'bun.lockb', 'bun.lock' },
      { 'tsconfig.json', 'jsconfig.json', 'package.json' },
      '.git',
    }
    -- Keep dependency lookup relative to the file when no project marker exists.
    local project_root = vim.fs.root(bufnr, root_markers) or buffer_dir
    local server, reason = workspace_typescript_server(project_root)
    if server then
      on_dir(project_root)
      return
    end
    if missing_typescript_notified[project_root] then
      return
    end
    local manifests = vim.fs.find('package.json', {
      path = buffer_dir,
      upward = true,
      stop = vim.fs.dirname(project_root),
      type = 'file',
      limit = math.huge,
    })
    for _, path in ipairs(manifests) do
      local package = read_package(path)
      for _, field in ipairs({ 'dependencies', 'devDependencies', 'peerDependencies', 'optionalDependencies' }) do
        if type(package[field]) == 'table' and package[field].typescript ~= nil then
          missing_typescript_notified[project_root] = true
          vim.schedule(function()
            vim.notify(
              (reason or 'Workspace TypeScript installation missing or incomplete; install project dependencies to enable TypeScript LSP.') .. '\n' .. project_root,
              vim.log.levels.WARN,
              { title = 'ts_ls' }
            )
          end)
          return
        end
      end
    end
  end,

  handlers = {
    -- An explicit path must be honored, even if the adapter has fallback logic.
    ['$/typescriptVersion'] = function(_, result, ctx)
      local client = vim.lsp.get_client_by_id(ctx.client_id)
      local tsserver = client and client.config.init_options and client.config.init_options.tsserver
      if not tsserver or not tsserver.path then return end
      if not result or result.source ~= 'user-setting' then
        client:stop(true)
        vim.notify(
          'TypeScript LSP stopped: the adapter did not use the explicitly selected project engine.\n' .. tsserver.path,
          vim.log.levels.ERROR,
          { title = 'ts_ls' }
        )
      end
    end,

    -- handle rename request for certain code actions like extracting functions / types
    ['_typescript.rename'] = function(_, result, ctx)
      local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
      vim.lsp.util.show_document({
        uri = result.textDocument.uri,
        range = {
          start = result.position,
          ['end'] = result.position,
        },
      }, client.offset_encoding)
      vim.lsp.buf.rename()
      return vim.NIL
    end,
  },

  commands = {
    ['editor.action.showReferences'] = function(command, ctx)
      local client = assert(vim.lsp.get_client_by_id(ctx.client_id))
      local file_uri, position, references = unpack(command.arguments)
      ---@cast file_uri string
      ---@cast position lsp.Position
      ---@cast references lsp.Location[]
      local quickfix_items = vim.lsp.util.locations_to_items(references, client.offset_encoding)
      vim.fn.setqflist({}, ' ', {
        title = command.title,
        items = quickfix_items,
        context = {
          command = command,
          bufnr = ctx.bufnr,
        },
      })
      vim.lsp.util.show_document({
        uri = file_uri,
        range = {
          start = position,
          ['end'] = position,
        },
      }, client.offset_encoding)
      vim.cmd('botright copen')
    end,
  },

  on_attach = function(client, bufnr)
    -- Both backends can advertise whole-file `source.*` actions.
    -- Do not assume every server version advertises action kinds.
    vim.api.nvim_buf_create_user_command(bufnr, 'LspTypescriptSourceAction', function()
      local provider = client.server_capabilities.codeActionProvider
      local kinds = type(provider) == 'table' and provider.codeActionKinds or nil
      local source_actions = vim.tbl_filter(function(action)
        return vim.startswith(action, 'source.')
      end, kinds or {})
      if #source_actions == 0 then
        vim.notify('This TypeScript server does not advertise source actions.', vim.log.levels.INFO)
        return
      end
      vim.lsp.buf.code_action({
        context = {
          only = source_actions,
         -- skip current-line diagnostic collection for whole-file code actions
          diagnostics = {},
        },
      })
    end, {})
  end,
}

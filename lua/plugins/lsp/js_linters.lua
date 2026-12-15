local M = {}

-- Ordered by priority: first match wins ties.
local LINTERS = {
  {
    name = "oxlint",
    files = { ".oxlintrc.json", ".oxlintrc.jsonc", "oxlint.config.ts" },
    pkg_fields = { "oxlint", "vite-plus" },
  },
  {
    name = "biome",
    files = { "biome.json", "biome.jsonc", ".biome.json", ".biome.jsonc" },
    pkg_fields = { "biomejs" },
  },
  {
    name = "eslint",
    files = {
      ".eslintrc",
      ".eslintrc.js",
      ".eslintrc.cjs",
      ".eslintrc.yaml",
      ".eslintrc.yml",
      ".eslintrc.json",
      "eslint.config.js",
      "eslint.config.mjs",
      "eslint.config.cjs",
      "eslint.config.ts",
      "eslint.config.mts",
      "eslint.config.cts",
    },
    pkg_fields = { "eslintConfig" },
  },
}

local SHARED_FILETYPES = {
  astro = true,
  javascript = true,
  javascriptreact = true,
  svelte = true,
  typescript = true,
  typescriptreact = true,
  vue = true,
}

---@param fname string
---@param names string[]
---@return string?
local function nearest_dir(fname, names)
  local path = vim.fs.find(names, { path = fname, upward = true, type = "file", limit = 1 })[1]
  return path and vim.fs.dirname(path) or nil
end

---@param fname string
---@param field string
---@return string?
local function nearest_pkg_field_dir(fname, field)
  local packages = vim.fs.find({ "package.json", "package.json5" }, {
    path = vim.fn.fnamemodify(fname, ":h"),
    upward = true,
    type = "file",
    limit = math.huge,
  })
  if #packages == 0 then
    return nil
  end

  for _, path in ipairs(packages) do
    local file = io.open(path, "r")
    if file then
      for line in file:lines() do
        if line:find(field, 1, true) then
          file:close()
          return vim.fs.dirname(packages[1])
        end
      end
      file:close()
    end
  end
end

---@param fname string
---@param linter table
---@return integer?
local function linter_depth(fname, linter)
  local dir = nearest_dir(fname, linter.files)
  local depth = dir and #dir or nil

  for _, field in ipairs(linter.pkg_fields) do
    local pkg_dir = nearest_pkg_field_dir(fname, field)
    if pkg_dir then
      depth = math.max(depth or 0, #pkg_dir)
    end
  end

  return depth
end

---@param fname string
---@return string?
local function choose_linter(fname)
  local chosen, chosen_depth

  for _, linter in ipairs(LINTERS) do
    local depth = linter_depth(fname, linter)
    if depth and (not chosen_depth or depth > chosen_depth) then
      chosen, chosen_depth = linter.name, depth
    end
  end

  return chosen
end

---@param name string
---@return string|fun(bufnr: integer, on_dir: fun(root_dir?: string))|nil
local function upstream_root_dir(name)
  for _, path in ipairs(vim.api.nvim_get_runtime_file(("lsp/%s.lua"):format(name), true)) do
    if not path:find("/after/", 1, true) then
      local ok, chunk = pcall(loadfile, path)
      local loaded, config = ok and chunk and pcall(chunk)
      if loaded and type(config) == "table" and config.root_dir ~= nil then
        return config.root_dir
      end
    end
  end
end

---@param name string
local function install_gate(name)
  local upstream, resolved

  local function base()
    if not resolved then
      upstream = upstream_root_dir(name)
      resolved = true
    end
    return upstream
  end

  vim.lsp.config(name, {
    root_dir = function(bufnr, on_dir)
      local upstream_root = base()

      local function delegate()
        if type(upstream_root) == "function" then
          return upstream_root(bufnr, on_dir)
        elseif type(upstream_root) == "string" then
          return on_dir(upstream_root)
        end
      end

      local fname = vim.api.nvim_buf_get_name(bufnr)
      if fname == "" or not SHARED_FILETYPES[vim.bo[bufnr].filetype] then
        return delegate()
      end

      local chosen = choose_linter(fname)
      if chosen == nil or chosen == name then
        return delegate()
      end
    end,
  })
end

function M.install()
  local declared = {}
  for _, name in ipairs(Utils.lsp.servers()) do
    declared[name] = true
  end

  for _, linter in ipairs(LINTERS) do
    if declared[linter.name] then
      install_gate(linter.name)
    end
  end
end

return M

_G.Utils = _G.Utils or {}
_G.Utils.lsp = _G.Utils.lsp or {}

local methods = vim.lsp.protocol.Methods

local SERVERS_DIR = vim.fn.stdpath("config") .. "/after/lsp"

---@return string[]
function Utils.lsp.servers()
  ---@type string[]
  local files = vim.fn.readdir(SERVERS_DIR)

  return vim.tbl_map(function(file)
    return vim.fn.fnamemodify(file, ":t:r")
  end, files)
end

local function apply_global_config()
  local capabilities

  local ok, blink = pcall(require, "blink.cmp")
  if ok then
    capabilities = blink.get_lsp_capabilities(nil, true)
    capabilities.textDocument.onTypeFormatting = { dynamicRegistration = false }
  else
    capabilities = vim.lsp.protocol.make_client_capabilities()
  end

  vim.lsp.config("*", { capabilities = capabilities })

  vim.filetype.add({
    extension = {
      json = "jsonc",
    },
  })
end

---@param servers string[]
---@return string[] from_mason, string[] from_elsewhere
local function partition(servers)
  local mapping = require("mason-lspconfig").get_mappings().lspconfig_to_package
  local from_mason, from_elsewhere = {}, {}

  for _, name in ipairs(servers) do
    if mapping[name] then
      from_mason[#from_mason + 1] = name
    else
      from_elsewhere[#from_elsewhere + 1] = name
    end
  end

  return from_mason, from_elsewhere
end

---@param opts Utils.lsp.Opts
---@param servers string[]
local function setup_mason(opts, servers)
  Pack.add({
    "https://github.com/mason-org/mason.nvim",
    "https://github.com/mason-org/mason-lspconfig.nvim",
    "https://github.com/WhoIsSethDaniel/mason-tool-installer.nvim",
  })

  local mason = require("mason")

  mason.setup({ ui = { icons = Utils.icons.mason } })
  vim.keymap.set("n", "<leader>,", "<CMD>Mason<CR>", { desc = "Open Mason" })

  local tools = {}
  if Flags.debugger then
    vim.list_extend(tools, opts.debuggers)
  end
  vim.list_extend(tools, opts.tools)
  require("mason-tool-installer").setup({ ensure_installed = tools })

  local from_mason, from_elsewhere = partition(servers)

  require("mason-lspconfig").setup({
    ensure_installed = from_mason,
    automatic_enable = true,
  })
  vim.lsp.enable(from_elsewhere)
end

---@param servers string[]
local function warn_without_cmd(servers)
  local broken = {}

  for _, name in ipairs(servers) do
    local cmd = vim.lsp.config[name] and vim.lsp.config[name].cmd
    if type(cmd) ~= "table" and type(cmd) ~= "function" then
      broken[#broken + 1] = name
    end
  end

  if #broken > 0 then
    vim.notify(
      ("LSP: no `cmd` defined for %d server(s): %s"):format(#broken, table.concat(broken, ", ")),
      vim.log.levels.WARN
    )
  end
end

---@param buf integer
local function attach_keymaps(buf)
  if vim.b[buf].lsp_keymaps_set then
    return
  end

  local function map(mode, lhs, rhs, desc)
    vim.keymap.set(mode, lhs, rhs, { noremap = true, silent = true, buffer = buf, desc = desc })
  end

  map("n", "gk", vim.lsp.buf.declaration, "Go to declaration")
  map("n", "gd", Snacks.picker.lsp_definitions, "Show LSP definitions")
  map("n", "grr", Snacks.picker.lsp_references, "Show LSP references")
  map("n", "gri", Snacks.picker.lsp_implementations, "Show LSP implementations")
  map("n", "grt", Snacks.picker.lsp_type_definitions, "Show LSP type definitions")
  map("n", "gb", Snacks.picker.diagnostics_buffer, "Show buffer diagnostics")
  map("n", "gl", vim.diagnostic.open_float, "Show line diagnostics")

  local function jump(opts)
    opts.on_jump = function(_, bufnr)
      vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
    end
    vim.diagnostic.jump(opts)
  end

  map("n", "[d", function()
    jump({ count = -1 })
  end, "Go to previous diagnostic")
  map("n", "]d", function()
    jump({ count = 1 })
  end, "Go to next diagnostic")
  map("n", "[e", function()
    jump({ count = -1, severity = vim.diagnostic.severity.ERROR })
  end, "Go to previous error")
  map("n", "]e", function()
    jump({ count = 1, severity = vim.diagnostic.severity.ERROR })
  end, "Go to next error")

  map("n", "grl", function()
    vim.cmd.lsp("restart")
  end, "Restart LSP")

  vim.keymap.set({ "n", "x" }, "<a-o>", function()
    vim.lsp.buf.selection_range(vim.v.count1)
  end, { buffer = buf, desc = "Selection range: outer" })

  vim.keymap.set({ "n", "x" }, "<a-i>", function()
    vim.lsp.buf.selection_range(-vim.v.count1)
  end, { buffer = buf, desc = "Selection range: inner" })

  vim.b[buf].lsp_keymaps_set = true
end

---@param client vim.lsp.Client
---@param buf integer
local function enable_completion(client, buf)
  if not vim.g.native_completion or not client:supports_method(methods.textDocument_completion, buf) then
    return
  end

  vim.lsp.completion.enable(true, client.id, buf, { autotrigger = true })

  vim.keymap.set("i", "<c-space>", function()
    vim.lsp.completion.get()
  end, { noremap = true, silent = true, buffer = buf, desc = "Trigger completion" })
end

---@param client vim.lsp.Client
---@param buf integer
local function enable_inline_completion(client, buf)
  if not client:supports_method(methods.textDocument_inlineCompletion, buf) then
    return
  end

  vim.lsp.inline_completion.enable(Flags.suggestions == "lsp", { client_id = client.id, bufnr = buf })

  if not vim.lsp.inline_completion.is_enabled({ client_id = client.id, bufnr = buf }) then
    return
  end

  local sidekick = Utils.require_safe("sidekick")

  vim.keymap.set("i", "<Tab>", function()
    if sidekick and sidekick.nes_jump_or_apply() then
      return
    end

    if vim.lsp.inline_completion.get({ bufnr = buf }) then
      return
    end

    if vim.snippet.active({ direction = 1 }) then
      return "<Cmd>lua vim.snippet.jump(1)<CR>"
    end

    return "<Tab>"
  end, { expr = true, replace_keycodes = true, buffer = buf, desc = "Apply inline completion suggestion" })

  vim.keymap.set("i", "<a-n>", function()
    vim.lsp.inline_completion.select({ bufnr = buf, count = 1 })
  end, { buffer = buf, desc = "Next inline completion suggestion" })

  vim.keymap.set("i", "<a-p>", function()
    vim.lsp.inline_completion.select({ bufnr = buf, count = -1 })
  end, { buffer = buf, desc = "Previous inline completion suggestion" })
end

---@param client vim.lsp.Client
---@param buf integer
local function enable_document_color(client, buf)
  if client:supports_method(methods.textDocument_documentColor, buf) then
    vim.lsp.document_color.enable(true, { bufnr = buf }, { style = "virtual" })
  end
end

---@param client vim.lsp.Client
---@param buf integer
local function enable_inlay_hints(client, buf)
  if not client:supports_method(methods.textDocument_inlayHint, buf) then
    return
  end

  if vim.g.inlayhints then
    vim.lsp.inlay_hint.enable()
  end

  vim.keymap.set("n", "<leader>&", function()
    local current_state = vim.lsp.inlay_hint.is_enabled()
    local icon = current_state and Utils.icons.core.toggle.disabled or Utils.icons.core.toggle.enabled
    local message = current_state and "Inlay hints disabled" or "Inlay hints enabled"
    vim.lsp.inlay_hint.enable(not current_state)
    print(icon .. " " .. message)
  end, { noremap = true, silent = true, buffer = buf, desc = "Toggle inlay hints" })
end

---@param client vim.lsp.Client
---@param buf integer
local function enable_on_type_formatting(client, buf)
  if client:supports_method(methods.textDocument_onTypeFormatting, buf) then
    vim.lsp.on_type_formatting.enable(true, { client_id = client.id })
  end
end

local function setup_attach()
  vim.api.nvim_create_autocmd("LspAttach", {
    desc = "LSP buffer setup",
    callback = function(args)
      local client = vim.lsp.get_client_by_id(args.data.client_id)
      if not client then
        return
      end

      attach_keymaps(args.buf)
      enable_completion(client, args.buf)
      enable_inline_completion(client, args.buf)
      enable_document_color(client, args.buf)
      enable_inlay_hints(client, args.buf)
      enable_on_type_formatting(client, args.buf)
    end,
  })
end

local function setup_diagnostics()
  local signs = {}
  for kind, icon in pairs(Utils.icons.diagnostics) do
    signs[vim.diagnostic.severity[kind:upper()]] = icon
  end

  vim.diagnostic.config({
    float = { border = "rounded" },
    severity_sort = true,
    signs = { text = signs },
    underline = true,
    update_in_insert = false,
    virtual_text = {
      spacing = 4,
      source = "if_many",
      prefix = Utils.icons.core.bullet,
    },
  })
end

---@class Utils.lsp.Opts
---@field tools string[]
---@field debuggers string[]

---@param opts Utils.lsp.Opts
Utils.lsp.setup = function(opts)
  apply_global_config()
  setup_attach()
  setup_diagnostics()

  local servers = Utils.lsp.servers()
  if Flags.suggestions ~= "lsp" then
    servers = vim.tbl_filter(function(name)
      return name ~= "copilot"
    end, servers)
  end

  Pack.add({ "https://github.com/neovim/nvim-lspconfig" })
  if Flags.mason then
    setup_mason(opts, servers)
  else
    vim.lsp.enable(servers)
  end
  warn_without_cmd(servers)
end

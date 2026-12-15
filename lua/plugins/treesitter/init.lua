Pack.add({
  { src = "https://github.com/nvim-treesitter/nvim-treesitter" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter-textobjects", version = "main" },
  { src = "https://github.com/nvim-treesitter/nvim-treesitter-context" },
  { src = "https://github.com/windwp/nvim-ts-autotag" },
})

vim.g.no_plugin_maps = true -- Disable entire built-in ftplugin mappings to avoid conflicts with textobjects.

local autotag = require("nvim-ts-autotag")
local context = require("treesitter-context")
local parsers = require("nvim-treesitter.parsers")
local treesitter = require("nvim-treesitter")

local ensure_installed = {
  "regex",
}

local function apply(buf)
  vim.bo[buf].syntax = "ON"
  vim.bo[buf].indentexpr = treesitter.indentexpr

  if buf ~= vim.api.nvim_get_current_buf() then
    return
  end

  vim.wo.foldlevel = 99
  vim.wo.foldmethod = "expr"
  vim.wo.foldexpr = vim.treesitter.foldexpr
  vim.wo.foldtext = vim.lsp.foldtext
end

local attempted = {}

local function enable(buf, lang, retry)
  if pcall(vim.treesitter.start, buf, lang) then
    apply(buf)
    return
  end

  if retry or attempted[lang] or not parsers[lang] then
    return
  end

  attempted[lang] = true
  treesitter.install(lang):await(function()
    if vim.api.nvim_buf_is_valid(buf) then
      enable(buf, lang, true)
    end
  end)
end

vim.api.nvim_create_autocmd("FileType", {
  desc = "Enable Treesitter",
  pattern = "*",
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then
      return
    end

    local filetype = vim.bo[args.buf].filetype
    enable(args.buf, vim.treesitter.language.get_lang(filetype) or filetype)
  end,
})

vim.api.nvim_create_autocmd("VimEnter", {
  desc = "Install missing treesitter parsers",
  once = true,
  callback = function()
    local missing = vim.tbl_filter(function(lang)
      return not vim.treesitter.language.add(lang)
    end, ensure_installed)

    if #missing > 0 then
      treesitter.install(missing):await(function() end)
    end
  end,
})

vim.api.nvim_create_autocmd("PackChanged", {
  desc = "Update treesitter parsers",
  callback = function(args)
    if args.data.spec and args.data.spec.name == "nvim-treesitter" and args.data.kind == "update" then
      vim.schedule(function()
        treesitter.update()
      end)
    end
  end,
})

context.setup({
  enable = true,
  mode = "cursor", -- 'cursor' 'topline'
  max_lines = 3,
})

autotag.setup({
  opts = {
    enable_close = true, -- Auto close tags
    enable_rename = true, -- Auto rename pairs of tags
    enable_close_on_slash = false, -- Auto close on trailing </
  },
})

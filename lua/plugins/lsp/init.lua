vim.lsp.log.set_level(vim.log.levels.ERROR)

local TOOLS = {
  "goimports",
  "kdlfmt",
  "kulala-fmt",
  "shellcheck",
  "shfmt",
  "sqruff",
  "stylua",
  "tree-sitter-cli",
  "typstyle",
}

local DEBUGGERS = {
  "codelldb",
  "delve",
  "js-debug-adapter",
}

require("plugins.lsp.js_linters").install()

Utils.lsp.setup({
  tools = TOOLS,
  debuggers = DEBUGGERS,
})

-- https://github.com/stevearc/conform.nvim?tab=readme-ov-file#formatters | :h conform-formatters
Pack.add({ "https://github.com/stevearc/conform.nvim" })

local conform = require("conform")

local groups = {
  frontend = {
    filetypes = {
      "astro",
      "css",
      "html",
      "javascript",
      "javascriptreact",
      "json",
      "jsonc",
      "scss",
      "typescript",
      "typescriptreact",
    },
    formatters = {
      "prettier",
      "prettierd",
      "biome",
      "biome-check",
      "biome-organize-imports",
      "oxfmt",
    },
  },
  go = { filetypes = { "go" }, formatters = { "gofmt", "goimports" } },
  http = { filetypes = { "http" }, formatters = { "kulala-fmt" } },
  kdl = { filetypes = { "kdl" }, formatters = { "kdlfmt" } },
  lua = { filetypes = { "lua" }, formatters = { "stylua" } },
  nix = { filetypes = { "nix" }, formatters = { "nixfmt" } },
  python = {
    filetypes = { "python" },
    formatters = { "ruff_fix", "ruff_format", "ruff_organize_imports" },
  },
  sh = { filetypes = { "sh" }, formatters = { "shfmt" } },
  sql = { filetypes = { "sql" }, formatters = { "sqruff" } },
  typst = { filetypes = { "typst" }, formatters = { "typstyle" } },
}

local formatters_by_ft = {}
for _, group in pairs(groups) do
  for _, filetype in ipairs(group.filetypes) do
    formatters_by_ft[filetype] = group.formatters
  end
end

local function no_biome_or_oxfmt(self, ctx)
  return not conform.get_formatter_config("biome", ctx.buf).cwd(self, ctx)
    and not conform.get_formatter_config("oxfmt", ctx.buf).cwd(self, ctx)
end

conform.setup({
  formatters_by_ft = formatters_by_ft,
  formatters = {
    ["oxfmt"] = { require_cwd = true },
    ["biome"] = { require_cwd = true },
    ["biome-check"] = { require_cwd = true },
    ["biome-organize-imports"] = { require_cwd = true },
    ["prettier"] = { require_cwd = true, condition = no_biome_or_oxfmt },
    ["prettierd"] = { require_cwd = true, condition = no_biome_or_oxfmt },
  },
  default_format_opts = { lsp_format = "fallback" },
  format_on_save = { timeout_ms = 500 },
})

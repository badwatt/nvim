-- https://github.com/mfussenegger/nvim-lint?tab=readme-ov-file#available-linters
Pack.add({ "https://github.com/mfussenegger/nvim-lint" })

local lint = require("lint")

lint.linters_by_ft = {
  json = { "biomejs" },
  sh = { "shellcheck" },
  sql = { "sqruff" },
}

local function try_lint()
  if vim.bo.modifiable then
    lint.try_lint(nil, { ignore_errors = true })
  end
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufWritePost", "InsertLeave", "TextChanged" }, {
  desc = "Run filetype linters",
  callback = try_lint,
})

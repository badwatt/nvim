Pack.add({ "https://github.com/windwp/nvim-autopairs" })

vim.api.nvim_create_autocmd("InsertEnter", {
  once = true,
  callback = function()
    local autopairs = require("nvim-autopairs")

    autopairs.setup({
      check_ts = true,
      map_bs = false,
      map_cr = false,
    })

    vim.keymap.set("i", "<CR>", function()
      if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected >= 0 then
        return vim.keycode("<C-y>")
      end
      return autopairs.completion_confirm()
    end, { expr = true, replace_keycodes = false, desc = "Accept completion or insert newline" })
  end,
})

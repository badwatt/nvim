Pack.add({
  "https://github.com/nvim-lua/plenary.nvim",
  "https://github.com/folke/todo-comments.nvim",
})
local todo_comments = require("todo-comments")

todo_comments.setup()

-- The highlight path still calls vim.treesitter.get_captures_at_pos(), deprecated
-- in 0.14. get_captures() is the same query without the warning.
local highlight = require("todo-comments.highlight")
local is_comment = highlight.is_comment

highlight.is_comment = function(buf, row, col)
  local ok, captures = pcall(vim.treesitter.get_captures, buf, { row, col })
  if not ok or #captures == 0 then
    return is_comment(buf, row, col)
  end

  for _, capture in ipairs(captures) do
    if capture.capture == "comment" then
      return true
    end
  end

  return false
end

vim.keymap.set("n", "<leader>ft", function()
  Snacks.picker.todo_comments()
end, { desc = "show TODO" })

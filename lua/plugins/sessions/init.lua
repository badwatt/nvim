vim.api.nvim_create_autocmd("VimLeavePre", {
  group = vim.api.nvim_create_augroup("sessions", {}),
  desc = "Autowrite current session",
  nested = true,
  once = true,
  callback = function()
    if vim.v.this_session ~= "" then
      Utils.sessions.write(nil, { force = true })
    end
  end,
})

vim.api.nvim_create_autocmd("VimLeavePre", {
  desc = "Save a draft session when there is no current session",
  callback = function()
    if Utils.sessions.has_valid_buffers() and vim.v.this_session == "" then
      Utils.sessions.write("draft")
    end
  end,
})

vim.keymap.set("n", "<leader>wl", function()
  Utils.sessions.select()
end, { desc = "Load Session" })

vim.keymap.set("n", "<leader>ws", function()
  Utils.sessions.new(true)
end, { desc = "Save Session" })

vim.keymap.set("n", "<leader>w<backspace>", function()
  Utils.sessions.restore()
end, { desc = "Restore Last Session" })

vim.keymap.set("n", "<leader>ww", function()
  local session = vim.v.this_session
  if session ~= "" then
    vim.notify("Current session: " .. vim.fs.basename(session), vim.log.levels.INFO)
  else
    vim.notify("No current session", vim.log.levels.WARN)
  end
end, { desc = "Show Current Session" })

vim.o.completeitemalign = "kind,abbr,menu"
vim.o.pumheight = 10
vim.o.autocompletedelay = 40

local function scroll_docs(key, direction)
  if vim.fn.pumvisible() == 0 then
    return key
  end

  local win = vim.fn.complete_info({ "selected" }).preview_winid
  if win and win > 0 then
    vim.schedule(function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_call(win, function()
          vim.cmd.normal({ "4" .. vim.keycode(direction), bang = true })
        end)
      end
    end)
  end
  return ""
end

vim.api.nvim_create_autocmd("InsertEnter", {
  callback = function(args)
    local buf = args.buf
    if vim.bo[buf].buftype ~= "" or vim.b[buf].native_completion_set then
      return
    end

    vim.bo[buf].complete = "o,.,w,b"
    vim.bo[buf].autocomplete = true
    local function map(key, callback)
      vim.keymap.set("i", key, callback, { buffer = buf, expr = true })
    end

    map("<C-n>", function()
      return vim.fn.pumvisible() == 1 and "<Down>" or "<C-n>"
    end)
    map("<C-p>", function()
      return vim.fn.pumvisible() == 1 and "<Up>" or "<C-p>"
    end)
    map("<C-Space>", function()
      if vim.bo[buf].omnifunc == "" then
        return "<C-n>"
      end
      return "<C-x><C-o>"
    end)
    map("<C-u>", function()
      return scroll_docs("<C-u>", "<C-y>")
    end)
    map("<C-d>", function()
      return scroll_docs("<C-d>", "<C-e>")
    end)
    vim.b[buf].native_completion_set = true
  end,
})

vim.api.nvim_create_autocmd("InsertCharPre", {
  callback = function(args)
    if vim.v.char ~= "(" and vim.v.char ~= "," then
      return
    end
    if #vim.lsp.get_clients({ bufnr = args.buf, method = "textDocument/signatureHelp" }) == 0 then
      return
    end
    vim.schedule(function()
      if vim.api.nvim_get_current_buf() == args.buf and vim.fn.mode() == "i" then
        vim.lsp.buf.signature_help({ silent = true, focusable = false })
      end
    end)
  end,
})

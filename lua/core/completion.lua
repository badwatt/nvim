vim.o.completeitemalign = "kind,abbr,menu"
vim.o.pumheight = 10
vim.o.pumborder = "rounded"
vim.o.autocompletedelay = 40

local kind_groups = {
  Function = "Function",
  Method = "Function",
  Constructor = "Function",
  Field = "Identifier",
  Property = "Identifier",
  Variable = "Identifier",
  Reference = "Identifier",
  Class = "Type",
  Struct = "Type",
  Interface = "Type",
  Enum = "Type",
  EnumMember = "Constant",
  TypeParameter = "Type",
  Module = "Include",
  Namespace = "Include",
  Constant = "Constant",
  Value = "Number",
  Unit = "Number",
  Boolean = "Boolean",
  Number = "Number",
  Keyword = "Keyword",
  Operator = "Operator",
  Snippet = "Special",
  Color = "Special",
  Event = "Special",
  File = "Directory",
  Folder = "Directory",
  Text = "Comment",
}

local function setup_highlights()
  local function link(from, to)
    vim.api.nvim_set_hl(0, from, { link = to })
  end

  link("PmenuBorder", "FloatBorder")
  link("PmenuKind", "Comment")
  link("PmenuExtra", "Comment")
  link("PmenuExtraSel", "Comment")
  vim.api.nvim_set_hl(0, "PmenuMatch", { bold = true })
  vim.api.nvim_set_hl(0, "PmenuMatchSel", { bold = true })

  local selection = Utils.color({ "CursorLine", "Visual" }, "bg")
  vim.api.nvim_set_hl(0, "PmenuSel", selection and { bg = selection, bold = true } or { bold = true })

  for kind, group in pairs(kind_groups) do
    link("CompletionKind" .. kind, group)
  end
end

setup_highlights()
vim.api.nvim_create_autocmd("ColorScheme", { callback = setup_highlights })

local function style_preview()
  local win = vim.fn.complete_info().preview_winid
  if not win or win <= 0 or not vim.api.nvim_win_is_valid(win) then
    return
  end

  local ok, config = pcall(vim.api.nvim_win_get_config, win)
  if not ok or config.relative == "" or config.external then
    return
  end

  local border = string.gsub(vim.o.winborder ~= "" and vim.o.winborder or "rounded", ",.*", "")
  pcall(vim.api.nvim_win_set_config, win, { border = border })
end

vim.api.nvim_create_autocmd("CompleteChanged", {
  callback = function()
    vim.schedule(style_preview)
  end,
})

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

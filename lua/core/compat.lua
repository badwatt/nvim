-- FIX: Neovim 0.14 deprecates the vim.uri_* aliases; plugins still capture
-- those names at load time, so alias all of them to vim.uri.*.
vim.uri_decode = vim.uri.decode
vim.uri_encode = vim.uri.encode
vim.uri_from_bufnr = vim.uri.from_buf
vim.uri_from_fname = vim.uri.from_fname
vim.uri_to_bufnr = vim.uri.to_buf
vim.uri_to_fname = vim.uri.to_fname

-- FIX: Neovim 0.14 deprecates vim.treesitter.get_captures_at_pos();
-- plugins still call it, so forward to the non-deprecated position query.
vim.treesitter.get_captures_at_pos = function(buf, row, col)
  return vim.treesitter.get_captures(buf, { row, col })
end

-- FIX: Neovim 0.14 deprecates the vim.F helpers still used by some plugins.
vim.F.if_nil = vim.nonnil
vim.F.npcall = vim.npcall
vim.F.ok_or_nil = function(status, ...)
  if not status then
    return
  end
  return ...
end
vim.F.nil_wrap = function(fn)
  return function(...)
    return vim.npcall(fn, ...)
  end
end

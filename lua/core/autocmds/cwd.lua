vim.api.nvim_create_autocmd({ "BufNewFile", "BufReadPost" }, {
  desc = "Set buffer-local working directory",
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" then
      return
    end

    local path = vim.api.nvim_buf_get_name(args.buf)
    if path == "" then
      return
    end

    local dir = vim.fs.root(args.buf, { ".git" })
    if not dir then
      dir = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
    end

    if dir and vim.fn.isdirectory(dir) == 1 then
      vim.fn.chdir(dir, "buffer")
    end
  end,
})

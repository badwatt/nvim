return {
  ---@param on_done? fun(ok: boolean, binary_path?: string)
  ensure_quadlet_lsp_binary = function(on_done)
    local function done(ok, path)
      if on_done then
        on_done(ok, path)
      end
    end

    if vim.fn.executable("quadlet-lsp") == 1 then
      return done(true, "quadlet-lsp")
    end

    local target_dir = Flags.mason and (vim.fn.stdpath("data") .. "/mason/bin") or vim.fn.expand("~/.local/bin")
    local binary_path = target_dir .. "/quadlet-lsp"

    if vim.fn.executable(binary_path) == 1 then
      return done(true, binary_path)
    end

    vim.fn.mkdir(target_dir, "p")

    local function fail(reason)
      vim.notify("Failed to download and setup quadlet-lsp binary: " .. tostring(reason), vim.log.levels.ERROR)
      done(false)
    end

    if vim.fn.executable("tar") ~= 1 then
      return fail("tar is not available")
    end

    if vim.fn.executable("curl") ~= 1 then
      return fail("curl is not available")
    end

    local function install(tarball_path)
      local tmpdir = vim.fn.tempname()
      vim.fn.mkdir(tmpdir, "p")

      local function cleanup()
        vim.fs.rm(tmpdir, { recursive = true })
        pcall(vim.uv.fs_unlink, tarball_path)
      end

      local extracted = vim.system({ "tar", "-xzf", tarball_path, "-C", tmpdir }):wait()
      if extracted.code ~= 0 then
        cleanup()
        return fail(extracted.stderr)
      end

      local source = vim.fs.find("quadlet-lsp", { path = tmpdir, type = "file", limit = 1 })[1]
      if not source then
        cleanup()
        return fail("quadlet-lsp not found in archive")
      end

      local copied = vim.uv.fs_copyfile(source, binary_path)
      cleanup()

      if not copied then
        return fail("could not copy binary to " .. target_dir)
      end

      vim.uv.fs_chmod(binary_path, tonumber("755", 8))

      if vim.fn.executable(binary_path) ~= 1 then
        return fail("installed binary is not executable")
      end

      done(true, binary_path)
    end

    local function download(url)
      local tarball_path = vim.fn.tempname() .. ".tar.gz"

      vim.net.request(url, { outpath = tarball_path }, function(err, res)
        if err or not res or res.status ~= 200 then
          return fail(err or ("HTTP " .. tostring(res and res.status)))
        end

        install(tarball_path)
      end)
    end

    vim.net.request("https://api.github.com/repos/onlyati/quadlet-lsp/releases/latest", {
      headers = {
        Accept = "application/vnd.github+json",
        ["User-Agent"] = "nvim-quadlet-installer",
      },
    }, function(err, res)
      if err or not res or res.status ~= 200 then
        return fail(err or ("HTTP " .. tostring(res and res.status)))
      end

      local ok, release = pcall(vim.json.decode, res.body)
      if not ok or type(release) ~= "table" then
        return fail("invalid release JSON")
      end

      local url
      for _, asset in ipairs(release.assets or {}) do
        local candidate = asset.browser_download_url
        if candidate and candidate:match("linux.*tar%.gz$") then
          url = candidate
          break
        end
      end

      if not url then
        return fail("no linux tarball asset in release")
      end

      download(url)
    end)
  end,
}

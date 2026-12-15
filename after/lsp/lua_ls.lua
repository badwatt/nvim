---@type vim.lsp.Config
return {
  before_init = function(_, config)
    if config.root_dir ~= vim.fn.stdpath("config") then
      return
    end

    local library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" }
    local snacks = vim.api.nvim_get_runtime_file("lua/snacks/init.lua", false)[1]
    if snacks then
      table.insert(library, vim.fn.fnamemodify(snacks, ":h:h:h"))
    end

    config.settings.Lua.runtime = {
      version = "LuaJIT",
      path = { "lua/?.lua", "lua/?/init.lua" },
      pathStrict = true,
    }
    config.settings.Lua.workspace = {
      checkThirdParty = false,
      library = library,
    }
  end,
  settings = {
    Lua = {
      telemetry = {
        enable = false,
      },
    },
  },
}

Pack.add({ "https://github.com/onlyati/quadlet-lsp.nvim" })

local quadlet_lsp = require("quadlet-lsp")
local utils = require("plugins.quadlet.utils")

utils.ensure_quadlet_lsp_binary(function(ok, binary_path)
  if not ok or not binary_path then
    return
  end

  quadlet_lsp.setup({ cmd = binary_path })
end)

local plugins = {}

if Flags.agent then
  table.insert(plugins, require("plugins.ai." .. Flags.agent))
end

return plugins

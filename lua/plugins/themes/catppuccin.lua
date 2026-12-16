-- Matches https://github.com/catppuccin/nvim configured with flavour "mocha",
-- transparent_background, transparent floats and native LSP underlines.
vim.cmd.colorscheme("catppuccin")

vim.g.lualine = "horizon"

local function palette()
  local function fg(group)
    return Utils.color(group)
  end

  local function bg(group)
    return Utils.color(group, "bg")
  end

  return {
    crust = bg("TabLine"),
    text = fg("ModeMsg"),
    surface0 = bg("PmenuSbar"),
    surface1 = fg("LineNr"),
    overlay0 = fg("NonText"),
    overlay2 = fg("Comment"),
    blue = fg("Function"),
    green = fg("String"),
    teal = fg("Character"),
    sky = fg("Operator"),
    yellow = fg("StorageClass"),
    red = fg("Error"),
    lavender = fg("CursorLineNr"),
    surface2 = "#585b70",
  }
end

local function apply()
  if vim.g.colors_name ~= "catppuccin" or vim.o.background ~= "dark" then
    return
  end

  local c = palette()

  local groups = {
    Normal = { fg = c.text, bg = "NONE" },
    NormalNC = { fg = c.text, bg = "NONE" },
    StatusLine = { fg = c.text, bg = "NONE" },
    StatusLineNC = { fg = c.surface1, bg = "NONE" },
    TabLineFill = { bg = "NONE" },
    Folded = { fg = c.blue, bg = "NONE" },
    WinSeparator = { fg = c.surface1 },

    NormalFloat = { fg = c.text, bg = "NONE" },
    FloatBorder = { fg = c.surface2, bg = "NONE" },
    FloatTitle = { fg = c.crust, bg = c.lavender },
    FloatShadow = { bg = "NONE", blend = 80 },
    FloatShadowThrough = { bg = "NONE", blend = 100 },

    Pmenu = { fg = c.overlay2, bg = "NONE" },
    PmenuBorder = { fg = c.blue, bg = "NONE" },
    PmenuSel = { bg = c.surface0, bold = true },
    PmenuMatch = { fg = c.text, bold = true },
    PmenuMatchSel = { bold = true },
    PmenuSbar = { bg = c.surface0 },
    PmenuThumb = { bg = c.overlay0 },
    PmenuKind = { fg = c.blue, bg = "NONE" },
    PmenuKindSel = { fg = c.blue, bg = c.surface0, bold = true },
    PmenuExtra = { fg = c.overlay0 },
    PmenuExtraSel = { fg = c.overlay0, bg = c.surface0, bold = true },
    PreInsert = { fg = c.overlay2 },
    ComplMatchIns = { link = "PreInsert" },

    SnacksIndentScope = { fg = c.teal },
  }

  for name, spec in pairs(groups) do
    vim.api.nvim_set_hl(0, name, spec)
  end

  local diagnostics = { Error = c.red, Warn = c.yellow, Info = c.sky, Hint = c.teal, Ok = c.green }
  for level, color in pairs(diagnostics) do
    vim.api.nvim_set_hl(0, "Diagnostic" .. level, { fg = color })
    vim.api.nvim_set_hl(0, "DiagnosticUnderline" .. level, { sp = color, undercurl = true })
  end
end

apply()
vim.api.nvim_create_autocmd("ColorScheme", { callback = apply })

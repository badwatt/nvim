-- Matches the look of https://github.com/catppuccin/nvim configured with
-- flavour "mocha", transparent_background, transparent floats and native LSP underlines.
vim.cmd.colorscheme("catppuccin")

vim.g.lualine = "horizon"

local palette = {
  base = "#1e1e2e",
  crust = "#11111b",
  text = "#cdd6f4",
  surface0 = "#313244",
  surface1 = "#45475a",
  surface2 = "#585b70",
  overlay0 = "#6c7086",
  overlay2 = "#9399b2",
  blue = "#89b4fa",
  green = "#a6e3a1",
  teal = "#94e2d5",
  sky = "#89dceb",
  yellow = "#f9e2af",
  red = "#f38ba8",
  lavender = "#b4befe",
}

local function apply()
  if vim.g.colors_name ~= "catppuccin" or vim.o.background ~= "dark" then
    return
  end

  local function hl(name, spec)
    vim.api.nvim_set_hl(0, name, spec)
  end

  hl("Normal", { fg = palette.text, bg = "NONE" })
  hl("NormalNC", { fg = palette.text, bg = "NONE" })
  hl("StatusLine", { fg = palette.text, bg = "NONE" })
  hl("StatusLineNC", { fg = palette.surface1, bg = "NONE" })
  hl("TabLineFill", { bg = "NONE" })
  hl("Folded", { fg = palette.blue, bg = "NONE" })
  hl("VertSplit", { fg = palette.surface1 })
  hl("WinSeparator", { fg = palette.surface1 })

  hl("NormalFloat", { fg = palette.text, bg = "NONE" })
  hl("FloatBorder", { fg = palette.surface2, bg = "NONE" })
  hl("FloatTitle", { fg = palette.crust, bg = palette.lavender })
  hl("FloatShadow", { bg = "NONE", blend = 80 })
  hl("FloatShadowThrough", { bg = "NONE", blend = 100 })

  hl("Pmenu", { fg = palette.overlay2, bg = "NONE" })
  hl("PmenuBorder", { fg = palette.blue, bg = "NONE" })
  hl("PmenuSel", { bg = palette.surface0, bold = true })
  hl("PmenuMatch", { fg = palette.text, bold = true })
  hl("PmenuMatchSel", { bold = true })
  hl("PmenuSbar", { bg = palette.surface0 })
  hl("PmenuThumb", { bg = palette.overlay0 })
  hl("PmenuKind", { fg = palette.blue, bg = "NONE" })
  hl("PmenuKindSel", { fg = palette.blue, bg = palette.surface0, bold = true })
  hl("PmenuExtra", { fg = palette.overlay0 })
  hl("PmenuExtraSel", { fg = palette.overlay0, bg = palette.surface0, bold = true })
  hl("PreInsert", { fg = palette.overlay2 })
  hl("ComplMatchIns", { link = "PreInsert" })

  hl("DiagnosticError", { fg = palette.red })
  hl("DiagnosticWarn", { fg = palette.yellow })
  hl("DiagnosticInfo", { fg = palette.sky })
  hl("DiagnosticHint", { fg = palette.teal })
  hl("DiagnosticOk", { fg = palette.green })
  hl("DiagnosticUnderlineError", { sp = palette.red, undercurl = true })
  hl("DiagnosticUnderlineWarn", { sp = palette.yellow, undercurl = true })
  hl("DiagnosticUnderlineInfo", { sp = palette.sky, undercurl = true })
  hl("DiagnosticUnderlineHint", { sp = palette.teal, undercurl = true })
  hl("DiagnosticUnderlineOk", { sp = palette.green, undercurl = true })

  hl("SnacksIndentScope", { fg = palette.teal })
end

apply()
vim.api.nvim_create_autocmd("ColorScheme", { callback = apply })

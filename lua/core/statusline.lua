-- Own statusline. Colours come straight from the active colorscheme.
vim.o.showmode = false
vim.o.statusline = "%{%v:lua.Statusline.get()%}"

local M = {}
_G.Statusline = M

local group = vim.api.nvim_create_augroup("Statusline", { clear = true })

local icons = Utils.icons
local section_separator = icons.lualine.separator.section.left
local BAR_WIDTH = 10

local disabled = {}
for _, filetype in ipairs({
  "grug-far",
  "lazygit",
  "mason",
  "minifiles",
  "snacks_dashboard",
  "snacks_picker_input",
  "snacks_terminal",
  "yazi",
}) do
  disabled[filetype] = true
end

local MODES = {
  Normal = "blue",
  Insert = "green",
  Visual = "mauve",
  Replace = "red",
  Command = "peach",
  Terminal = "green",
}

-----------------------------
-- HELPERS
-----------------------------
local modules = {}

---@param name string
---@return table?
local function module(name)
  local cached = modules[name]
  if cached ~= nil then
    return cached or nil
  end

  local ok, mod = pcall(require, name)
  modules[name] = ok and mod or false
  return modules[name] or nil
end

local function escape(text)
  return (text:gsub("%%", "%%%%"))
end

---@param group_ string
---@param text string
local function sect(group_, text)
  return "%#" .. group_ .. "#" .. text
end

-----------------------------
-- THEME COLOURS
-----------------------------
---@param names string[]
---@param prop string
---@return string?
local function theme_hex(names, prop)
  for _, name in ipairs(names) do
    local ok, color = pcall(vim.api.nvim_get_hl, 0, { name = name, link = false })
    if ok and color and color[prop] then
      return string.format("#%06x", color[prop])
    end
  end
end

local function setup_highlights()
  local dark = vim.o.background == "dark"

  --- Palette roles taken from the catppuccin lualine theme.
  local c = {
    text = theme_hex({ "Normal" }, "fg") or (dark and "#cdd6f4" or "#4c4f69"),
    base = theme_hex({ "ColorColumn", "TabLine", "Pmenu" }, "bg") or (dark and "#181825" or "#e6e9ef"),
    surface0 = theme_hex({ "PmenuSbar", "PmenuSel", "Visual" }, "bg") or (dark and "#313244" or "#ccd0da"),
    overlay0 = theme_hex({ "NonText", "Comment" }, "fg") or (dark and "#6c7086" or "#9ca0b0"),
    blue = theme_hex({ "Function", "Directory" }, "fg") or "#89b4fa",
    green = theme_hex({ "String", "Added" }, "fg") or "#a6e3a1",
    mauve = theme_hex({ "Keyword", "Statement" }, "fg") or "#cba6f7",
    peach = theme_hex({ "Constant" }, "fg") or "#fab387",
    red = theme_hex({ "ErrorMsg", "DiagnosticError" }, "fg") or "#f38ba8",
    sky = theme_hex({ "Operator" }, "fg") or "#89dceb",
    teal = theme_hex({ "Character" }, "fg") or "#94e2d5",
    yellow = theme_hex({ "StorageClass", "DiagnosticWarn" }, "fg") or "#f9e2af",
  }

  -- Catppuccin ships a transparent bar; opaque colorschemes keep their own background.
  local background = theme_hex({ "Normal" }, "bg") or "NONE"

  local function set(name, spec)
    vim.api.nvim_set_hl(0, name, spec)
  end

  set("StatusLine", { fg = c.text, bg = background })
  set("StatusLineNC", { fg = c.overlay0, bg = background })

  -- a: mode colour. b: surface0 tinted with the mode colour. c/x/y/z: bar background.
  for name, color in pairs(MODES) do
    set("SlMode" .. name, { fg = c.base, bg = c[color], bold = true })
    set("SlSep" .. name, { fg = c[color], bg = c.surface0 })
    set("SlSepM" .. name, { fg = c[color], bg = background })
    set("SlB" .. name, { fg = c[color], bg = c.surface0 })
  end

  set("SlSepBC", { fg = c.surface0, bg = background })
  set("SlC", { fg = c.text, bg = background })
  set("SlX", { fg = c.text, bg = background })
  set("SlY", { fg = c.text, bg = background })
  set("SlZ", { fg = c.text, bg = background })

  set("SlFile", { fg = c.text, bg = background, bold = true })
  set("SlFileModified", { fg = c.text, bg = background, bold = true, italic = true })
  set("SlMacro", { fg = c.red, bg = background, bold = true })
  set("SlAgent", { fg = c.mauve, bg = background })
  set("SlAgentBusy", { fg = c.yellow, bg = background })
  set("SlAgentError", { fg = c.red, bg = background })
  set("SlArrow", { fg = c.peach, bg = background, bold = true })
  set("SlBarFill", { fg = c.blue, bg = background })
  set("SlBarEmpty", { fg = c.overlay0, bg = background })

  set("SlError", { fg = c.red, bg = background })
  set("SlWarn", { fg = c.yellow, bg = background })
  set("SlInfo", { fg = c.sky, bg = background })
  set("SlHint", { fg = c.teal, bg = background })

  set("SlAdded", { fg = c.green, bg = background })
  set("SlChanged", { fg = c.sky, bg = background })
  set("SlRemoved", { fg = c.red, bg = background })
end

-----------------------------
-- CACHED STATE
-----------------------------
local file, directory, problems = "", "", ""
local file_buf, problems_buf = -1, -1

local function refresh_file()
  local buf = vim.api.nvim_get_current_buf()
  local name = vim.api.nvim_buf_get_name(buf)

  file_buf = buf
  file = name == "" and "[No Name]" or escape(vim.fn.fnamemodify(name, ":t"))
  directory = name == "" and "" or escape(vim.fn.fnamemodify(name, ":~:h"))
end

local function refresh_problems()
  local buf = vim.api.nvim_get_current_buf()
  local counts = vim.diagnostic.count(buf)
  local levels = { { "error", "SlError" }, { "warn", "SlWarn" }, { "info", "SlInfo" }, { "hint", "SlHint" } }
  local out = {}

  problems_buf = buf
  for i, level in ipairs(levels) do
    local count = counts[i]
    if count and count > 0 then
      out[#out + 1] = sect(level[2], icons.diagnostics[level[1]] .. " " .. count)
    end
  end
  problems = table.concat(out, " ")
end

vim.api.nvim_create_autocmd({ "BufEnter", "BufFilePost", "BufWritePost" }, { group = group, callback = refresh_file })
vim.api.nvim_create_autocmd("DiagnosticChanged", { group = group, callback = refresh_problems })

-----------------------------
-- GIT BRANCH (cached)
-----------------------------
local branches = {}
local BRANCH_TTL = 60
local cwd = vim.fn.getcwd()

local function branch()
  local entry = branches[cwd]
  if entry and (entry.pending or os.time() - entry.at < BRANCH_TTL) then
    return entry.name
  end

  local dir = cwd
  branches[dir] = { name = "", pending = true }
  vim.system({ "git", "rev-parse", "--abbrev-ref", "HEAD" }, { cwd = dir, text = true }, function(out)
    local name = out.code == 0 and vim.trim(out.stdout or "") or ""
    branches[dir] = { name = name == "HEAD" and "" or name, at = os.time() }
    vim.schedule(function()
      vim.cmd.redrawstatus()
    end)
  end)

  return ""
end

-- The directory is buffer-local (`:lcd` from core/autocmds/cwd.lua), so it has to
-- follow the buffer, not just DirChanged.
vim.api.nvim_create_autocmd({ "BufEnter", "BufReadPost", "BufWinEnter", "DirChanged" }, {
  group = group,
  callback = function()
    cwd = vim.fn.getcwd()
  end,
})

vim.api.nvim_create_autocmd({ "BufWritePost", "FocusGained" }, {
  group = group,
  callback = function()
    branches = {}
  end,
})

-----------------------------
-- COMPONENTS
-----------------------------
local filetype_cache = {}

---@param filetype string
---@return string, string?
local function filetype_icon(filetype)
  local cached = filetype_cache[filetype]
  if cached then
    return cached[1], cached[2]
  end

  local icons_mod = module("mini.icons")
  if not icons_mod then
    return "", nil
  end

  local icon, highlight = icons_mod.get("filetype", filetype)
  filetype_cache[filetype] = { icon, highlight }
  return icon, highlight
end

local function progress_bar(percent)
  local filled = math.floor(percent * BAR_WIDTH / 100 + 0.5)
  return sect("SlBarFill", string.rep("█", filled)) .. sect("SlBarEmpty", string.rep("░", BAR_WIDTH - filled))
end

local function diff_stats()
  local stats = vim.b.gitsigns_status_dict
  if not stats then
    return ""
  end

  local out = {}
  for _, item in ipairs({
    { "added", "SlAdded", "added" },
    { "changed", "SlChanged", "modified" },
    { "removed", "SlRemoved", "removed" },
  }) do
    local count = stats[item[1]]
    if count and count > 0 then
      out[#out + 1] = sect(item[2], icons.diff[item[3]] .. count)
    end
  end

  return table.concat(out, " ")
end

local function arrow_text()
  local statusline = module("arrow.statusline")
  if statusline and statusline.is_on_arrow_file() then
    return sect("SlArrow", statusline.text_for_statusline_with_icons())
  end
  return ""
end

local function sidekick_text()
  local status = module("sidekick.status")
  if not status then
    return ""
  end

  local current = status.get()
  if not current then
    return ""
  end

  local group = "SlAgent"
  if current.kind == "Error" then
    group = "SlAgentError"
  elseif current.busy then
    group = "SlAgentBusy"
  end

  return sect(group, icons.core.ai.copilot)
end

--- Every component returns its own text, including the padding it needs.
local components = {
  mode = function(ctx)
    return sect("SlMode" .. ctx.mode_name, " " .. icons.lualine.logo.vim .. " " .. ctx.mode_label .. " ")
  end,

  git = function(ctx)
    if ctx.git == "" then
      return ""
    end
    return sect("SlB" .. ctx.mode_name, " " .. icons.lualine.git.commit .. escape(ctx.git) .. " ")
  end,

  diagnostics = function()
    return problems == "" and "" or (sect("SlC", " ") .. problems .. sect("SlC", " "))
  end,

  path = function()
    return directory == "" and ""
      or sect("SlC", " " .. directory .. " " .. icons.core.arrows.double.right .. " ")
  end,

  file = function()
    return sect(vim.bo.modified and "SlFileModified" or "SlFile", file .. " ")
  end,

  sidekick = function()
    local text = sidekick_text()
    return text == "" and "" or (text .. " ")
  end,

  diff = function()
    local text = diff_stats()
    return text == "" and "" or (sect("SlX", " ") .. text .. " ")
  end,

  filetype = function()
    local filetype = vim.bo.filetype
    if filetype == "" then
      return ""
    end

    local icon, highlight = filetype_icon(filetype)
    if icon == "" then
      return sect("SlX", " " .. filetype)
    end
    return sect("SlX", " ") .. sect(highlight or "SlX", icon .. " ") .. sect("SlX", filetype)
  end,

  encoding = function()
    return sect("SlX", " " .. (vim.o.fileencoding == "" and "utf-8" or vim.o.fileencoding):upper())
  end,

  macro = function()
    local recording = vim.fn.reg_recording()
    if recording == "" then
      return ""
    end
    return sect("SlMacro", " " .. icons.lualine.recording .. "@" .. recording)
  end,

  arrow = function()
    local text = arrow_text()
    return text == "" and "" or (" " .. text)
  end,

  position = function()
    local cursor = vim.api.nvim_win_get_cursor(0)
    local line = cursor[1]
    local percent = math.floor(line / math.max(vim.api.nvim_buf_line_count(0), 1) * 100)
    return sect("SlY", "") .. " " .. progress_bar(percent) .. " " .. line .. ":" .. (cursor[2] + 1) .. " "
  end,

  clock = function()
    return sect("SlZ", "  " .. icons.lualine.clock .. M.clock() .. " ")
  end,
}

--- Visual section of the components that need a powerline transition.
--- Everything not listed here belongs to the `c` band.
local bands = { mode = "a", git = "b" }

-----------------------------
-- LAYOUT
-----------------------------
-- Reorder or move any component between the two lists. Sections `a` and `b`
-- (mode and git) get a powerline transition into `c`, the rest share its colour.
local layout = {
  left = { "mode", "git", "diagnostics", "path", "file" },
  right = { "sidekick", "diff", "filetype", "encoding", "macro", "arrow", "position", "clock" },
}

local TRANSITIONS = {
  ab = function(ctx)
    return "SlSep" .. ctx.mode_name
  end,
  bc = function()
    return "SlSepBC"
  end,
  ac = function(ctx)
    return "SlSepM" .. ctx.mode_name
  end,
}

local function render_side(names, ctx)
  local out, band = {}, nil

  for _, name in ipairs(names) do
    local text = components[name](ctx)

    if text ~= "" then
      local next_band = bands[name] or "c"
      if band and band ~= next_band then
        local transition = TRANSITIONS[band .. next_band]
        if transition then
          out[#out + 1] = sect(transition(ctx), section_separator)
        end
      end

      band = next_band
      out[#out + 1] = text
    end
  end

  return table.concat(out)
end

local function mode()
  local m = vim.api.nvim_get_mode().mode

  if m:find("^i") then
    return "Insert", "INSERT"
  elseif m:find("^R") then
    return "Replace", "REPLACE"
  elseif m:find("^[vV\22sS]") then
    return "Visual", "VISUAL"
  elseif m == "c" then
    return "Command", "COMMAND"
  elseif m:find("^t") then
    return "Terminal", "TERMINAL"
  end

  return "Normal", "NORMAL"
end

function M.clock()
  return os.date("%H:%M")
end

local function render()
  local buf = vim.api.nvim_get_current_buf()
  if disabled[vim.bo[buf].filetype] then
    return sect("StatusLine", "%=")
  end

  if file_buf ~= buf then
    refresh_file()
  end
  if problems_buf ~= buf then
    refresh_problems()
  end

  local mode_name, mode_label = mode()
  local ctx = { mode_name = mode_name, mode_label = mode_label, git = branch() }

  return sect("StatusLine", "") .. render_side(layout.left, ctx) .. "%=" .. render_side(layout.right, ctx)
end

function M.get()
  -- An exception here would print an error on every redraw.
  local ok, line = pcall(render)
  if ok then
    return line
  end

  vim.notify_once("Statusline: " .. tostring(line), vim.log.levels.ERROR)
  return sect("StatusLine", "%=")
end

setup_highlights()
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = setup_highlights })

-- The bar is evaluated mid-keypress, so the mode is still the previous one.
-- Refresh once Neovim has committed the new mode.
vim.api.nvim_create_autocmd("ModeChanged", {
  group = group,
  callback = function()
    vim.cmd.redrawstatus()
  end,
})

-- The clock is part of the bar, so refresh it even while idle.
if _G.StatuslineClock then
  pcall(function()
    _G.StatuslineClock:stop()
  end)
end

_G.StatuslineClock = vim.uv.new_timer()
_G.StatuslineClock:start(60000, 60000, function()
  vim.schedule(function()
    vim.cmd.redrawstatus()
  end)
end)

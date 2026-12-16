_G.Utils = _G.Utils or {}
_G.Utils.sessions = _G.Utils.sessions or {}

local force = { read = false, write = true, delete = true }
local verbose = { read = false, write = true, delete = true }

-- Buffers that never end up in a session. `names` are plain substrings of the
-- buffer path; add filetypes to `filetypes`. Unmodified buffers are wiped, so a
-- session never captures them.
local excluded = {
  names = { "COMMIT_EDITMSG" },
  filetypes = { "gitcommit" },
}

---@param path string
---@return string
local function full_path(path)
  return vim.fs.normalize(vim.fn.resolve(vim.fn.fnamemodify(path, ":p")))
end

---@param path string
---@return boolean
local function is_readable_file(path)
  return vim.fn.isdirectory(path) ~= 1 and vim.fn.getfperm(path):sub(1, 1) == "r"
end

local directory = vim.fn.stdpath("data") .. "/sessions/"
local empty_message = "There are no detected sessions."

local function disabled()
  return vim.g.sessions_disable == true or vim.b.sessions_disable == true
end

---@param msg string
local function echo(msg)
  vim.api.nvim_echo({ { "(sessions) ", "WarningMsg" }, { msg } }, true, {})
end

---@param msg string
local function fail(msg)
  error("(sessions) " .. msg, 0)
end

---@param session_path string
---@return table
local function new_session(session_path)
  return {
    modify_time = vim.fn.getftime(session_path),
    name = vim.fn.fnamemodify(session_path, ":t"),
    path = full_path(session_path),
    type = "global",
  }
end

---@return table<string, table>
local function detect()
  local dir = full_path(directory)
  if vim.fn.isdirectory(dir) ~= 1 and not pcall(vim.fn.mkdir, dir, "p") then
    echo(("%s is not a directory path."):format(vim.inspect(dir)))
    return {}
  end

  local res = {}
  for name in vim.fs.dir(dir) do
    local file = dir .. "/" .. name
    if is_readable_file(file) then
      local session = new_session(file)
      res[session.name] = session
    end
  end

  return res
end

local detected = detect()

---@return table<string, table>
function Utils.sessions.detected()
  return detected
end

---@return string?
function Utils.sessions.get_latest()
  if not next(detected) then
    return
  end

  local latest_time, latest_name = -1, nil
  for name, data in pairs(detected) do
    if data.modify_time > latest_time then
      latest_time, latest_name = data.modify_time, name
    end
  end

  return latest_name
end

---@return boolean
function Utils.sessions.has_valid_buffers()
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    local buflisted = vim.bo[bufnr].buflisted
    local readonly = vim.bo[bufnr].readonly
    local bufname = vim.api.nvim_buf_get_name(bufnr)

    if buflisted and not readonly then
      if bufname ~= "" then
        return true
      end
      local line_count = vim.api.nvim_buf_line_count(bufnr)
      if line_count > 1 or (line_count == 1 and vim.api.nvim_buf_get_lines(bufnr, 0, 1, false)[1] ~= "") then
        return true
      end
    end
  end
  return false
end

---@return integer[]
local function unsaved_buffers()
  return vim.tbl_filter(function(buf)
    return vim.bo[buf].modified and vim.bo[buf].buflisted
  end, vim.api.nvim_list_bufs())
end

---@param session_name? string
---@return string
local function name_to_path(session_name)
  if session_name == nil then
    local current = vim.fs.normalize(vim.v.this_session)
    if current == "" then
      fail("There is no active session. Supply non-nil session name.")
    end
    return current
  end

  session_name = tostring(session_name)
  if session_name == "" then
    fail("Supply non-empty session name.")
  end

  return full_path(directory .. "/" .. session_name)
end

---@param buf integer
---@return boolean
local function is_excluded(buf)
  if vim.tbl_contains(excluded.filetypes, vim.bo[buf].filetype) then
    return true
  end

  local name = vim.api.nvim_buf_get_name(buf)
  for _, pattern in ipairs(excluded.names) do
    if name ~= "" and name:find(pattern, 1, true) then
      return true
    end
  end

  return false
end

local function drop_excluded_buffers()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if is_excluded(buf) and not vim.bo[buf].modified then
      pcall(vim.cmd, "silent! bwipeout! " .. buf)
    end
  end

  for _, arg in ipairs(vim.fn.argv()) do
    for _, pattern in ipairs(excluded.names) do
      if arg:find(pattern, 1, true) then
        pcall(vim.cmd, "silent! argdelete " .. vim.fn.fnameescape(arg))
        break
      end
    end
  end
end

---@param session_name? string
---@param opts? { force?: boolean, verbose?: boolean }
function Utils.sessions.write(session_name, opts)
  if disabled() then
    return
  end
  opts = vim.tbl_deep_extend("force", { force = force.write, verbose = verbose.write }, opts or {})

  local session_path = name_to_path(session_name)

  if not opts.force and is_readable_file(session_path) then
    fail("Can't write to existing session when `opts.force` is not `true`.")
  end

  local data = new_session(session_path)

  -- edgy would be captured by :mksession, close it first
  local edgy = Utils.require_safe("edgy")
  if edgy then
    edgy.close()
  end

  drop_excluded_buffers()

  vim.cmd(("mksession%s %s"):format(opts.force and "!" or "", vim.fn.fnameescape(session_path)))
  if not is_readable_file(session_path) then
    fail(("Could not write the session to %s."):format(session_path))
  end

  data.modify_time = vim.fn.getftime(session_path)
  detected[data.name] = data
  vim.v.this_session = session_path

  if opts.verbose then
    echo(("Written session %s"):format(session_path))
  end
end

---@param session_name? string
---@param opts? { force?: boolean, verbose?: boolean }
function Utils.sessions.read(session_name, opts)
  if disabled() then
    return
  end
  detected = detect()
  if not next(detected) then
    return echo(empty_message)
  end
  opts = vim.tbl_deep_extend("force", { force = force.read, verbose = verbose.read }, opts or {})

  if session_name == nil then
    session_name = Utils.sessions.get_latest()
  end

  if not detected[session_name] then
    fail(("%s is not a name for detected session."):format(vim.inspect(session_name)))
  end

  local data = detected[session_name]

  if not opts.force then
    local unsaved = unsaved_buffers()
    if #unsaved > 0 then
      fail(("There are unsaved listed buffers: %s."):format(table.concat(unsaved, ", ")))
    end
  end

  -- Write current session to allow proper switching between sessions
  if vim.v.this_session ~= "" then
    Utils.sessions.write(nil, { force = true, verbose = false })
  end

  vim.cmd("silent! %bwipeout!")
  vim.cmd(("silent! source %s"):format(vim.fn.fnameescape(data.path)))
  vim.v.this_session = data.path

  if opts.verbose then
    echo(("Read session %s"):format(data.path))
  end

  detected = detect()
  local arrow = Utils.require_safe("arrow")
  if arrow then
    require("arrow.git").refresh_git_branch()
    require("arrow.persist").load_cache_file()
  end
end

---@param session_name? string
---@param opts? { force?: boolean, verbose?: boolean }
function Utils.sessions.delete(session_name, opts)
  if disabled() then
    return
  end
  opts = vim.tbl_deep_extend("force", { force = force.delete, verbose = verbose.delete }, opts or {})

  detected = detect()
  if not next(detected) then
    fail(empty_message)
  end

  local session_path = name_to_path(session_name)

  session_name = vim.fn.fnamemodify(session_path, ":t")
  if not detected[session_name] then
    fail(("%s is not a name for detected session."):format(vim.inspect(session_name)))
  end

  session_path = detected[session_name].path

  local current = vim.v.this_session ~= "" and full_path(vim.v.this_session) or ""
  local is_current = current ~= "" and session_path == current
  if not opts.force and is_current then
    fail("Can't delete current session when `opts.force` is not `true`.")
  end

  vim.fn.delete(session_path)
  detected[session_name] = nil
  if is_current then
    vim.v.this_session = ""
  end

  if opts.verbose then
    echo(("Deleted session %s"):format(session_path))
  end
end

function Utils.sessions.select()
  local items = {}

  for name, value in pairs(Utils.sessions.detected()) do
    table.insert(items, { text = name, modify_time = value.modify_time })
  end

  table.sort(items, function(a, b)
    return a.modify_time > b.modify_time
  end)

  Snacks.picker.pick({
    source = "sessions",
    items = items,
    format = "text",
    layout = {
      preset = "select",
      layout = { title = " Select a session: " },
    },
    on_change = function()
      if vim.bo.modifiable then
        vim.cmd.startinsert()
      end
    end,
    win = {
      input = {
        keys = {
          ["<c-c>"] = { "delete", mode = { "n", "i" } },
        },
      },
    },
    actions = {
      delete = function(picker, item)
        if item then
          Utils.sessions.delete(item.text, { verbose = false })
          vim.notify("Session deleted: " .. item.text, vim.log.levels.WARN)
          picker:close()
          vim.schedule(function()
            Utils.sessions.select()
          end)
        end
      end,
    },
    confirm = function(picker, item)
      if item then
        picker:close()
        vim.schedule(function()
          Utils.sessions.read(item.text, { verbose = false })
          vim.notify("Session read: " .. item.text, vim.log.levels.INFO)
        end)
      end
    end,
  })
end

---@param restore boolean
function Utils.sessions.new(restore)
  local session_name = vim.fn.input("Session name: ")

  if session_name == "" then
    return vim.notify("Session save canceled", vim.log.levels.ERROR)
  end

  Utils.sessions.write(session_name, { verbose = false })
  vim.notify("Session created: " .. session_name, vim.log.levels.INFO)

  if restore then
    Utils.sessions.read(session_name, { verbose = false })
    vim.notify("Session read: " .. session_name, vim.log.levels.INFO)
  end
end

function Utils.sessions.restore()
  local latest_session_name = Utils.sessions.get_latest()

  if latest_session_name ~= nil then
    Utils.sessions.read(latest_session_name)
    vim.notify("Session read: " .. latest_session_name, vim.log.levels.INFO)
  else
    vim.notify("No sessions found", vim.log.levels.ERROR)
  end
end

-- This module owns only this plugin's commands, without a runtime dependency.
local M, owned = {}, {}
local api = vim.api
local function snapshot(buffer)
  return buffer and api.nvim_buf_get_commands(buffer, {}) or api.nvim_get_commands({})
end

local function current(name, buffer)
  return snapshot(buffer)[name]
end

-- Share command-table snapshots within this synchronous batch only. Never cache
-- across calls: users and other plugins can replace commands between operations.
function M.create_many(commands, buffer)
  if buffer == 0 then
    buffer = api.nvim_get_current_buf()
  end
  if #commands == 0 then
    return {}
  end
  local scope = buffer or 0
  owned[scope] = owned[scope] or {}
  local before, seen = snapshot(buffer), {}
  for _, command in ipairs(commands) do
    local name = command[1]
    assert(not seen[name], 'Duplicate command in batch: ' .. name)
    seen[name] = true
    local previous, existing = owned[scope][name], before[name]
    assert(not existing or previous and vim.deep_equal(existing, previous), 'Command already exists: ' .. name)
  end
  local created = {}
  local ok, err = pcall(function()
    for _, command in ipairs(commands) do
      local name, callback, opts = command[1], command[2], command[3]
      opts = vim.tbl_extend('force', {}, opts or {}, { force = before[name] ~= nil })
      local action = callback
      if type(callback) == 'function' then
        action = function(args)
          return callback(args)
        end
      end
      if buffer then
        api.nvim_buf_create_user_command(buffer, name, action, opts)
      else
        api.nvim_create_user_command(name, action, opts)
      end
      created[#created + 1] = name
    end
  end)
  local after, cleanups = snapshot(buffer), {}
  for _, name in ipairs(created) do
    local installed = after[name]
    owned[scope][name] = installed
    cleanups[#cleanups + 1] = function()
      if buffer and not api.nvim_buf_is_valid(buffer) then
        return
      end
      if owned[scope] and owned[scope][name] == installed and vim.deep_equal(current(name, buffer), installed) then
        M.delete(name, buffer)
      end
    end
  end
  -- Retain ownership of successfully installed commands even if a later native
  -- registration fails, so they can still be safely replaced or removed.
  if not ok then
    error(err, 0)
  end
  return cleanups
end

function M.create(name, callback, opts, buffer)
  return M.create_many({ { name, callback, opts } }, buffer)[1]
end

function M.delete(name, buffer)
  if buffer == 0 then
    buffer = api.nvim_get_current_buf()
  end
  local scope = buffer or 0
  local installed = owned[scope] and owned[scope][name]
  if
    installed
    and (not buffer or api.nvim_buf_is_valid(buffer))
    and vim.deep_equal(current(name, buffer), installed)
  then
    if buffer then
      api.nvim_buf_del_user_command(buffer, name)
    else
      api.nvim_del_user_command(name)
    end
  end
  if owned[scope] then
    owned[scope][name] = nil
  end
end

api.nvim_create_autocmd('BufWipeout', {
  callback = function(event)
    owned[event.buf] = nil
  end,
})
return M

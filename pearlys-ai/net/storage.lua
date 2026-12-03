-- Persistent local session storage for Love2D.
-- Uses Love2D's save directory (works on Android / LÖVE).
local json = require("json")
local M = {}

local SESSION_FILE = "session.json"

function M.load()
  if not (love and love.filesystem) then
    return nil
  end

  local raw, readErr = love.filesystem.read(SESSION_FILE)
  if not raw or raw == "" then
    return nil
  end

  local ok, data = pcall(json.decode, raw)
  if not ok or type(data) ~= "table" then
    -- Ignore a damaged session file instead of crashing app startup.
    love.filesystem.remove(SESSION_FILE)
    return nil
  end

  return data
end

function M.save(session)
  if not (love and love.filesystem) then
    return nil, "Love2D filesystem API is unavailable"
  end
  if type(session) ~= "table" then
    return nil, "Session must be a table"
  end

  local ok, raw = pcall(json.encode, session)
  if not ok then
    return nil, "Could not encode session: " .. tostring(raw)
  end

  local written, err = love.filesystem.write(SESSION_FILE, raw)
  if not written then
    return nil, err or "Could not save session"
  end
  return true
end

function M.clear()
  if not (love and love.filesystem) then
    return nil, "Love2D filesystem API is unavailable"
  end
  if love.filesystem.getInfo(SESSION_FILE) then
    return love.filesystem.remove(SESSION_FILE)
  end
  return true
end

return M

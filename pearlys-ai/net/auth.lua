local Http = require("net.http")
local Storage = require("net.storage")
local M = { session = nil }

function M.load()
  M.session = Storage.load()
  return M.session
end
function M.token() return M.session and M.session.access_token or nil end
function M.userId() return M.session and M.session.user_id or nil end
function M.signedIn() return M.token() ~= nil end

local function setSession(data)
  if data and data.access_token then
    M.session = {
      access_token = data.access_token,
      refresh_token = data.refresh_token,
      user_id = data.user and data.user.id or (M.session and M.session.user_id),
      expires_at = os.time() + (tonumber(data.expires_in) or 3600),
      token_type = data.token_type or "bearer"
    }
    Storage.save(M.session)
  end
end

function M.signUp(email, password)
  local data, err = Http.request("POST", "/auth/v1/signup", nil, {email=email, password=password})
  if not data then return nil, err end
  setSession(data)
  return data
end
function M.signIn(email, password)
  local data, err = Http.request("POST", "/auth/v1/token?grant_type=password", nil, {email=email, password=password})
  if not data then return nil, err end
  if not data.access_token then return nil, "В ответе Auth нет access_token. Возможно, требуется подтверждение email." end
  setSession(data)
  return data
end
function M.refresh()
  if not M.session or not M.session.refresh_token then return nil, "Нет refresh token. Войдите снова." end
  local data, err = Http.request("POST", "/auth/v1/token?grant_type=refresh_token", nil, {refresh_token=M.session.refresh_token})
  if not data or not data.access_token then
    M.session = nil
    Storage.clear()
    return nil, err or "Сессия истекла. Войдите снова."
  end
  setSession(data)
  return true
end
function M.ensure()
  if not M.session then return nil, "Сначала войдите в аккаунт." end
  if os.time() < (tonumber(M.session.expires_at) or 0) - 60 then return true end
  return M.refresh()
end
function M.signOut()
  if M.session then Http.request("POST", "/auth/v1/logout", M.session.access_token, {}) end
  M.session = nil
  Storage.clear()
  return true
end
return M
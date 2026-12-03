local json = require("json")
local config = require("net.config")
local M = {}
local okHttps, https = pcall(require, "ssl.https")
local okLtn, ltn12 = pcall(require, "ltn12")
local okNative, nativeHttps = pcall(require, "https")
function M.available() return (okHttps and okLtn) or okNative end
function M.streamingAvailable() return okHttps and okLtn end
local function headers(token, extra)
  local h={apikey=config.publishable_key,Accept="application/json",["Content-Type"]="application/json"}
  if token and token~="" then h.Authorization="Bearer "..token end
  for k,v in pairs(extra or {}) do h[k]=v end
  return h
end
function M.request(method,path,token,body,extraHeaders)
  if not M.available() then return nil,"HTTPS недоступен. Нужен LuaSec + LuaSocket либо модуль https." end
  local h=headers(token,extraHeaders)
  local rawBody=body and json.encode(body) or nil
  if okNative then
    local status,response,responseHeaders=nativeHttps.request(config.url..path,{method=method,headers=h,data=rawBody})
    local code=tonumber(status)
    if not code or code<200 or code>=300 then return nil,"HTTP "..tostring(status)..": "..tostring(response or "") end
    if not response or response=="" then return {},nil,code,responseHeaders end
    local ok,parsed=pcall(json.decode,response)
    if not ok then return nil,"Некорректный JSON: "..tostring(parsed) end
    return parsed,nil,code,responseHeaders
  end
  local response={}
  local req={url=config.url..path,method=method,headers=h,sink=ltn12.sink.table(response)}
  if rawBody then req.source=ltn12.source.string(rawBody);req.headers["Content-Length"]=tostring(#rawBody) end
  local ok,code,responseHeaders,statusText=https.request(req)
  local raw=table.concat(response);code=tonumber(code)
  if not ok or not code or code<200 or code>=300 then
    local message=raw;local parsedOk,parsed=pcall(json.decode,raw)
    if parsedOk and type(parsed)=="table" then message=parsed.msg or parsed.message or parsed.error_description or parsed.error or raw end
    return nil,"HTTP "..tostring(code or statusText or "network error")..": "..tostring(message)
  end
  if raw=="" then return {},nil,code,responseHeaders end
  local parsedOk,parsed=pcall(json.decode,raw)
  if not parsedOk then return nil,"Некорректный JSON: "..tostring(parsed) end
  return parsed,nil,code,responseHeaders
end
function M.stream(path,token,body,onDelta,onDone,onError)
  if not M.streamingAvailable() then return nil,"Потоковый HTTPS недоступен: нужен LuaSec + LuaSocket." end
  local rawBody=json.encode(body)
  local h=headers(token,{Accept="text/event-stream",["Cache-Control"]="no-cache"})
  h["Content-Length"]=tostring(#rawBody)
  local buffer="";local streamError=nil
  local function parseLine(line)
    if not line:match("^data:%s*") then return end
    local raw=line:gsub("^data:%s*","")
    if raw=="[DONE]" then return end
    local ok,event=pcall(json.decode,raw)
    if not ok or type(event)~="table" then return end
    local delta=event.choices and event.choices[1] and event.choices[1].delta and event.choices[1].delta.content
    if type(delta)=="string" and onDelta then onDelta(delta) end
    if event.done and onDone then onDone(event.chat_id) end
    if event.error then streamError=tostring(event.error);if onError then onError(streamError) end end
  end
  local function sink(chunk,err)
    if chunk then
      buffer=buffer..chunk
      while true do
        local pos=buffer:find("\n",1,true);if not pos then break end
        local line=buffer:sub(1,pos-1):gsub("\r$","");buffer=buffer:sub(pos+1);parseLine(line)
      end
    end
    if err then return nil,err end
    return 1
  end
  local ok,code,responseHeaders,statusText=https.request({
    url=config.url..path,method="POST",headers=h,
    source=ltn12.source.string(rawBody),sink=sink
  })
  code=tonumber(code)
  if not ok or not code or code<200 or code>=300 then return nil,"HTTP "..tostring(code or statusText or "network error") end
  if buffer~="" then parseLine(buffer:gsub("\r$","")) end
  if streamError then return nil,streamError end
  return true,nil,code,responseHeaders
end
return M
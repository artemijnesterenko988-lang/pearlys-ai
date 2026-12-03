local Auth=require("net.auth")
local Api=require("net.api")
local Http=require("net.http")
local C=require("ui.common")
local T=require("ui.theme")
local Login=require("ui.login")
local Chats=require("ui.chats")
local Chat=require("ui.chat")
local Memory=require("ui.memory")
local Documents=require("ui.documents")
local Settings=require("ui.settings")

local S={
 screen="login",status="",email="",password="",focus="email",
 chats={},messages={},memories={},documents={},composer="",memoryDraft="",
 documentTitle="",documentContent="",model="claude-opus-5-5",temperature=0.7,
 systemPrompt="",codeMode=false,autoMemory=false,chatId=nil,chatTitle="Новый чат",
 chatScroll=0,busy=false
}
local function setStatus(v) S.status=tostring(v or "") end
local function loadProfile()
 local p,e=Api.getProfile();if not p then setStatus(e);return end
 S.model=p.preferences and p.preferences.model or "claude-opus-5-5"
 S.temperature=tonumber(p.preferences and p.preferences.temperature) or 0.7
 S.codeMode=not not (p.preferences and p.preferences.code_mode)
 S.autoMemory=not not (p.preferences and p.preferences.auto_memory)
 S.systemPrompt=p.system_prompt or ""
end
local function loadChats()
 local rows,e=Api.getChats();if not rows then setStatus(e);return end;S.chats=rows
end
local function loadMemories()
 local rows,e=Api.getMemories();if not rows then setStatus(e);return end;S.memories=rows
end
local function loadDocuments()
 local rows,e=Api.getDocuments();if not rows then setStatus(e);return end;S.documents=rows
end
local function openChat(id)
 local rows,e=Api.getMessages(id);if not rows then setStatus(e);return end
 S.chatId=id;S.messages=rows;S.chatTitle="Чат";S.chatScroll=0;S.screen="chat";S.focus="composer"
 for _,c in ipairs(S.chats) do if c.id==id then S.chatTitle=c.title or "Чат" end end
end
local function afterLogin()
 S.screen="chats";S.focus="none";loadProfile();loadChats()
end
local function doAuth(kind)
 if S.busy then return end
 local email=S.email:match("^%s*(.-)%s*$") or ""
 if not email:find("@",1,true) or #S.password<6 then setStatus("Проверь email и пароль (минимум 6 символов).");return end
 S.busy=true
 local data,e
 if kind=="signup" then data,e=Auth.signUp(email,S.password) else data,e=Auth.signIn(email,S.password) end
 S.busy=false
 if not data then setStatus(e);return end
 if Auth.signedIn() then afterLogin();setStatus("Вход выполнен.")
 else setStatus("Аккаунт создан. Подтверди email и затем войди.") end
end
local function renderStreamFrame()
 if love.graphics and love.graphics.present then
  pcall(function() love.draw();love.graphics.present() end)
 end
end
local function sendMessage()
 local text=(S.composer or ""):match("^%s*(.-)%s*$") or ""
 if text=="" or S.busy then return end
 if not Auth.signedIn() then S.screen="login";return end
 S.messages[#S.messages+1]={role="user",content=text}
 local assistant={role="assistant",content=""}
 S.messages[#S.messages+1]=assistant
 S.composer="";S.busy=true;setStatus("Pearlys думает…");renderStreamFrame()
 local settings={model=S.model,temperature=S.temperature,system_prompt=S.systemPrompt,code_mode=S.codeMode}
 local ok,e
 if Http.streamingAvailable() then
  ok,e=Api.sendMessageStream(S.chatId,text,settings,
   function(delta) assistant.content=assistant.content..delta;renderStreamFrame() end,
   function(chatId) if chatId then S.chatId=chatId end end,
   function(message) setStatus(message) end)
 else
  local result
  result,e=Api.sendMessage(S.chatId,text,settings)
  if result then S.chatId=result.chat_id;assistant.content=result.answer or "";ok=true end
 end
 S.busy=false
 if not ok then assistant.content="Ошибка запроса: "..tostring(e);setStatus(e)
 else if assistant.content=="" then assistant.content="Ответ не получен." end;setStatus("Готово") end
 loadChats()
end
local function newChat()
 local rows,e=Api.createChat("Новый чат")
 if not rows or not rows[1] then setStatus(e or "Не удалось создать чат");return end
 loadChats();openChat(rows[1].id)
end
local function saveSettings()
 local p={id=Auth.userId(),system_prompt=S.systemPrompt,preferences={model=S.model,temperature=S.temperature,code_mode=S.codeMode,auto_memory=S.autoMemory}}
 local result,e=Api.saveProfile(p);if not result then setStatus(e) else setStatus("Настройки сохранены.") end
end
local function addMemory()
 local text=(S.memoryDraft or ""):match("^%s*(.-)%s*$") or "";if text=="" then return end
 local result,e=Api.addMemory(text);if not result then setStatus(e);return end
 S.memoryDraft="";loadMemories();setStatus("Факт добавлен.")
end
local function addDocument()
 local title=(S.documentTitle or ""):match("^%s*(.-)%s*$") or "Документ"
 local content=(S.documentContent or ""):match("^%s*(.-)%s*$") or ""
 if content=="" then setStatus("Добавь текст документа.");return end
 S.busy=true;setStatus("Индексирую документ…");renderStreamFrame()
 local result,e=Api.addDocument(title,content);S.busy=false
 if not result then setStatus(e);return end
 S.documentTitle="";S.documentContent="";loadDocuments()
 setStatus("Документ добавлен. Фрагментов: "..tostring(result.chunks or "?"))
end
local function click(action)
 if not action then return end
 if action=="signin" or action=="signup" then doAuth(action)
 elseif action=="new_chat" then newChat()
 elseif action=="back_chats" or action=="chats" then S.screen="chats";S.focus="none";loadChats()
 elseif action=="memory" then S.screen="memory";S.focus="memoryDraft";loadMemories()
 elseif action=="documents" then S.screen="documents";S.focus="documentTitle";loadDocuments()
 elseif action=="settings" then S.screen="settings";S.focus="none";loadProfile()
 elseif action=="send" then sendMessage()
 elseif action=="toggle_code" then S.codeMode=not S.codeMode;setStatus("Режим кода "..(S.codeMode and "включён" or "выключен"))
 elseif action=="toggle_auto_memory" then S.autoMemory=not S.autoMemory;saveSettings()
 elseif action=="add_memory" then addMemory()
 elseif action=="add_document" then addDocument()
 elseif action=="temp_up" then S.temperature=math.min(2,S.temperature+0.1)
 elseif action=="temp_down" then S.temperature=math.max(0,S.temperature-0.1)
 elseif action=="save_settings" then saveSettings()
 elseif action=="edit_prompt" then S.focus="systemPrompt";setStatus("Вводи системный промпт.")
 elseif action=="logout" then Auth.signOut();S.screen="login";S.focus="email";S.messages={};setStatus("Вы вышли.")
 elseif action=="copy_answer" then
  local last
  for i=#S.messages,1,-1 do if S.messages[i].role=="assistant" then last=S.messages[i].content;break end end
  local fence=string.rep(string.char(96),3)
  local code=last and last:match(fence.."[%w_-]*\n(.-)"..fence) or last
  if code and love.system and love.system.setClipboardText then love.system.setClipboardText(code);setStatus("Код/ответ скопирован.")
  else setStatus("Буфер обмена недоступен.") end
 elseif action:match("^open_chat:") then openChat(action:sub(11))
 elseif action:match("^delete_memory:") then
  local ok,e=Api.deleteMemory(action:sub(15));if not ok then setStatus(e) else loadMemories() end
 elseif action:match("^delete_document:") then
  local ok,e=Api.deleteDocument(action:sub(17));if not ok then setStatus(e) else loadDocuments() end
 end
end

function love.load()
 love.graphics.setDefaultFilter("linear","linear")
 C.init(love.graphics.newFont(16),love.graphics.newFont(12))
 Auth.load()
 if Auth.signedIn() then
  local ok=Auth.ensure()
  if ok then afterLogin() else S.screen="login";setStatus("Сессия истекла. Войди снова.") end
 end
 if not Http.available() then setStatus("Нет HTTPS-модуля. Нужны LuaSec + LuaSocket в LÖVE2Droid.") end
end
function love.draw()
 local w,h=love.graphics.getDimensions();love.graphics.clear(T.bg);C.begin()
 if S.screen=="login" then Login.draw(S,w,h)
 elseif S.screen=="chats" then Chats.draw(S,w,h)
 elseif S.screen=="chat" then Chat.draw(S,w,h)
 elseif S.screen=="memory" then Memory.draw(S,w,h)
 elseif S.screen=="documents" then Documents.draw(S,w,h)
 elseif S.screen=="settings" then Settings.draw(S,w,h) end
 if S.status~="" then C.round(12,math.max(82,h-82),w-24,24,{0.12,0.10,0.18,0.96},8);C.label(S.status,20,math.max(88,h-78),w-40,"small",T.muted) end
 if S.busy then C.round(w/2-76,h/2-20,152,40,{0.12,0.10,0.20,0.97},10);C.label("Подожди…",w/2-65,h/2-9,130,"small",T.text,"center") end
end
local function press(x,y)
 local action=C.hit(x,y);if action then click(action);return end
 local w,h=love.graphics.getDimensions()
 if S.screen=="login" then
  local y0=math.max(180,h*.17+110)
  if y>=y0 and y<=y0+58 then S.focus="email" elseif y>=y0+76 and y<=y0+134 then S.focus="password" end
 elseif S.screen=="chat" then if y>=h-114 and y<=h-60 then S.focus="composer" end
 elseif S.screen=="memory" then if y>=92 and y<=150 then S.focus="memoryDraft" end
 elseif S.screen=="documents" then
  if y>=92 and y<=144 then S.focus="documentTitle" elseif y>=154 and y<=280 then S.focus="documentContent" end
 elseif S.screen=="settings" then
  if y>=100 and y<=158 then S.focus="model" elseif y>=224 and y<=394 then S.focus="systemPrompt" end
 end
 if S.focus~="none" and love.keyboard and love.keyboard.setTextInput then love.keyboard.setTextInput(true,18,h-130,math.max(100,w-36),50) end
end
function love.touchpressed(id,x,y) press(x,y) end
function love.mousepressed(x,y,b) if b==1 then press(x,y) end end
function love.textinput(text)
 if S.focus=="email" then S.email=S.email..text
 elseif S.focus=="password" then S.password=S.password..text
 elseif S.focus=="composer" then S.composer=S.composer..text
 elseif S.focus=="memoryDraft" then S.memoryDraft=S.memoryDraft..text
 elseif S.focus=="documentTitle" then S.documentTitle=S.documentTitle..text
 elseif S.focus=="documentContent" then S.documentContent=S.documentContent..text
 elseif S.focus=="model" then S.model=S.model..text
 elseif S.focus=="systemPrompt" then S.systemPrompt=S.systemPrompt..text end
end
function love.keypressed(key)
 if key=="escape" then
  if S.screen=="chat" then S.screen="chats";loadChats() elseif S.screen~="login" then S.screen="chats" else love.keyboard.setTextInput(false) end
  S.focus="none";return
 end
 if key=="backspace" then
  local f=S.focus
  if f=="email" then S.email=S.email:sub(1,-2) elseif f=="password" then S.password=S.password:sub(1,-2)
  elseif f=="composer" then S.composer=S.composer:sub(1,-2) elseif f=="memoryDraft" then S.memoryDraft=S.memoryDraft:sub(1,-2)
  elseif f=="documentTitle" then S.documentTitle=S.documentTitle:sub(1,-2) elseif f=="documentContent" then S.documentContent=S.documentContent:sub(1,-2)
  elseif f=="model" then S.model=S.model:sub(1,-2) elseif f=="systemPrompt" then S.systemPrompt=S.systemPrompt:sub(1,-2) end
 elseif key=="return" or key=="kpenter" then
  if S.screen=="chat" and S.focus=="composer" then sendMessage()
  elseif S.screen=="login" and S.focus=="email" then S.focus="password"
  elseif S.screen=="documents" and S.focus=="documentContent" then S.documentContent=S.documentContent.."\n"
  elseif S.screen=="settings" and S.focus=="systemPrompt" then S.systemPrompt=S.systemPrompt.."\n" end
 end
end
function love.wheelmoved(x,y) if S.screen=="chat" then S.chatScroll=math.max(0,(S.chatScroll or 0)-y*45) end end
function love.quit() if love.keyboard and love.keyboard.setTextInput then love.keyboard.setTextInput(false) end end
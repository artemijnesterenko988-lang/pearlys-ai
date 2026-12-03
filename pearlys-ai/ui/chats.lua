local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
  C.header("Твои чаты","История сохраняется в твоём аккаунте",w)
  C.button("+ Новый чат",w-142,34,124,38,"new_chat",true)
  local y=100
  for i,chat in ipairs(s.chats or {}) do
    if y>h-125 then break end
    C.round(16,y,w-32,64,T.panel,10)
    C.label(chat.title or "Новый чат",28,y+11,w-64,nil,T.text)
    C.label(chat.updated_at or "",28,y+38,w-64,"small",T.muted)
    C.buttons[#C.buttons+1]={x=16,y=y,w=w-32,h=64,action="open_chat:"..chat.id}
    y=y+72
  end
  if #(s.chats or {})==0 then C.label("Пока нет чатов. Нажми «Новый чат».",20,130,w-40,"small",T.muted,"center") end
  C.nav(w,h,"chats")
end
return M
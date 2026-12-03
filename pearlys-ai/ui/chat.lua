local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
 C.button("‹ Чаты",14,14,82,34,"back_chats")
 C.label(s.chatTitle or "Новый чат",106,20,w-122,nil,T.text)
 C.button("Копировать код",w-132,58,118,30,"copy_answer")
 local bottom=h-122;local y=104-(s.chatScroll or 0)
 for _,msg in ipairs(s.messages or {}) do
  local content=tostring(msg.content or "")
  local role=msg.role=="user" and "Ты" or "Pearlys"
  local color=msg.role=="user" and T.user or T.assistant
  local _,lines=C.font:getWrap(content,w-76)
  local bh=math.max(48,#lines*C.font:getHeight()+34)
  if y+bh>92 and y<bottom then
   C.round(16,y,w-32,bh,color,12)
   C.label(role,28,y+8,w-56,"small",msg.role=="user" and {0.82,0.70,1,1} or T.purple)
   C.label(content,28,y+27,w-56,nil,T.text)
  end
  y=y+bh+12
 end
 if #(s.messages or {})==0 then C.label("Спроси о чём угодно.",20,160,w-40,nil,T.muted,"center") end
 C.round(12,bottom,w-24,100,T.panel,12)
 C.field("Сообщение",s.composer or "",20,bottom+8,w-40,48,true)
 C.button(s.busy and "..." or "Отправить",w-116,bottom+62,98,30,"send",true)
 C.button(s.codeMode and "Код: ВКЛ" or "Код: ВЫКЛ",18,bottom+62,90,30,"toggle_code",s.codeMode)
end
return M
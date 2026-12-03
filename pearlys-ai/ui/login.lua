local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
  C.label("PEARLYS AI",24,math.max(70,h*.17),w-48,nil,T.text,"center")
  C.label("Твой персональный ИИ-ассистент",24,math.max(104,h*.17+42),w-48,"small",T.muted,"center")
  local y=math.max(180,h*.17+110)
  C.field("Email",s.email,24,y,w-48,58,s.focus=="email")
  C.field("Пароль",string.rep("•",#s.password),24,y+76,w-48,58,s.focus=="password")
  C.button("ВОЙТИ",24,y+158,w-48,46,"signin",true)
  C.button("СОЗДАТЬ АККАУНТ",24,y+214,w-48,46,"signup")
  C.label(s.status or " ",24,y+278,w-48,"small",T.muted)
  C.label("Подключение защищено Supabase Auth",24,h-42,w-48,"small",T.muted,"center")
end
return M
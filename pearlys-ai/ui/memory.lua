local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
  C.header("Память","Факты, которые Pearlys использует в следующих ответах",w)
  C.field("Добавить факт",s.memoryDraft or "",18,92,w-36,58,true)
  C.button("Добавить",w-112,158,94,34,"add_memory",true)
  local y=210
  for _,item in ipairs(s.memories or {}) do
    if y>h-120 then break end
    C.round(16,y,w-32,58,T.panel,10)
    C.label(item.content,26,y+9,w-88,"small",T.text)
    C.buttons[#C.buttons+1]={x=w-56,y=y+8,w=34,h=42,action="delete_memory:"..item.id}
    C.label("×",w-50,y+18,24,nil,T.danger,"center")
    y=y+66
  end
  C.nav(w,h,"memory")
end
return M
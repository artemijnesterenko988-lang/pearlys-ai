local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
  C.header("Документы","Добавляй текст — он будет индексироваться для поиска по смыслу",w)
  C.field("Название",s.documentTitle or "",18,92,w-36,52,s.focus=="documentTitle")
  C.round(18,154,w-36,126,T.panel,10)
  C.label("Текст документа",30,162,w-60,"small",T.muted)
  C.label(s.documentContent or "",30,184,w-60,"small",T.text)
  C.button("Индексировать",18,288,w-36,38,"add_document",true)
  local y=340
  for _,doc in ipairs(s.documents or {}) do
    if y>h-120 then break end
    C.round(16,y,w-32,52,T.panel,10)
    C.label(doc.title or "Документ",26,y+16,w-92,"small",T.text)
    C.buttons[#C.buttons+1]={x=w-58,y=y+6,w=36,h=40,action="delete_document:"..doc.document_id}
    C.label("×",w-52,y+15,24,nil,T.danger,"center")
    y=y+60
  end
  C.nav(w,h,"documents")
end
return M
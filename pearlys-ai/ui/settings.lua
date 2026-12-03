local C=require("ui.common")
local T=require("ui.theme")
local M={}
function M.draw(s,w,h)
  C.header("Настройки","Модель, память и стиль ответа",w)
  C.field("Модель",s.model or "claude-opus-5-5",18,100,w-36,58,s.focus=="model")
  C.round(18,172,w-36,48,T.panel,10)
  C.label("Рассуждение: адаптивное (управляет Claude)",30,187,w-60,"small",T.text)
  C.button(s.autoMemory and "Автопамять: ВКЛ" or "Автопамять: ВЫКЛ",18,232,w-36,40,"toggle_auto_memory",s.autoMemory)
  C.label("При включении Pearlys сохраняет только явно сообщённые устойчивые факты. Чувствительные сведения исключаются.",24,278,w-48,"small",T.muted)
  C.round(18,338,w-36,104,T.panel,10)
  C.label("Системный промпт",30,348,w-60,"small",T.muted)
  C.label(s.systemPrompt or "Стандартный промпт Pearlys",30,372,w-60,"small",T.text)
  C.button("Редактировать промпт",18,452,w-36,38,"edit_prompt")
  C.button("Сохранить настройки",18,498,w-36,42,"save_settings",true)
  C.button("Выйти из аккаунта",18,548,w-36,38,"logout",false,true)
  C.nav(w,h,"settings")
end
return M
local T = require("ui.theme")
local M = { buttons={}, font=nil, small=nil }

function M.init(font, small) M.font=font; M.small=small end
function M.begin() M.buttons={} end
function M.round(x,y,w,h,color,r)
  love.graphics.setColor(color or T.panel)
  love.graphics.rectangle("fill",x,y,w,h,r or 12,r or 12)
end
function M.label(text,x,y,w,size,color,align)
  love.graphics.setFont(size=="small" and M.small or M.font)
  love.graphics.setColor(color or T.text)
  love.graphics.printf(tostring(text or ""),x,y,w,align or "left")
end
function M.button(text,x,y,w,h,action,active,danger)
  local color = danger and T.danger or (active and T.purple2 or T.panel2)
  M.round(x,y,w,h,color,10)
  love.graphics.setFont(M.small or M.font)
  love.graphics.setColor(T.text)
  love.graphics.printf(text,x+5,y+h/2-7,w-10,"center")
  M.buttons[#M.buttons+1]={x=x,y=y,w=w,h=h,action=action}
end
function M.field(label,value,x,y,w,h,focused)
  M.round(x,y,w,h,focused and {0.13,0.11,0.20,1} or T.panel,9)
  love.graphics.setColor(focused and T.purple or T.border)
  love.graphics.setLineWidth(focused and 2 or 1)
  love.graphics.rectangle("line",x,y,w,h,9,9)
  love.graphics.setLineWidth(1)
  love.graphics.setFont(M.small or M.font)
  love.graphics.setColor(T.muted)
  love.graphics.print(label,x+12,y+7)
  love.graphics.setFont(M.font)
  love.graphics.setColor(T.text)
  local display = tostring(value or "")
  if display=="" then display=" " end
  love.graphics.print(display,x+12,y+25)
end
function M.hit(x,y)
  for i=#M.buttons,1,-1 do
    local b=M.buttons[i]
    if x>=b.x and x<=b.x+b.w and y>=b.y and y<=b.y+b.h then return b.action end
  end
end
function M.header(title,subtitle,w)
  M.label("PEARLYS",18,16,130,"small",T.purple)
  M.label(title,18,40,w-36,nil,T.text)
  if subtitle then M.label(subtitle,18,66,w-36,"small",T.muted) end
end
function M.nav(w,h,active)
  local items={{"Чаты","chats"},{"Память","memory"},{"Файлы","documents"},{"Настройки","settings"}}
  local width=w/4
  for i,item in ipairs(items) do
    local selected=active==item[2]
    M.button(item[1],(i-1)*width+4,h-56,width-8,42,item[2],selected)
  end
end
function M.wrapHeight(text,width,font)
  local f=font or M.font
  local _,lines=f:getWrap(tostring(text or ""),width)
  return math.max(1,#lines)*f:getHeight()+12
end
return M
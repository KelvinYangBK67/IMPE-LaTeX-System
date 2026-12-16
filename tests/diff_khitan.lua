kpse.set_program_name("luatex")
local parser=dofile("core/lua/impe-parser.lua")
local render=dofile("core/lua/impe-render.lua")
local f={size=1000,characters={}}
for _,cp in ipairs{0x18b00,0x18b01,0x18cff} do
  f.characters[cp]={width=800+cp%3*200,height=750+cp%2*250,depth=125}
end
for text in io.lines(arg[1]) do
  local ok,clusters=pcall(parser.khitan,text)
  local result={}
  if ok then
    for _,cluster in ipairs(clusters) do
      local b=render.stack(f,cluster)
      result[#result+1]=cluster.kind
      result[#result+1]=("%.5f,%.5f"):format(b.w,b.h)
      for i,pos in ipairs(cluster.positions) do
        local c=b.children[i]
        result[#result+1]=("%d,%d,%.5f,%.5f"):format(pos.row,pos.col,c.x,c.y)
      end
      result[#result+1]=tostring(cluster.separator or 0)
    end
  end
  print(ok and table.concat(result," ") or "invalid")
end

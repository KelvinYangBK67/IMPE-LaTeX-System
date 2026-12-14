-- Feed class vectors to the actual router, then read the generated direction nodes.
function observe(index,base,types)
  local head,tail
  local original=impe.direction
  local classes={}
  for cls in types:gmatch("%S+") do
    local n=node.new("glyph")
    n.font=font.current()
    n.char=0x1000+#classes
    classes[#classes+1]=cls:match("^%u+")
    if tail then tail.next=n n.prev=tail else head=n end
    tail=n
  end
  impe.direction=function(cp) return classes[cp-0x1000+1] end
  if base==2 then base=0 end
  head=impe.route(head,nil,base)
  impe.direction=original
  local level=base
  for n in node.traverse(head) do
    if n.id==node.id("dir") then
      level=n.dir:sub(1,1)=="+" and base+1 or base
    elseif n.id==node.id("glyph") then
      texio.write_nl("log","OBS-"..index.."-"..level)
    end
  end
  node.flush_list(head)
end

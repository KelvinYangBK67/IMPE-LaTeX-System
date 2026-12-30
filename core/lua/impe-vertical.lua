-- Inline embedding before paragraph bidi resolution. Each source word
-- is shaped in its own hbox, just like the explicit vertical command.
local glyph,glue,mathnode=node.id("glyph"),node.id("glue"),node.id("math")
local penalty=node.id("penalty")
local forced=luatexbase.attributes.IMPEForced
local verbatim=luatexbase.attributes.IMPEVerbatim
local style=luatexbase.attributes.IMPEStyle
local function available(n)
  return n and n.id==glyph and not node.has_attribute(n,forced)
    and not node.has_attribute(n,verbatim)
end
local function joiner(c)
  return c==0x200c or c==0x200d
end
local function continuation(c)
  return joiner(c) or c==0x2060 or c==0xfeff
    or c>=0xfe00 and c<=0xfe0f or c>=0xe0100 and c<=0xe01ef
end
local function space(n)
  return n and n.id==glue and (n.subtype==13 or n.subtype==14)
end
local function unicode_space(c)
  return c==0xa0 or c>=0x2000 and c<=0x200a or c==0x202f or c==0x205f
end

local function start(n,lookup)
  while available(n) and joiner(n.char) do n=n.next end
  if available(n) then
    local face=lookup(n.char)
    if face and face.vertical then return face end
  end
end

local function embed(head,first,face,M,lookup,choose)
  local before,n=first.prev,first
  local outer=font.getfont(n.font)
  local size=outer.size
  local words={em=outer.parameters.quad or size}
  repeat
    words[#words+1]=n
    n.prev=nil
    local previous,last
    while available(n) do
      local cp=n.char
      local owner,chain=lookup(cp)
      if owner==face then
        local actual=font.getfont(n.font).size
        local id=choose(face,actual,node.has_attribute(n,style) or 0,cp,#chain>1,chain)
        -- Leading joiners must shape in the first base's font too.
        if not previous and id then
          local prefix=words[#words]
          while prefix~=n do prefix.font=id prefix=prefix.next end
        end
        previous=id
      elseif not continuation(cp) and not (unicode_space(cp) and start(n.next,lookup)==face) then
        break
      end
      n.font=previous or n.font
      node.set_attribute(n,forced,1)
      last,n=n,n.next
      -- LaTeX's ~ is a no-break penalty and an ordinary space. Keep
      -- both inside the word, with the space of the selected face.
      if n and n.id==penalty and n.penalty==10000 and space(n.next)
          and start(n.next.next,lookup)==face then
        last=n.next
        if previous then last.width=font.getfont(previous).parameters.space end
        n=last.next
      end
    end
    last.next=nil
    -- Consume only natural interword spaces within the same binding.
    -- Explicit skips, penalties and changes of script remain outside.
    if not space(n)
        or start(n.next,lookup)~=face or font.getfont(n.next.font).size~=size then break end
    local gap=n
    n=n.next
    node.free(gap)
  until false
  words.count=#words
  if face.reverse then
    for i=1,#words//2 do
      local j=#words+1-i
      words[i],words[j]=words[j],words[i]
    end
  end
  M.words=words
  tex.runtoks(function() tex.sprint(token.create(face.vertical)) end)
  M.words=nil
  local result=assert(words.result)
  if before then before.next=result else head=result end
  result.prev=before
  local tail=node.tail(result)
  tail.next=n
  if n then n.prev=tail end
  return head,n
end

return function(head,M,lookup,choose)
  local n=head
  while n do
    local face=start(n,lookup)
    if face then
      head,n=embed(head,n,face,M,lookup,choose)
    else
      if n.id==mathnode and n.subtype==0 then n=node.end_of_math(n) or n end
      n=n.next
    end
  end
  return head
end

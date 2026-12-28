-- Inspect the actual line boxes after bidi resolution and shaping.
local glyph,glue,penalty=node.id("glyph"),node.id("glue"),node.id("penalty")
-- HarfBuzz can store shaped glyphs in the no-break branch of a disc.
local function painted(head)
  local n,resume=head
  return function()
    while n do
      local current=n
      n=n.next
      if current.id==node.id("disc") and current.replace then
        resume,n=n,current.replace
      else
        if not n then n,resume=resume,nil end
        return current
      end
    end
  end
end
local function lines()
  local result={}
  for line in node.traverse_id(node.id("hlist"),tex.box.Lines.head) do
    result[#result+1]=line.head
  end
  assert(#result==2,"expected two lines, got "..#result)
  return result[1],result[2]
end

local function first_node(id,head)
  for n in node.traverse_id(id,head) do return n end
  error("missing "..node.type(id))
end

local function split(last,first)
  local a,b=lines()
  local tail
  for n in node.traverse_id(glyph,a) do tail=n.char end
  assert(tail==utf8.codepoint(last),"wrong end of first line")
  assert(first_node(glyph,b).char==utf8.codepoint(first),"wrong start of second line")
end

local function pair(mark,kind)
  local spaces=kind=="space" and 1 or 0
  local _,b=lines()
  local ref=tex.box.Measure.head
  local space=first_node(glue,ref)
  -- Compare the entire shaped word with its measured glyph sequence.
  local expected={}
  for n in node.traverse_id(glyph,space.next) do expected[#expected+1]=n.char end
  local count,skips,guards,nonbreaking=0,0,0,0
  for n in painted(b) do
    if n.id==glyph then
      if n.char==utf8.codepoint(mark) then
        assert(count==#expected,"danda separated from the final word")
        assert(skips==spaces and guards==spaces,"unexpected space or no-break count")
        assert(nonbreaking==(kind=="nbsp" and 1 or 0),"unexpected U+00A0 count")
        return
      elseif n.char==0xa0 then
        nonbreaking=nonbreaking+1
      else
        count=count+1
        assert(n.char==expected[count],"unexpected glyph on second line")
      end
    elseif n.id==glue then
      skips=skips+1
      assert(n.width==space.width and n.stretch==space.stretch and n.shrink==space.shrink
        and n.stretch_order==space.stretch_order and n.shrink_order==space.shrink_order,
        "interword space changed")
      assert(n.prev.id==penalty and n.prev.penalty==10000,"unprotected interword space")
    elseif n.id==penalty then
      guards=guards+1
    end
  end
  error("missing danda on second line")
end

return {pair=pair,split=split}

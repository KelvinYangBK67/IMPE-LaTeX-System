local M={}
local glyph,disc,par=node.id("glyph"),node.id("disc"),node.id("local_par")

-- Check the actual pre-HarfBuzz list. Construct technical strings directly
-- so a test font's lack of a Vedic glyph cannot hide an illegal candidate.
local function candidates(expected)
  local head=node.new(par)
  local tail=head
  for _,c in utf8.codes((expected:gsub("|",""))) do
    local n=node.new(glyph)
    n.font,n.char=font.current(),c
    tail.next,n.prev=n,tail
    tail=n
  end
  head=impe.route(head)
  local actual={}
  for n in node.traverse(head.next) do
    if n.id==disc then
      assert(not n.pre and not n.post and not n.replace and n.penalty>0)
      actual[#actual+1]="|"
    else
      assert(n.id==glyph,"extra node in word")
      actual[#actual+1]=utf8.char(n.char)
    end
  end
  node.flush_list(head)
  actual=table.concat(actual)
  assert(actual==expected,expected.." got "..actual)
end

function M.patterns()
  for w in ([[
    सं|स्कृ|त|व्या|क|र|ण|शा|स्त्रम् सं|स्कृ|त|भा|षा|ध्य|य|नम्
    स|ङ्क्षि|प्त|व्या|क|र|णम् भ|ग|व|द्गीता श्री|म|द्भ|ग|व|द्गीता
    वि|द्या|र्थि|नाम् ध|र्म|क्षे|त्रे कु|रु|क्षे|त्रे शा|स्त्र|ज्ञः शि|क्षा|र्थिनः
    सा|ङ्ख्य|यो|ग|द|र्श|नम् शा|स्त्रा|र्थ|नि|र्णयः प|ञ्चा|ङ्गम्
    अ|ग्नि|मीळे पु|रो|हितं य|ज्ञ|स्य दे|व|मृ|त्वि|जम्
    अ॒|ग्नि|मी॑ळे पु॒|रो|हि॑तं य॒|ज्ञ|स्य॑ दे॒|व|मृ॒|त्वि|ज॑म्
    क|न|क|व|ल|य|भ्रं|श|रि|क्त|प्र|को|ष्ठः
    क|ककक ककक कर्क् कस्त् कक़् कऽक|ककक
    कक१२कक कक12कक कक।कक कक॥कक
    English saṃskṛtaṃ सं|स्कृ|तम्
  ]]):gmatch("%S+") do candidates(w) end
  for _,cp in ipairs{0xa0,0x2060} do candidates("कक"..utf8.char(cp).."कक") end
  for unit in ("क्ष क्षि ज्ञ स्त्र स्त्री श्र द्गी स्कृ ङ्क्षि र्थि द्भ त्त्व ह्म ज्ञा क्‍ष क्‌ष र्क्षि क़ि कँ कं कः"):gmatch("%S+") do
    candidates("क|"..unit.."|ककक")
  end
  for _,cp in ipairs{0x93c,0x951,0x952,0x953,0x954,0x1cda,0x1cf4,0xa8e0,0xa8f1,0xa8ff} do
    candidates("क|".."क"..utf8.char(cp).."|ककक")
    candidates("क|क्"..utf8.char(cp).."षि॒॑|ककक")
  end
end

-- Count opportunities in real routed paragraphs, including local bindings.
-- The compact test word has eight internal breakpoints.
local count=0
luatexbase.add_to_callback("pre_shaping_filter",function(head)
  for n in node.traverse_id(disc,head) do
    if n.next and n.next.id==glyph and n.next.char>=0x900 and n.next.char<=0x97f
        and n.subtype==3 then
      assert(head.id==par,"break in an unbreakable box")
      count=count+1
    end
  end
  return head
end,"impe.test.sanskrit")
function M.check(words)
  assert(count==8*words,"expected "..8*words.." candidates, got "..count)
  count=0
end
function M.lines(min,max)
  local lines=0
  for line in node.traverse_id(node.id("hlist"),tex.box.SanskritLines.head) do
    lines=lines+1
    local glyphs=0
    for n in node.traverse(line.head) do
      if n.id==glyph then
        glyphs=glyphs+1
        assert(n.char~=45 and n.char~=0x2010,"visible hyphen")
        if glyphs==1 then assert(n.char~=0x964 and n.char~=0x965,"isolated danda") end
      elseif n.id==node.id("glue") then
        assert(n.subtype~=0,"unexpected inter-letter glue")
      end
    end
    assert(glyphs>0)
    assert(node.dimensions(line.head)<=line.width+1,"overfull Sanskrit line")
  end
  assert(lines>=min and lines<=max,"wrong line count "..lines)
  count=0
end
return M

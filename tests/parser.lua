kpse.set_program_name("luatex")
local parser=dofile("core/lua/impe-parser.lua")
local function tree(n)
  local t={n.kind}
  if n.codepoint then t[#t+1]=tostring(n.codepoint) end
  for _,s in ipairs(n.slots or {}) do t[#t+1]=s end
  for _,child in ipairs(n.children or {}) do t[#t+1]=tree(child) end
  return "("..table.concat(t," ")..")"
end
if arg[1] then
  for text in io.lines(arg[1]) do
    local ok,result=pcall(parser.egyptian,text)
    print(ok and tree(result) or "invalid")
  end
  return
end
local E=parser.egyptian
local K=parser.khitan
assert(tree(E("𓀀𓐰𓁐𓐱𓅓"))==tree(E("𓐰𓀀𓐱𓁐𓅓")))
assert(E("𓐰𓀀𓁐𓅓").spans[1]=="𓐰𓀀𓁐")
assert(E(utf8.char(0x13012,0xfe03)).children[1].rotation==30)
assert(E(utf8.char(0x1343c,0x1343d)).children[1].enclosure=="cartouche")
for _,bad in ipairs{"","𓀀𓐰","𓐰𓀀","𓀀𓐱𓐱𓀀𓁐","𓐱𓐷𓀀𓐸𓁐","𓀀𓐲𓁐𓐲𓅓","𓐷𓐸","𓐼𓐿","𓀀︀"} do
  assert(not pcall(E,bad),bad)
end
local t=K("𘬁𘬂𘬃 𘬁𖿤𘬂𘬃")
assert(t[1].kind=="A" and t[1].positions[3].col==1)
assert(t[2].kind=="B" and t[2].positions[1].col==1 and t[2].positions[3].col==2)
for _,bad in ipairs{""," 𘬁","𘬁 ","𘬁𖿤","𘬁𘬂𖿤𘬃","𘬁𖿤𖿤𘬂"} do
  assert(not pcall(K,bad),bad)
end
print("Parser checks passed")

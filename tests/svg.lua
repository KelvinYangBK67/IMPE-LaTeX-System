local parse=dofile("core/lua/impe-svg.lua")
local function svg(body)
  return '<svg viewBox="0 0 20 10" role="img" aria-label="label">'..body..'</svg>'
end
local ratio,ops=parse(svg([[<title>Title</title><desc>Test</desc>
<g transform="translate(2 3) rotate(90) scale(.5)">
<path stroke="black" fill="none" d="M1 1 h5 v2 q3 2 4 0 c1 2 3 4 5 6 z"/>
</g>]]))
assert(ratio==2 and ops:find(" c\n") and ops:find(" S")==nil)
assert(not ops:find("Title"))
for _,text in ipairs{
  svg('<g transform="scale(10000000)"><g transform="scale(10000000)"/></g>'),
  svg('<path d="M1 1 L'..string.rep("9",10000)..' 1"/>'),
  svg('<script/>'),svg('<path onclick="bad()" d="M1 1"/>'),
  svg('<path fill="url(http://example.com)" d="M1 1"/>'),
  svg('<use href="file:///not-allowed"/>'),svg('<path d="M1 1 a 2 2"/>'),
  svg('<path d="M1 1 Q1"/>'),svg('<title><g/></title>'),
  svg('<g transform="scale(1e20)"/>'),svg(string.rep("<g>",65)..string.rep("</g>",65)),
  '<!DOCTYPE svg>'..svg(""),svg("<g></path>"),svg(string.rep("x",2000001))
} do assert(not pcall(parse,text),"invalid SVG accepted") end
print("SVG checks passed")

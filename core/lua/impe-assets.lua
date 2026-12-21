-- One source per label. Reuse image objects and normalized PDF form boxes.
local labels,assets={},{}
local M={}
function M.register(label,path)
  assert(path~="" and not path:find("[\\:%c|]") and path:sub(1,1)~="/" and
         not ("/"..path.."/"):find("/%.%./"),"unsafe glyph path")
  assert(not labels[label] or labels[label]==path,"conflicting IMPE glyph label")
  labels[label]=path
end
local function read(path)
  local ext=path:lower():match("%.([a-z]+)$")
  assert(ext=="svg" or ext=="png" or ext=="jpg" or ext=="jpeg" or ext=="pdf","unsupported glyph format")
  local file=assert(io.open(path,"rb"))
  local len=file:seek("end")
  file:seek("set")
  local data=file:read(ext=="svg" and 2000001 or 8)
  file:close()
  assert(data and len<=64000000,"invalid glyph file")
  if ext=="svg" then
    M.svg=M.svg or dofile(kpse.find_file("core/lua/impe-svg.lua","tex"))
    local ratio,ops=M.svg(data)
    return {ratio=ratio,ops=ops}
  end
  assert(ext=="png" and data=="\137PNG\r\n\26\n" or
    ext=="pdf" and data:sub(1,5)=="%PDF-" or
    (ext=="jpg" or ext=="jpeg") and data:sub(1,2)=="\255\216","incorrect image signature")
  local image=img.scan{filename=path}
  assert(image.width>0 and image.height>0,"invalid image dimensions")
  return {ratio=image.width/image.height,image=image}
end
function M.draw(label,scale,raise)
  local path=assert(labels[label],"unknown IMPE glyph label")
  local a=assets[path]
  if not a then
    M.count=(M.count or 0)+1
    assert(M.count<=4096,("glyph resource limit: %d distinct paths (maximum 4096), drawing %s"):format(M.count,path))
    a=read(path)
    assets[path]=a
  end
  local f=font.getfont(font.current())
  local cell=f.characters[0x3000] and f.characters[0x3000].width or f.parameters.quad
  if not cell or cell<=0 then cell=f.size end
  local c=f.characters[0x56fd]
  local center=c and ((c.height or 0)-(c.depth or 0))/2 or cell/2
  local unit=cell*scale
  local w=(a.image and 1.1 or 1)*unit*math.sqrt(a.ratio)
  local h=w/a.ratio
  assert(math.min(w,h)>0 and math.max(w,h)<1073741824,"invalid glyph dimensions")
  local shift=center+raise-(a.image and h/2+.12*unit or cell/2)
  local side=a.image and -.02*w or 0
  local function dim(x) return math.floor(x+.5).."sp" end
  local function send(s) tex.sprint(s) end
  send("\\hbox{\\kern"..dim(side).."\\raise"..dim(shift).."\\hbox{")
  if a.image then
    M.active=img.copy(a.image)
    M.active.width,M.active.height=math.floor(w+.5),math.floor(h+.5)
    send("\\directlua{img.write(impe.assets.active)}")
  else
    if not a.seen and #a.ops<=8192 then
      -- Pack a small, single-use drawing into the compressed page stream.
      -- A second occurrence promotes it to a reusable form.
      a.seen=true
      M.active=a
      M.w,M.h=math.floor(w+.5),math.floor(h+.5)
      send("\\directlua{impe.assets.inline()}")
    else
      if not a.form then
        M.active=a
        send("\\IMPEMakeForm{"..dim(655360*a.ratio).."}")
      end
      send("\\IMPEUseForm{"..dim(w).."}{"..dim(h).."}")
      M.active=a
    end
  end
  send("}\\kern"..dim(side).."}")
end
function M.inline()
  local n=node.new("whatsit","pdf_literal")
  n.mode=0
  local bp=65781.76
  n.data=("q %.8f 0 0 %.8f 0 0 cm 0 0 %.8f 1 re W n "):format(
    M.w/bp/M.active.ratio,M.h/bp,M.active.ratio)..M.active.ops.." Q"
  local b=node.new("hlist")
  b.head,b.width,b.height,b.dir=n,M.w,M.h,"TLT"
  node.write(b)
end
return M

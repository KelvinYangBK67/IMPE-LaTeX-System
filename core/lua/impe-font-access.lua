-- Private luaotfload contracts. Missing PDF metadata is recoverable with
-- a warning. A sign requiring real contours cannot use an advance box.
local M={}
local function field(t,k)
  if type(t)=="table" then return t[k] end
end
local function shared(f)
  return field(f.hb,"shared")
end
local warned={}
local function warning(key,detail,f)
  if warned[key] then return end
  warned[key]=true
  texio.write_nl("term and log","IMPE Warning: "..detail.." ("..(f.filename or "unknown font")..
    "). Check luaotfload compatibility.")
end
local function alias_warning(f,key,ch)
  warning(key,"Cannot verify CJK ToUnicode: hb.shared."..key.." GID "..tostring(ch.index)..
    " unavailable. Verify extracted text",f)
end
function M.alias(f,ch,cp)
  if not f.hb and not (f.filename or ""):match("^harfloaded:") then return end
  local nominal=field(field(shared(f),"nominals"),ch.index)
  if type(nominal)~="number" then return alias_warning(f,"nominals",ch) end
  return nominal~=cp
end
function M.used(f,ch)
  local glyph=field(field(shared(f),"glyphs"),ch.index)
  if type(glyph)~="table" or (glyph.used~=nil and type(glyph.used)~="boolean") then
    return alias_warning(f,"glyphs",ch)
  end
  return glyph.used
end
local function gid(f,cp,hb)
  local index=f.characters[cp].index
  if type(index)=="number" then return index end
  return hb:get_nominal_glyph(cp)
end
function M.extents(f,cp)
  local hb=field(shared(f),"font")
  local ok,e=pcall(function() return hb:get_glyph_extents(gid(f,cp,hb)) end)
  if ok and type(e)=="table" and type(e.width)=="number" and type(e.height)=="number"
      and type(e.x_bearing)=="number" and type(e.y_bearing)=="number"
      and type(f.units_per_em)=="number" and f.units_per_em>0 then return e end
  warning("metrics",("No HarfBuzz extents for U+%X. Using approximate sign metrics"):format(cp),f)
end
function M.shapes(f,path)
  local readers=field(field(field(fonts,"handlers"),"otf"),"readers")
  local ok,data=pcall(field(readers,"loadshapes"),path,f.subfont and f.subfont>0 and f.subfont or nil)
  assert(ok and type(data)=="table" and type(data.glyphs)=="table"
    and type(data.units)=="number" and data.units>0,
    "Cannot read Egyptian outlines for "..path..". Check luaotfload readers.loadshapes and the font.")
  return data
end
function M.segments(f,data,cp)
  local ok,index=pcall(gid,f,cp,field(shared(f),"font"))
  local segments=ok and field(data.glyphs[index],"segments")
  assert(type(segments)=="table" and #segments>0,
    ("Missing Egyptian outline U+%X. Check the font and luaotfload loadshapes."):format(cp))
  return segments
end
return M

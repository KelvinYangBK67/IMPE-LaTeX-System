-- Compatibility for the detached Manchu genitive -i. Probe the actual
-- luaotfload instance (including style and features) once, on first use.
local glyph=node.id("glyph")
local mvs,nnbsp,i=0x180e,0x202f,0x1873
local modes={}

local function probe(f)
  local hb=luaotfload.harfbuzz
  local spec,data=f.specification,f.hb
  local shaper=spec.features.raw.shaper
  local function shape(codes)
    local b=hb.Buffer.new()
    b:set_direction(hb.Direction.new("ltr"))
    b:set_script(spec.script)
    b:set_language(spec.language)
    b:set_cluster_level(b.CLUSTER_LEVEL_MONOTONE_CHARACTERS)
    b:set_flags(data.buf_flags)
    b:add_codepoints(codes)
    assert(hb.shape_full(data.shared.font,b,spec.hb_features,shaper and {shaper} or {}))
    local gs=b:get_glyphs()
    for _,g in ipairs(gs) do assert(g.codepoint~=0) end
    assert(gs[#gs].cluster==#codes-1)
    return gs[#gs].codepoint,gs
  end
  local isolated=shape({i})
  local function suffix(stem,separator)
    return shape({utf8.codepoint(stem..utf8.char(separator,i),1,-1)})
  end
  local final
  for _,stem in ipairs{"ᠪᡳᡨᡥᡝ","ᠮᠠᠨᠵᡠ"} do
    local native,a=suffix(stem,mvs)
    if native~=isolated then return "native" end
    -- ZWJ is only a reference in the scratch buffer.
    final=final or shape({0x200d,i})
    local legacy,b=suffix(stem,nnbsp)
    if final==isolated or legacy~=final then return "unknown" end
    -- ActualText needs a separate separator glyph. Reject substitutions
    -- which consume the separator or change the preceding stem.
    local k=#b-1
    if #a~=#b or k<2 or b[k].cluster~=utf8.len(stem)
        or a[k].cluster~=b[k].cluster or b[k-1].cluster==b[k].cluster then return "unknown" end
    for j=1,k-1 do
      if a[j].codepoint~=b[j].codepoint or a[j].cluster~=b[j].cluster then return "unknown" end
    end
  end
  return "legacy"
end

local function letter(cp)
  return cp>=0x1820 and cp<=0x1878
end
local function variation(cp)
  return cp>=0x180b and cp<=0x180d or cp==0x180f
end
return function(n,forced)
  local sep,after,id=n.prev,n.next,n.font
  if after and after.id==glyph then
    local cp=after.char
    if letter(cp) or variation(cp) or cp==mvs or cp==0x200c or cp==0x200d
        or cp>=0xfe00 and cp<=0xfe0f or cp>=0xe0100 and cp<=0xe01ef then return end
  end
  local lock=node.has_attribute(n,forced)
  local function same(g)
    local props=node.getproperty(g)
    return g.font==id and node.has_attribute(g,forced)==lock and not (props and props.glyph_features)
  end
  if not same(n) or not same(sep) then return end
  local stem=sep.prev
  if stem and stem.id==glyph and variation(stem.char) and same(stem) then stem=stem.prev end
  if not (stem and stem.id==glyph and letter(stem.char) and same(stem)) then return end
  if not modes[id] then
    local f=font.getfont(id)
    local ok,mode=pcall(probe,f)
    modes[id]=ok and mode or "unknown"
    if modes[id]=="unknown" then
      texio.write_nl("term and log","IMPE Warning: cannot verify Manchu MVS + U+1873 in "
        ..(f.filename or f.name or id)..". Keeping original text.")
    end
  end
  if modes[id]=="legacy" then
    -- Change the shaping input only. This stays a glyph, never breakable glue.
    local p=node.getproperty(sep) or {}
    p.luaotfload_startactualtext="180E"
    p.luaotfload_endactualtext=true
    node.setproperty(sep,p)
    sep.char=nnbsp
  end
end

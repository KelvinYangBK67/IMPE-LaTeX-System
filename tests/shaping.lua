-- Compare post-HarfBuzz glyphs in the same font file. Ignore glue (mono
-- spaces differ), direction nodes and surrounding literal source characters.
local M = {}
local file, expected, label, actual
local glyph, kern = node.id("glyph"), node.id("kern")
luatexbase.add_to_callback("post_shaping_filter", function(head)
  if actual then
    local matched = false
    for n in node.traverse(head) do
      if n.id == glyph then
        local f = font.getfont(n.font)
        matched = f.filename == file
        if matched then
          -- A font offering both generations can produce identical glyphs
          -- under two tags. Check the actual requests as well.
          if label == "auto" then
            local spec = f.name:gsub("%s", "")
            assert(spec:find("script=dev2;", 1, true) and spec:find("language=SAN;", 1, true), spec)
          end
          local ch = f.characters[n.char]
          assert(ch and ch.index and ch.index > 0, label .. ": missing glyph")
          actual[#actual+1] = table.concat({ch.index,n.width,n.xoffset,n.yoffset}, "/")
        end
      elseif matched and n.id == kern and n.kern ~= 0 and
          n.next and n.next.id == glyph and font.getfont(n.next.font).filename == file then
        actual[#actual+1] = "k" .. n.kern
      else
        matched = false
      end
    end
  end
  return head
end, "impe.test.shaping")
function M.start(name)
  label, actual = name, {}
end
function M.reference(id)
  file, expected = assert(font.getfont(id).filename), nil
  M.start("reference")
end
function M.finish()
  local result = table.concat(actual, " ")
  assert(#actual > 0, label .. ": no glyphs from " .. file)
  actual = nil
  if expected then
    assert(result == expected, label .. " expected " .. expected .. " got " .. result)
    texio.write_nl("term and log", "SHAPING PASS " .. label)
  else
    expected = result
  end
end
return M

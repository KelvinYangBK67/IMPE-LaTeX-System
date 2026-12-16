"""Compare the same formula rendered by the two isolated installations."""
import sys
import fitz


def metrics(page):
    return sorted((s["font"], round(s["size"], 3), c[0])
                  for s in page.get_texttrace()
                  if s["font"].startswith(("CM", "MS", "MLM"))
                  for c in s["chars"] if c[0] != 32)


docs = [fitz.open(path) for path in sys.argv[1:3]]
out = fitz.open()
for index, doc in enumerate(docs):
    page = doc[0]
    assert len(doc) == 1 and metrics(page)
    print(sorted(set(row[:2] for row in metrics(page))))
    dest = out.new_page(width=page.rect.width, height=page.rect.height)
    dest.show_pdf_page(dest.rect, doc, 0)
    dest.insert_text((80, 52), ["1.1.5    /    XeLaTeX", "2.0.0    /    LuaLaTeX"][index],
                     fontsize=13, fontname="helv", color=(.1,.23,.38))
out.save(sys.argv[3], garbage=4, deflate=True)
a, b = [metrics(doc[0]) for doc in docs]
assert a == b, "Formula font, size or glyph mapping changed"
print("Non-space math glyphs", len(a), len(b), "same sorted mappings", a == b)

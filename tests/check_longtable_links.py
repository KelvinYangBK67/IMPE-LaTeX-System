"""Caption references survive a table counter reset."""
import sys
import pymupdf

with pymupdf.open(sys.argv[1]) as doc:
    links = sorted(doc[0].get_links(), key=lambda link: link["from"].x0)
    assert len(doc) == 3 and len(links) == 2
    assert [link["page"] for link in links] == [1, 2], links
    assert len({link["nameddest"] for link in links}) == 2
    for link in links:
        assert link["nameddest"].startswith("table.") and link.get("to"), link
    print("IMPE-TEST-LONGTABLE-LINKS-PASS")

#!/usr/bin/env python3
"""Check that local links, images and #anchors in the README and docs exist."""
import re
import sys
from html.parser import HTMLParser
from pathlib import Path
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parent.parent


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links, self.ids = [], set()

    def handle_starttag(self, tag, attrs):
        for name, value in attrs:
            if name in ("href", "src") and value:
                self.links.append(value)
            elif name == "id":
                self.ids.add(value)


def load(path):
    """Return (links, anchors) of a Markdown or HTML file."""
    text = path.read_text(encoding="utf-8")
    if path.suffix == ".md":
        text = re.sub(r"^```.*?^```", "", text, flags=re.S | re.M)
    page = Page()
    page.feed(text)
    if path.suffix == ".md":
        page.links += re.findall(r"\]\(([^)\s]+)\)", text)
        for heading in re.findall(r"^#+ (.+)$", text, flags=re.M):
            slug = re.sub(r"[^\w\- ]", "", heading.strip().lower())
            page.ids.add(slug.replace(" ", "-"))
    return page.links, page.ids


files = [*ROOT.glob("*.md"), *ROOT.glob("docs/**/*.md"), *ROOT.glob("docs/**/*.html")]
pages = {f.resolve(): load(f) for f in files}
errors = checked = 0
for source, (links, _) in pages.items():
    for link in links:
        url = urlsplit(link)
        if url.scheme or url.netloc:
            continue
        checked += 1
        target = (source.parent / unquote(url.path)).resolve() if url.path else source
        if not target.exists():
            problem = "missing file"
        elif url.fragment and target in pages and url.fragment not in pages[target][1]:
            problem = "missing anchor"
        else:
            continue
        errors += 1
        print(f"{source.relative_to(ROOT)}: {problem}: {link}")

print(f"{checked} local links checked in {len(pages)} files, {errors} broken")
sys.exit(1 if errors else 0)

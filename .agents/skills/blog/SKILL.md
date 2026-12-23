---
name: Chemical Blog
description: Write, build, review and publish a post on the Chemical blog (chemicallang.com/blog). Use when adding or editing a blog post, restyling the blog, or extending the blog with new posts.
---

# Chemical Blog

The blog is part of the Chemical website, which is the `playground` server
binary. Posts are compiled into it: prose is Markdown rendered by the `#md`
compiler macro at compile time, and the page chrome is `#html`.

## Where things live

| Path | What it is |
|------|------------|
| `src/pages/blog.ch` | Post bodies (`#md`), page functions (`#html`), `blog_css()` |
| `app/main.ch` | Pre-renders each page once and registers its route |
| `src/components/GlobalStyles.ch` | Design tokens, `page_append_style`/`page_append_script` |
| `src/components/Header.ch` / `Footer.ch` | Site nav (both link to `/blog`) |
| `tests/src/pages_test.ch` | Page renderers tests (blog tests live here) |
| `.agents/skills/release/SKILL.md` | Release, deploy and production verification |

`scripts/playground-build-test.sh` still assumes the old monorepo layout; use
the commands below instead.

## Editorial bar

A post ships only when a reader who has never seen Chemical can follow it.

- **One idea per post**, stated in the title. Do not write an overview when a
  deep dive is possible.
- **Open with the problem**, not the feature. The reader should feel the pain
  before they see the fix.
- **Every `chemical`-tagged sample must compile** as a complete function, or
  be wrapped in one. Fragments are allowed but must be fenced without the
  `chemical` tag (e.g. `markdown`, `text`) and labelled as excerpts.
- **Show, then explain.** A short snippet followed by two sentences beats a
  long explanation followed by a snippet.
- **Make claims you can back.** Read the library source before describing an
  API. No invented functions, versions or behavior.
- **No hype stacking.** One precise sentence about what the compiler does is
  worth more than three exclamation marks.
- **Length**: aim for 600-1200 words. End with something the reader can do.
- Check both themes (the site has a theme toggle), alt text on images, and
  that no link is dead.

## Facts you can rely on

Verify in the repo (`chemical/lang/libs`, `chemical/AGENTS.md`,
`.agents/skills/cbi_plugin_api`) when in doubt.

- Chemical is a native, memory-safe systems language with ownership and
  borrow checking. It has no garbage collector today.
- It has two native backends: C through TinyCC (`TCCCompiler`) and LLVM
  (`Compiler`).
- **CBI** means Compiler Binding Interface: compiler plugins that hook into
  the compiler through a C ABI, imported by name.
- `#html`, `#css` and `#md` are CBIs from `html_cbi`, `css_cbi` and `md_cbi`
  (imported in `chemical.mod`), not hardcoded keywords.
- In `#html`: `{expr}` is escaped; `{!expr}` and `@(expr)` splice raw markup.
  In `#md`: `${expr}` is interpolated **raw**.
- This site pre-renders pages at startup and serves the bytes; there is no
  per-request templating.

## Recipe: add a post

1. **Body** - in `src/pages/blog.ch`:
   ```chemical
   func blog_post_body_<slug>() : std::string {
       var page = HtmlPage()
       #md
   ...markdown, starting at column 0...
   #endmd
       return page.toStringHtmlOnly()
   }
   ```
   The CBIs append to a variable named exactly `page`, so keep that name.
   `toStringHtmlOnly()` returns just the fragment; `toString()` returns a full
   document. `#md` is terminated by `#endmd` (unlike `#html { ... }`).

2. **Page** - add `Blog<Slug>Page(page : &mut HtmlPage)` modelled on
   `BlogPostPage`: append `blog_css()` through
   `page_append_style(page, blog_css())`, then the chrome in one `#html`
   block (`{GlobalStyles(page)}`, `{Header(page)}`, the article with
   `@(body)`, `{Footer(page)}`).

3. **Route** - in `app/main.ch`, pre-render once with unique variable names
   (all routes share one scope), and set real head metadata:
   ```chemical
   var post_my_post_page = HtmlPage()
   BlogMyPostPage(&mut post_my_post_page)
   var post_my_post_head = PageHead()
   post_my_post_head.title = "My post title | Chemical"
   post_my_post_head.description = "One sentence matching the post lede."
   post_my_post_head.canonical = "https://chemicallang.com/blog/my-post"
   post_my_post_page.set_head(&post_my_post_head)
   post_my_post_page.appendPngFavicon("/Favicon.png")
   post_my_post_page.set_minify(true)
   var post_my_post_html = std::arc(post_my_post_page.toString())

   srv.router.add("GET", "/blog/my-post", |post_my_post_html|(req) => {
       var res = http::response_html(200u, post_my_post_html.get().to_view())
       res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=60"))
       return res
   });
   ```

4. **Index card** - add an `<a class="post-card" href="/blog/<slug>">` to
   `BlogIndexPage`, with the same date, tag, title and summary as the post.

5. **Tests** - add render tests in `tests/src/pages_test.ch` (see below).

## Metadata

`page.set_head(&PageHead{...})` emits `<title>`, `<meta name="description">`,
`<link rel="canonical">` and optional `noindex` into the real `<head>`.
`toString()` already emits `<html><head>...</head><body>`, so **never write a
`<head>` inside the `#html` body**: it is invalid and crawlers ignore it.
`set_head` replaces its own previous block (last call wins); do not mix it with
`appendTitle` for the same page.

Title, lede, date and tag are duplicated by hand in the page function, the head
metadata and the index card. Keep them identical.

## Gotchas (learned the hard way)

- **`#endmd` terminates the block even inside a fenced code block.** Never
  write the literal terminator in a post; describe it as "the matching
  terminator".
- **`${...}` is a Chemical expression in prose.** In `#md` it is typechecked
  and appended raw (no HTML escaping), unlike `{expr}` in `#html`. Fenced code
  blocks are emitted verbatim, so a literal `${` is safe there; inline code is
  still lexed, so it can error on an unmatched brace. To show it in prose,
  interpolate the dollar sign: `${"$"}{name}`.
- **Inline HTML in `#md` is escaped and shown literally.** `${expr}` is the
  raw escape hatch; never interpolate untrusted input.
- **`#html` treats `{...}` as an expression.** `{expr}` is escaped, `{!expr}`
  and `@(expr)` are raw (and `@(...)` works in attributes too). For a literal
  brace in text use `&#123;`/`&#125;`.
- **Markdown must start at column 0.** Only `#endmd` may be indented. Fenced
  content is captured raw; indentation leaks into every code sample.
- **Check the rendered output, not just the source.** Pages are minified at
  startup: `curl -s localhost:8080/blog | sed 's/></>\\n</g'`.
- **Markdown CSS classes** (style the ones you use): `md-p`; `md-hg md-hN`;
  `md-bold`, `md-italic`, `md-del`; `md-link` (+ `md-autolink`); `md-img`;
  `md-code` (inline) and `md-pre > md-code-block language-<lang>` (fenced);
  `md-ul`/`md-ol`/`md-li`; `md-blockquote` (+ `md-alert md-alert-<type>`,
  `md-alert-title`); `md-hr`; `md-table`/`md-thead`/`md-tbody`/`md-tr`/
  `md-th`/`md-td`; `md-dl`/`md-dt`/`md-dd`; `md-sup`/`md-sub`/`md-ins`/
  `md-mark`; `md-footnote-ref`/`md-footnote-def`/`md-footnote-id`;
  `md-container md-<type>`; `md-task-checkbox`.
- **`blog_css()` is plain CSS text, not a `#css` block.** Nothing checks it at
  compile time; it is minified at runtime and appended through
  `page_append_style`.
- **Headings get no `id`.** `[jump](#section)` links do not work.
- **Routes are exact.** `/blog/` and `/blog/<slug>/` are 404s; link to the
  exact path. `HEAD` is not mapped to `GET` (only `HEAD /` is registered), so
  do not verify with `curl -I`.
- **Images need a route and an upload.** The server only serves `/Favicon.png`
  and `/Logo.png`, and `deploy.sh` uploads only those two PNGs. Use an absolute
  external URL, or add the asset to `src/assets/`, a `serve_asset` route, and
  an upload step in `deploy.sh`.

## Verify locally

```bash
cd sites/playground
mkdir -p build
../../chemical/cmake-build-debug/TCCCompiler chemical.mod --no-cache -o build/playground.exe
./build/playground.exe &     # binds 0.0.0.0:8080, runs until killed
curl -s localhost:8080/blog
curl -s localhost:8080/blog/<slug>
curl -s -o /dev/null -w '%{http_code}\n' localhost:8080/blog/nope   # 404
kill %1                       # kill the old server before rebuilding!
```

To check a snippet, make a scratch module (e.g. under `build/scratch/`):

`chemical.mod`
```
application scratch
source "src"
import cstd
import std
import page
import html_cbi
import css_cbi
import md_cbi
```

`src/main.ch` needs a `main()` and, for `#html`/`#md`, a variable literally
named `page` in scope. Then compile and run it with the compiler above.

Then run the suite (the blog tests are in `tests/src/pages_test.ch`):

```bash
../../chemical/cmake-build-debug/TCCCompiler chemical.mod --test --no-cache -o build/tests.exe
./build/tests.exe
```

Docker-backed tests need the user to be in the `docker` group. The first full
build can take well over 10 minutes; run it in the background.

## Publish

A post ships inside the playground binary, so it needs a **new playground
release** (tags are `v1.x.y`): commit, tag, `gh release create`, wait for the
`pg-*` assets, then `./deploy.sh --use-release --version v1.x.y` and verify in
production. Follow `.agents/skills/release/SKILL.md`. The Chemical version (and
its Docker images) changes only if the compiler changed.

## SEO surface

Today the blog has no sitemap, robots.txt, RSS, Open Graph/Twitter tags or
canonical links beyond `set_head`. If a post should be shareable or
crawlable, add canonical + description via `set_head`, and consider
pre-rendered `/sitemap.xml`, `/robots.txt` and `/blog/feed.xml` routes in
`main.ch`.

## Checklist

- [ ] Post is listed on `/blog`; card title/summary match the post
- [ ] Title/description/date/tag identical in page, head metadata and card
- [ ] Every `chemical` sample compiles (verified in a scratch module)
- [ ] Every factual claim checked against the source
- [ ] No literal `${` in prose, no `#endmd` anywhere in the post
- [ ] `GET /blog` and `GET /blog/<slug>` are 200; unknown slug is 404
- [ ] Blog tests added and passing; local build and suite pass
- [ ] Both themes checked; no dead links; images resolve
- [ ] Released, deployed, and verified in production

// Blog pages.
//
// The blog is compiled into the site binary: the post body is Markdown
// rendered by the `#md` macro at compile time, and the page chrome is
// `#html`. To add a post:
//   1. write its body in a `blog_post_body_<slug>()` function (literal `#md`),
//   2. add a `Blog<Slug>Page`-style page function that calls it,
//   3. pre-render it in app/main.ch and register `/blog/<slug>`,
//   4. add a card to the list in `BlogIndexPage`.
// Routes are exact matches: no trailing slash, and HEAD is not mapped to GET.

func blog_post_body_compiler_is_the_template_engine() : std::string {
    var page = HtmlPage()
    #md
Most web stacks pile up five layers between your source and the browser: a template language, a CSS preprocessor, a bundler, a runtime and a server. Chemical folds the first three into the compiler. HTML, CSS and Markdown are macros it understands, and the expressions inside them are ordinary Chemical code.

Chemical is a native, memory-safe systems language: it compiles to C and manages memory without a garbage collector.

## Markup the compiler understands

Pages are built from ordinary functions:

```chemical
func Greeting(page : &mut HtmlPage) {
    var name = "world"
    #html {
        <section class="card">
            <h1>Hello, {name}!</h1>
        </section>
    }
}
```

The `page` argument is the output sink: `#html` appends to it. `&mut` is a mutable borrow, checked like any other reference.

`#html` is not a string with placeholders in it. The markup is parsed while the program compiles, and `{name}` is a typed expression. Misspell it as `{nmae}` and the compiler stops you with an unresolved identifier at that exact line, before anything runs.

Escaping is the default: `{name}` is HTML-escaped on its way into the page. Raw markup is explicit:

```chemical
func Content(page : &mut HtmlPage, trusted_html : std::string) {
    #html {
        <div class="content">@(trusted_html)</div>
    }
}
```

`@(trusted_html)` is the long spelling of the raw splice `{!trusted_html}`. It marks a value as already-safe markup. That does not make cross-site scripting impossible, but it makes trust something you write down instead of an accident of string concatenation.

## Stylesheets without a pipeline

Styles sit next to the markup they style, in the same function:

```chemical
func Card(page : &mut HtmlPage) {
    #css {
        .card {
            border: 1px solid #1d1d23;
            padding: 24px;
            border-radius: 10px;
        }
    }
    #html {
        <div class="card">Styled by the compiler.</div>
    }
}
```

CSS is parsed while the program compiles, so an invalid declaration is a build error instead of a rendering surprise. No PostCSS, no Sass, no separate asset step.

## Prose is a macro too

This article is written in `#md`, which converts Markdown to HTML at compile time. The body is ordinary Markdown:

```markdown
## A heading
Some **bold** text and a [link](https://chemicallang.com).
```

The Markdown never reaches the deployed binary; only the HTML it produced does. There is no Markdown parser running in production.

## The page you are reading

The page around this post is a Chemical function too, simplified. The body was produced by `#md`; the chrome inserts it with `@(body)`, which is exactly right because `body` is already HTML:

```chemical
func BlogPostPage(page : &mut HtmlPage) {
    var body = "<p>already rendered HTML</p>"
    #html {
        <article class="article">
            <h1>Your compiler is the template engine</h1>
            <div class="article-body">@(body)</div>
        </article>
    }
}
```

## Why this makes life easier

- **One language for the server and the pages.** The server, the markup, the styles and the prose are Chemical; the little JavaScript left is a theme toggle.
- **Errors happen at compile time.** A broken tag, a missing variable or an invalid selector is caught before you deploy.
- **One binary to ship.** This site is a single executable and two PNG files: no `node_modules`, no lockfile, no JavaScript toolchain.
- **Fast by construction.** Pages are rendered once when the server starts, then served as bytes.

## The macros are libraries

`#html`, `#css` and `#md` are not keywords baked into the compiler. They are CBIs (Compiler Binding Interfaces): compiler plugins, imported by name. In `chemical.mod` you import the ones you want:

```text
import html_cbi
import css_cbi
import md_cbi
```

A DSL for your own domain can be a compiler plugin. It gets the same type checking and the same error reporting as the syntax that ships with the language.

That is what it means for the compiler to be the template engine: the template language is the language itself, and its tags are libraries you can import, or write.

## Try it

You can try Chemical from your browser, with nothing to install: [open the playground](/playground). The editor runs in the browser; compilation happens on the server. Every example is safe code (no `unsafe` blocks), covering strings, files, HTTP, crypto and more.
#endmd
    return page.toStringHtmlOnly()
}

func blog_post_body_memory_safety_without_a_runtime() : std::string {
    var page = HtmlPage()
    #md
Most memory-safety bugs do not look dangerous when you write them. A pointer to a string that was reallocated, a reference to a local that died when its function returned, two threads writing the same value: each line looks ordinary, compiles cleanly, and fails later, somewhere else.

Garbage collectors remove a class of these bugs, at the cost of a runtime that traces and pauses your program. Chemical takes a different route. It is a native systems language with ownership and borrow checking in the compiler. It compiles to C and native code, has no garbage collector today and no hidden memory-safety runtime. The checks happen before the program runs.

That only works if the compiler actually catches the dangerous shapes. A borrow checker that accepts a dangling reference is worse than none, because it tells you the code is safe. Recent work on `main` closed several soundness gaps: programs the previous compiler accepted are now rejected, on both the TinyCC and LLVM backends. At the same time, precision work keeps ordinary safe patterns compiling.

## Bugs that used to compile

Here is a small program that used to pass. It takes a view of a `string`, mutates the owner, then reads the view:

```text
using std::string

struct W {
    var v : std::string_view
}

public func main() : int {
    var s = string("hello")
    var w = W { v : s.to_view() }
    s.append('x')
    return w.v.size() as int
}
```

A `string_view` is only a pointer and a length. If appending reallocates the buffer, `w.v` points at freed memory. Chemical now rejects this with `SAFE-BORROW-001`: the mutable borrow of `s` conflicts with the live borrow held inside the struct field. The same rule covers arrays of views and `mut_span` fields.

The next one is a classic dead-frame escape:

```text
func leak(slot : &mut &mut int) {
    var x : int = 1
    *slot = &mut x
}
```

`x` lives in `leak`'s frame. Storing `&mut x` through `slot` hands the caller a reference that dangles the moment `leak` returns. The compiler now rejects it with `SAFE-LIFE-001` ("storing a reference to a local into caller storage escapes its lifetime").

References chosen by a branch need the same care. This excerpt used to compile:

```text
var r = if(cond()) &mut a else &mut b
var m = &mut a
*m = 3
return *r
```

The result `r` may borrow either `a` or `b`, so both loans stay live until `r`'s last use. Mutating `a` while `r` is live is now rejected with `SAFE-BORROW-001`. Read through `r` before mutating `a`, and the loan ends at the last use, so the safe version still compiles.

## Keeping safe code accepted

Rejecting more is only half the job. A checker that rejects everything safe is easy to write and useless. The same changes added precision so common patterns stay accepted, including scoped tasks that are joined before their captures are touched again:

```chemical
public func main() : int {
    var x = 0
    std::concurrency.scope(|&mut x|(s : &mut std::concurrency.Scope) => {
        var t = s.spawn(|&mut x|() => { *x = *x + 1 })
        t.join()
        *x = *x + 10
    })
    if(x != 11) { return 1 }
    return 0
}
```

The scope owns the worker; `join()` waits for it. Once `t.join()` returns, the task no longer borrows `x`, so the body can mutate `x` again. The value-returning helper produces a `ScopedTask<int>`, and the same join rule applies. Before the join, touching `x` is still rejected with `SAFE-SCOPED-002`: a live task still captures it. Unknown callbacks, indirect calls, escaped task handles, conditional joins and loop-carried handles also remain rejected, conservatively.

Fields get the same treatment. Sibling fields of a struct are disjoint, so one worker can borrow `pair.a` while the surrounding body mutates `pair.b`:

```chemical
struct Pair {
    var a : int
    var b : int
}

public func main() : int {
    var pair = Pair { a : 1, b : 2 }
    std::concurrency.scope(|&mut pair|(s : &mut std::concurrency.Scope) => {
        std::concurrency.scoped_spawn_closure_mut(s, ||(v : &mut int) => {
            *v = *v + 1
        }, &mut pair.a)
        pair.b = pair.b + 2
    })
    if(pair.a != 2 || pair.b != 4) { return 2 }
    return 0
}
```

Indices, pointer arithmetic, casts and unknown bases still fall back to conservative rules.

## What this does and does not mean

Compile-time safety is a discipline, not a magic switch. Chemical's standard library and runtime internals still contain `unsafe` code, carefully audited; the checker keeps that surface small and pushes ordinary code to safe constructs. The goal is not "all unsafe is gone", it is that unsafe is explicit and rare.

Some limits are deliberate. Legacy lifetime syntax remains accepted, and removing it is gated until its replacement is proven safer, simpler and at least as fast. Conservative rejections remain for patterns the compiler cannot yet prove safe. And these fixes are on `main`; they will ship in the next compiler release. No new release has shipped with them yet.

If you want to try it, [open the playground](/playground) and write a small program, or read the source on [GitHub](https://github.com/chemicallang/chemical) and the language documentation at [docs.chemicallang.com](https://docs.chemicallang.com).
#endmd
    return page.toStringHtmlOnly()
}

func BlogIndexPage(page : &mut HtmlPage) {
    page_append_style(page, blog_css())
    #html {
        <div>
            {GlobalStyles(page)}
            {Header(page)}
            <main class="blog-main">
                <div class="container">
                    <div class="blog-hero">
                        <div class="kicker">The Chemical Blog</div>
                        <h1 class="blog-title">Notes from the compiler.</h1>
                        <p class="blog-lede">Deep dives, small discoveries, and things we built with Chemical.</p>
                    </div>
                    <div class="post-list">
                        <a class="post-card" href="/blog/compiler-is-the-template-engine">
                            <div class="post-meta"><span>2026-12-23</span><span class="post-tag">language design</span></div>
                            <h2>Your compiler is the template engine</h2>
                            <p>How HTML, CSS and Markdown became compiler macros, and why this blog has no template language, no bundler and no runtime parser.</p>
                            <span class="post-read">Read the post &#8594;</span>
                        </a>
                        <a class="post-card" href="/blog/memory-safety-without-a-runtime">
                            <div class="post-meta"><span>2026-12-30</span><span class="post-tag">memory safety</span></div>
                            <h2>Memory Safety Without a Runtime</h2>
                            <p>How Chemical rejects dangling pointers, dead-stack escapes and overlapping worker captures at compile time, without a garbage collector or hidden safety runtime.</p>
                            <span class="post-read">Read the post &#8594;</span>
                        </a>
                    </div>
                </div>
            </main>
            {Footer(page)}
        </div>
    }
}

func BlogPostPage(page : &mut HtmlPage) {
    var body = blog_post_body_compiler_is_the_template_engine()
    page_append_style(page, blog_css())
    #html {
        <div>
            {GlobalStyles(page)}
            {Header(page)}
            <main class="blog-main">
                <div class="container">
                    <article class="article">
                        <div class="post-meta"><span>2026-12-23</span><span class="post-tag">language design</span></div>
                        <h1 class="article-title">Your compiler is the template engine</h1>
                        <p class="article-lede">No template language, no bundler, no runtime parser: the compiler already knows HTML, CSS and Markdown.</p>
                        <div class="article-body">@(body)</div>
                        <div class="article-foot">
                            <a href="/blog" class="article-back">&#8592; All posts</a>
                        </div>
                    </article>
                </div>
            </main>
            {Footer(page)}
        </div>
    }
}

func BlogMemorySafetyWithoutARuntimePage(page : &mut HtmlPage) {
    var body = blog_post_body_memory_safety_without_a_runtime()
    page_append_style(page, blog_css())
    #html {
        <div>
            {GlobalStyles(page)}
            {Header(page)}
            <main class="blog-main">
                <div class="container">
                    <article class="article">
                        <div class="post-meta"><span>2026-12-30</span><span class="post-tag">memory safety</span></div>
                        <h1 class="article-title">Memory Safety Without a Runtime</h1>
                        <p class="article-lede">How Chemical rejects dangling pointers, dead-stack escapes and overlapping worker captures at compile time, without a garbage collector or hidden safety runtime.</p>
                        <div class="article-body">@(body)</div>
                        <div class="article-foot">
                            <a href="/blog" class="article-back">&#8592; All posts</a>
                        </div>
                    </article>
                </div>
            </main>
            {Footer(page)}
        </div>
    }
}

func blog_css() : std::string {
    return """
        .blog-main { padding: 72px 0 96px; }
        .blog-hero { padding: 24px 0 56px; border-bottom: 1px solid var(--line); margin-bottom: 48px; }
        .blog-title { font-size: clamp(2.2rem, 4.6vw, 3.2rem); letter-spacing: -0.03em; margin: 18px 0 0; }
        .blog-lede { color: var(--text-secondary); font-size: 1.1rem; line-height: 1.7; max-width: 560px; margin: 16px 0 0; }

        .post-list { display: grid; gap: 20px; }
        .post-card {
            display: block; padding: 30px 32px;
            background: var(--bg-elevated);
            border: 1px solid var(--line);
            border-radius: var(--radius);
            transition: border-color 0.2s var(--ease), transform 0.2s var(--ease);
        }
        .post-card:hover { border-color: var(--line-strong); transform: translateY(-2px); }
        .post-card h2 { font-size: 1.45rem; letter-spacing: -0.01em; margin: 12px 0 10px; color: var(--text); }
        .post-card p { color: var(--text-secondary); line-height: 1.65; margin: 0; }
        .post-meta {
            display: flex; align-items: center; gap: 14px;
            font-family: var(--font-mono); font-size: 0.72rem;
            color: var(--text-dim); text-transform: uppercase; letter-spacing: 0.08em;
        }
        .post-tag { color: var(--accent); border: 1px solid var(--accent-dim); background: var(--accent-dim); border-radius: 999px; padding: 2px 10px; }
        .post-read { display: inline-block; margin-top: 20px; font-family: var(--font-mono); font-size: 0.8rem; color: var(--accent); }

        .article { max-width: 760px; margin: 0 auto; }
        .article-title { font-size: clamp(2rem, 4vw, 2.9rem); letter-spacing: -0.03em; margin: 16px 0 0; }
        .article-lede { color: var(--text-secondary); font-size: 1.15rem; line-height: 1.7; margin: 18px 0 0; }
        .article-body { margin-top: 44px; }
        .article-foot { margin-top: 56px; padding-top: 24px; border-top: 1px solid var(--line); }
        .article-back { font-family: var(--font-mono); font-size: 0.85rem; color: var(--accent); }

        .article-body p, .article-body li { color: var(--text-secondary); line-height: 1.8; }
        .article-body h2 { font-size: 1.6rem; letter-spacing: -0.02em; margin: 44px 0 14px; padding-top: 4px; }
        .article-body h3 { font-size: 1.2rem; margin: 32px 0 10px; }
        .article-body ul, .article-body ol { padding-left: 22px; }
        .article-body li { margin: 6px 0; }
        .article-body a { color: var(--accent); }
        .article-body strong { color: var(--text); }
        .article-body code { font-family: var(--font-mono); }
        .article-body code.md-code {
            font-size: 0.86em;
            background: var(--bg-inset); border: 1px solid var(--line);
            border-radius: 4px; padding: 1px 6px; color: var(--text);
        }
        .article-body pre.md-pre {
            background: var(--bg-inset); border: 1px solid var(--line);
            border-radius: var(--radius); padding: 18px 20px;
            overflow-x: auto; margin: 22px 0;
        }
        .article-body pre.md-pre code {
            background: none; border: 0; padding: 0; font-size: 0.86rem; line-height: 1.65;
        }
        .article-body blockquote.md-blockquote {
            margin: 22px 0; padding: 4px 18px; border-left: 2px solid var(--accent);
            color: var(--text-secondary);
        }
        .article-body table.md-table { width: 100%; border-collapse: collapse; margin: 22px 0; }
        .article-body .md-th, .article-body .md-td { border: 1px solid var(--line); padding: 8px 12px; text-align: left; }
        .article-body hr.md-hr { border: 0; border-top: 1px solid var(--line); margin: 36px 0; }
        @media (max-width: 640px) {
            .post-card { padding: 22px; }
            .blog-main { padding: 48px 0 72px; }
        }
    """
}

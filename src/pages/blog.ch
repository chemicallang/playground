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

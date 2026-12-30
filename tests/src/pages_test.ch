// Tests for the SSR page renderers: src/pages/index.ch (MainPage) and
// src/pages/playground.ch (PlaygroundPage). These build the full HtmlPage the
// same way src/app/main.ch does, then assert on the rendered HTML.
using std::string
using std::string_view

func render_main_page() : std::string {
    var page = HtmlPage()
    MainPage(&mut page)
    page.appendTitle("Chemical | Programming Language")
    page.appendPngFavicon("Favicon.png")
    return page.toString()
}

func render_playground_page() : std::string {
    var page = HtmlPage()
    PlaygroundPage(&mut page)
    page.appendTitle("Playground | Chemical")
    page.appendPngFavicon("Favicon.png")
    return page.toString()
}

@test
public func test_main_page_renders_non_empty(env : &mut TestEnv) {
    var html = render_main_page()
    if (html.size() < 500) { env.error("main page html suspiciously small") }
}

@test
public func test_main_page_has_basic_document(env : &mut TestEnv) {
    var html = render_main_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("<html")) == std::NPOS) { env.error("main page missing <html>") }
    if (view.find_or_npos(std::string_view("</html>")) == std::NPOS) { env.error("main page missing </html>") }
    if (view.find_or_npos(std::string_view("<body")) == std::NPOS) { env.error("main page missing <body>") }
}

@test
public func test_main_page_title(env : &mut TestEnv) {
    var html = render_main_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("Chemical | Programming Language")) == std::NPOS) { env.error("main page title missing") }
}

@test
public func test_main_page_hero_and_cta(env : &mut TestEnv) {
    var html = render_main_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("Systems programming")) == std::NPOS) { env.error("hero heading missing") }
    if (view.find_or_npos(std::string_view("href=\"/playground\"")) == std::NPOS) { env.error("playground CTA link missing") }
    if (view.find_or_npos(std::string_view("chemicallang.com/install.sh")) == std::NPOS) { env.error("install command missing") }
    if (view.find_or_npos(std::string_view("code-window")) == std::NPOS) { env.error("hero code showcase missing") }
    if (view.find_or_npos(std::string_view("install-tab")) == std::NPOS) { env.error("install tabs missing") }
    if (view.find_or_npos(std::string_view("selectInstallTab")) == std::NPOS) { env.error("install tab switching logic missing") }
}

@test
public func test_main_page_download_section(env : &mut TestEnv) {
    var html = render_main_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("github.com/chemicallang/chemical/releases")) == std::NPOS) { env.error("release download links missing") }
    if (view.find_or_npos(std::string_view("Windows")) == std::NPOS || view.find_or_npos(std::string_view("Linux")) == std::NPOS || view.find_or_npos(std::string_view("macOS")) == std::NPOS) {
        env.error("OS download cards missing")
    }
}

@test
public func test_playground_page_renders_non_empty(env : &mut TestEnv) {
    var html = render_playground_page()
    if (html.size() < 500) { env.error("playground page html suspiciously small") }
}

@test
public func test_playground_page_title(env : &mut TestEnv) {
    var html = render_playground_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("Playground | Chemical")) == std::NPOS) { env.error("playground page title missing") }
}

@test
public func test_playground_page_editor_elements(env : &mut TestEnv) {
    var html = render_playground_page()
    var view = html.to_view()
    // ids the client script and /submit endpoint depend on
    if (view.find_or_npos(std::string_view("id=\"editor-container\"")) == std::NPOS) { env.error("editor container missing") }
    if (view.find_or_npos(std::string_view("id=\"submit-btn\"")) == std::NPOS) { env.error("submit button missing") }
    if (view.find_or_npos(std::string_view("id=\"error-box\"")) == std::NPOS) { env.error("error box missing") }
    if (view.find_or_npos(std::string_view("id=\"examples\"")) == std::NPOS) { env.error("examples dropdown missing") }
}

@test
public func test_playground_page_submit_flow_wiring(env : &mut TestEnv) {
    var html = render_playground_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("fetch(\"/submit\"")) == std::NPOS) { env.error("client script must POST to /submit") }
    if (view.find_or_npos(std::string_view("main-file-btn")) == std::NPOS || view.find_or_npos(std::string_view("mod-file-btn")) == std::NPOS) {
        env.error("editor file tab buttons missing")
    }
}

@test
public func test_playground_compilation_sets_examples(env : &mut TestEnv) {
    // the example sets embedded as string literals must remain intact
    var str_list = getStrListMapCompSet()
    if (str_list.main == null || str_list.mod == null) { env.error("string/map example set must carry main+mod sources") }
    var sv = unsafe(std::string_view(str_list.main, strlen(str_list.main)))
    if (sv.find_or_npos(std::string_view("func main")) == std::NPOS) { env.error("string example main source missing") }

    var exprs = getExprStrCompSet()
    if (exprs.main == null) { env.error("expressive string example set must carry main source") }

    var comps = getComponentsCompSet()
    if (comps.main == null) { env.error("components example set must carry main source") }

    var langs = getEmbeddedLangsCompSet()
    if (langs.main == null) { env.error("embedded langs example set must carry main source") }
}

func render_blog_index_page() : std::string {
    var page = HtmlPage()
    BlogIndexPage(&mut page)
    page.appendTitle("Blog | Chemical")
    return page.toString()
}

func render_blog_post_page() : std::string {
    var page = HtmlPage()
    BlogPostPage(&mut page)
    page.appendTitle("Your compiler is the template engine | Chemical")
    return page.toString()
}

@test
public func test_blog_index_lists_the_post(env : &mut TestEnv) {
    var html = render_blog_index_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("href=\"/blog/compiler-is-the-template-engine\"")) == std::NPOS) { env.error("blog index is missing the post card link") }
    if (view.find_or_npos(std::string_view("Your compiler is the template engine")) == std::NPOS) { env.error("blog index is missing the post title") }
}

@test
public func test_blog_post_renders_markdown(env : &mut TestEnv) {
    var html = render_blog_post_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("<p class=\"md-p\">")) == std::NPOS) { env.error("post body is not rendered markdown") }
    if (view.find_or_npos(std::string_view("<pre class=\"md-pre\">")) == std::NPOS) { env.error("post is missing a fenced code block") }
    if (view.find_or_npos(std::string_view("<h2 class=\"md-hg md-h2\">")) == std::NPOS) { env.error("post is missing markdown headings") }
    // late content proves the #md block was not truncated early
    if (view.find_or_npos(std::string_view("Why this makes life easier")) == std::NPOS) { env.error("post body looks truncated (late section missing)") }
    if (view.find_or_npos(std::string_view("#endmd")) != std::NPOS) { env.error("raw #endmd leaked into the rendered post") }
}

@test
public func test_blog_post_escapes_sample_markup(env : &mut TestEnv) {
    // code samples must be escaped inside <pre>, not injected as live markup
    var html = render_blog_post_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("<section class=\"card\">")) != std::NPOS) { env.error("sample markup leaked into the page unescaped") }
    if (view.find_or_npos(std::string_view("&lt;section")) == std::NPOS) { env.error("escaped sample markup missing") }
}

func render_blog_memory_post_page() : std::string {
    var page = HtmlPage()
    BlogMemorySafetyWithoutARuntimePage(&mut page)
    page.appendTitle("Memory Safety Without a Runtime | Chemical")
    return page.toString()
}

@test
public func test_blog_index_lists_memory_safety_post(env : &mut TestEnv) {
    var html = render_blog_index_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("href=\"/blog/memory-safety-without-a-runtime\"")) == std::NPOS) { env.error("blog index is missing the memory safety post card link") }
    if (view.find_or_npos(std::string_view("Memory Safety Without a Runtime")) == std::NPOS) { env.error("blog index is missing the memory safety post title") }
    if (view.find_or_npos(std::string_view("2026-12-30")) == std::NPOS) { env.error("blog index is missing the memory safety post date") }
    if (view.find_or_npos(std::string_view("memory safety")) == std::NPOS) { env.error("blog index is missing the memory safety tag") }
    if (view.find_or_npos(std::string_view("How Chemical rejects dangling pointers, dead-stack escapes and overlapping worker captures at compile time, without a garbage collector or hidden safety runtime.")) == std::NPOS) { env.error("blog index is missing the memory safety post summary") }
}

@test
public func test_blog_memory_post_renders_markdown(env : &mut TestEnv) {
    var html = render_blog_memory_post_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("<p class=\"md-p\">")) == std::NPOS) { env.error("memory post body is not rendered markdown") }
    if (view.find_or_npos(std::string_view("<pre class=\"md-pre\">")) == std::NPOS) { env.error("memory post is missing a fenced code block") }
    if (view.find_or_npos(std::string_view("language-chemical")) == std::NPOS) { env.error("memory post is missing a chemical code fence") }
    if (view.find_or_npos(std::string_view("language-text")) == std::NPOS) { env.error("memory post is missing a text code fence") }
    if (view.find_or_npos(std::string_view("<h2 class=\"md-hg md-h2\">")) == std::NPOS) { env.error("memory post is missing markdown headings") }
    // late content proves the #md block was not truncated early
    if (view.find_or_npos(std::string_view("What this does and does not mean")) == std::NPOS) { env.error("memory post body looks truncated (late section missing)") }
    if (view.find_or_npos(std::string_view("No new release has shipped with them yet.")) == std::NPOS) { env.error("memory post late honesty note missing") }
    if (view.find_or_npos(std::string_view("#endmd")) != std::NPOS) { env.error("raw markdown terminator leaked into the rendered memory post") }
}

@test
public func test_blog_memory_post_escapes_sample_markup(env : &mut TestEnv) {
    // code samples must be escaped inside <pre>, not injected as live markup
    var html = render_blog_memory_post_page()
    var view = html.to_view()
    if (view.find_or_npos(std::string_view("*slot = &amp;mut x")) == std::NPOS) { env.error("escaped sample markup missing") }
    if (view.find_or_npos(std::string_view("&lt;int&gt;")) == std::NPOS) { env.error("escaped generic type markup missing") }
    if (view.find_or_npos(std::string_view("<int>")) != std::NPOS) { env.error("generic type markup leaked unescaped") }
}

@test
public func test_playground_examples_are_safe(env : &mut TestEnv) {
    // every embedded playground example must avoid `unsafe`
    var sets : [17]CompilationSet = [
        getStrListMapCompSet(), getExprStrCompSet(), getEmbeddedLangsCompSet(),
        getComponentsCompSet(), getFileopsSet(), getTimetellerSet(), getJsnSet(),
        getUuidgenSet(), getHashpassSet(), getFetchrSet(), getEnvbeeSet(),
        getRunprocSet(), getPathwaysSet(), getDigestSet(), getShrinkitSet(),
        getHexitSet(), getDocsmithSet()
    ]
    for(var i = 0u; i < 17u; i++) {
        if (sets[i].main == null) { env.error("example set has a null main source"); continue; }
        var sv = unsafe(std::string_view(sets[i].main, strlen(sets[i].main)))
        if (sv.find_or_npos(std::string_view("unsafe")) != std::NPOS) { env.error("example contains unsafe") }
    }
}

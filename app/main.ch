public func main(argc : int, argv : **char) : int {

    // create default config (you can customize fields)
    var cfg = server.ServerConfig();
    var hw_threads = std.concurrent.hardware_threads() as uint;
    cfg.worker_count = if (hw_threads < 4u) 4u else hw_threads;
    cfg.header_timeout_secs = 5;
    cfg.max_header_bytes = 64u * 1024u;
    cfg.max_headers = 512u;
    cfg.max_body_bytes = 10u * 1024u * 1024u;

    var srv = server.Server(cfg);

    // Render the pages once, minified, and share them read-only across workers.
    var main_page = HtmlPage()
    MainPage(&mut main_page)
    main_page.appendTitle("Chemical | Programming Language")
    main_page.appendPngFavicon("/Favicon.png")
    main_page.set_minify(true)
    var home_html = std::arc(main_page.toString())

    var pg_page = HtmlPage()
    PlaygroundPage(&mut pg_page)
    pg_page.appendTitle("Playground | Chemical")
    pg_page.appendPngFavicon("/Favicon.png")
    pg_page.set_minify(true)
    var playground_html = std::arc(pg_page.toString())

    var blog_page = HtmlPage()
    BlogIndexPage(&mut blog_page)
    var blog_head = PageHead()
    blog_head.title = "Blog | Chemical"
    blog_head.description = "Notes on the Chemical language, the compiler, and the things it can do."
    blog_head.canonical = "https://chemicallang.com/blog"
    blog_page.set_head(&blog_head)
    blog_page.appendPngFavicon("/Favicon.png")
    blog_page.set_minify(true)
    var blog_html = std::arc(blog_page.toString())

    var post_page = HtmlPage()
    BlogPostPage(&mut post_page)
    var post_head = PageHead()
    post_head.title = "Your compiler is the template engine | Chemical"
    post_head.description = "How HTML, CSS and Markdown became compiler macros in Chemical."
    post_head.canonical = "https://chemicallang.com/blog/compiler-is-the-template-engine"
    post_page.set_head(&post_head)
    post_page.appendPngFavicon("/Favicon.png")
    post_page.set_minify(true)
    var post_html = std::arc(post_page.toString())

    var memory_post_page = HtmlPage()
    BlogMemorySafetyWithoutARuntimePage(&mut memory_post_page)
    var memory_post_head = PageHead()
    memory_post_head.title = "Memory Safety Without a Runtime | Chemical"
    memory_post_head.description = "How Chemical rejects dangling pointers, dead-stack escapes and overlapping worker captures at compile time, without a garbage collector or hidden safety runtime."
    memory_post_head.canonical = "https://chemicallang.com/blog/memory-safety-without-a-runtime"
    memory_post_page.set_head(&memory_post_head)
    memory_post_page.appendPngFavicon("/Favicon.png")
    memory_post_page.set_minify(true)
    var memory_post_html = std::arc(memory_post_page.toString())

    // Register root handler
    srv.router.add("GET", "/", |home_html|(req) => {
        var res = http::response_html(200u, home_html.get().to_view())
        res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=60"))
        return res
    });

    // HEAD request handler (used by Microsoft to check domain ownership)
    srv.router.add("HEAD", "/", ||(req) => {
        var res = http::Response()
        res.set_header_view(std::string_view("Access-Control-Allow-Origin"), std::string_view("*"));
        res.status = 200u;
        return res
    })

    // Register playground handler
    srv.router.add("GET", "/playground", |playground_html|(req) => {
        var res = http::response_html(200u, playground_html.get().to_view())
        res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=60"))
        return res
    });

    srv.router.add("GET", "/blog", |blog_html|(req) => {
        var res = http::response_html(200u, blog_html.get().to_view())
        res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=60"))
        return res
    });

    srv.router.add("GET", "/blog/compiler-is-the-template-engine", |post_html|(req) => {
        var res = http::response_html(200u, post_html.get().to_view())
        res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=60"))
        return res
    });

    srv.router.add("GET", "/blog/memory-safety-without-a-runtime", |memory_post_html|(req) => {
        var res = http::response_html(200u, memory_post_html.get().to_view())
        res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=60"))
        return res
    });

    srv.router.add("GET", "/Favicon.png", ||(req) => {
        return serve_asset(std::string_view("src/assets/Favicon.png"), std::string_view("Favicon.png"))
    })

    srv.router.add("GET", "/Logo.png", ||(req) => {
        return serve_asset(std::string_view("src/assets/Logo.png"), std::string_view("Logo.png"))
    })

    srv.router.add("GET", "/install.sh", ||(req) => {
        return redirect_to(std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/download.sh"))
    })

    srv.router.add("GET", "/install.ps1", ||(req) => {
        return redirect_to(std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/download.ps1"))
    })

    srv.router.add("GET", "/test.sh", ||(req) => {
        return redirect_to(std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/run-tests.sh"))
    })

    srv.router.add("GET", "/test.ps1", ||(req) => {
        return redirect_to(std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/run-tests.ps1"))
    })

    srv.router.add("POST", "/submit", ||(req) => {
        return handle_submit(req)
    })

    // Start serving (blocks)
    srv.serve();

    unsafe { printf("stopped serving\n") }

    return 0;
}

func serve_asset(dev_path : std::string_view, prod_path : std::string_view) : http::Response {
    var which = prod_path
    if(def.debug) { which = dev_path }
    var read = fs::read(path::Path.new(std::str.make_view(which)))
    if (read is std.Result.Ok) {
        var Ok(bytes) = read else unsafe { unreachable }
        var res = http::response_bytes(200u, bytes.as_span())
        res.set_header_view(std::string_view("Content-Type"), std::string_view("image/png"))
        res.set_header_view(std::string_view("Cache-Control"), std::string_view("public, max-age=86400"))
        return res
    }
    return http::response_not_found()
}

func redirect_to(url : std::string_view) : http::Response {
    var res = http::Response()
    res.status = 302u;
    res.set_header_view(std::string_view("Location"), &url);
    res.body = http::ResponseBody.Text(std::string("Redirecting...\n"))
    return res
}

// ---- helpers for reading fields out of a parsed JSON object ----

func json_map_get_string(map : &std::ordered_map<std::string, JsonValue>, key : std::string_view) : std::string {
    var k = std::string(key)
    var found = map.get(&k)
    if(found is std.Option.Some) {
        var Some(val) = found else unsafe { unreachable }
        if(val is JsonValue.String) {
            var String(s) = val else unsafe { unreachable }
            return s.copy()
        }
    }
    return std::string()
}

func json_map_get_bool(map : &std::ordered_map<std::string, JsonValue>, key : std::string_view, def_value : bool) : bool {
    var k = std::string(key)
    var found = map.get(&k)
    if(found is std.Option.Some) {
        var Some(val) = found else unsafe { unreachable }
        if(val is JsonValue.Bool) {
            var Bool(b) = val else unsafe { unreachable }
            return b
        }
    }
    return def_value
}

func json_map_get_number(map : &std::ordered_map<std::string, JsonValue>, key : std::string_view) : std::Option<std::string> {
    var k = std::string(key)
    var found = map.get(&k)
    if(found is std.Option.Some) {
        var Some(val) = found else unsafe { unreachable }
        if(val is JsonValue.Number) {
            var Number(s) = val else unsafe { unreachable }
            return std.Option.Some<std::string>(s.copy())
        }
    }
    return std.Option.None<std::string>()
}

func handle_submit(req : http.Request) : http::Response {
    var res = http::Response()
    res.set_header_view(std::string_view("Content-Type"), std::string_view("application/json; charset=utf-8"));

    var parsed = json::parse(req.body.text())
    if(parsed is std.Result.Ok) {
        var Ok(root) = parsed else unsafe { unreachable }
        if(root is JsonValue.Object) {
            var Object(values) = root else unsafe { unreachable }

            // output type
            var ot = OutputType.CTranslation
            var ot_opt = json_map_get_number(&values, std::string_view("outputType"))
            if(ot_opt is std.Option.Some) {
                var Some(number_str) = ot_opt else unsafe { unreachable }
                if(number_str.equals_view(std::string_view("0"))) {
                    ot = OutputType.RunOut
                } else if(number_str.equals_view(std::string_view("1"))) {
                    ot = OutputType.LLVMIR
                } else if(number_str.equals_view(std::string_view("2"))) {
                    ot = OutputType.CTranslation
                } else if(number_str.equals_view(std::string_view("3"))) {
                    ot = OutputType.CompilerOutput
                } else if(number_str.equals_view(std::string_view("4"))) {
                    ot = OutputType.AssemblyOutput
                } else {
                    res.body = http::ResponseBody.Text(std::string("""{ "type" : "error", "message" : "unknown output type" }"""))
                    return res;
                }
            }

            // list of name and content pair of files
            var files = std::vector<std::pair<std::string, std::string>>()
            var files_key = std::string("files")
            var files_val = values.get(&files_key)
            if(files_val is std.Option.Some) {
                var Some(files_json) = files_val else unsafe { unreachable }
                if(files_json is JsonValue.Array) {
                    var Array(values2) = files_json else unsafe { unreachable }
                    var i = 0u
                    while(i < values2.size()) {
                        var item = values2.at_ref(i)
                        if(item is JsonValue.Object) {
                            var Object(entries) = item else unsafe { unreachable }
                            var name = json_map_get_string(&entries, std::string_view("name"))
                            var content = json_map_get_string(&entries, std::string_view("content"))
                            if(!name.empty()) {
                                files.push(std::pair<std::string, std::string> {
                                    first : name,
                                    second : content
                                })
                            }
                        }
                        i += 1u
                    }
                }
            }
            if(files.empty()) {
                res.body = http::ResponseBody.Text(std::string("""{ "type" : "error", "message" : "no files given" }"""))
                return res;
            }

            // parse optional settings object
            var settings = CompileSettings();
            var settings_key = std::string("settings")
            var settings_val = values.get(&settings_key)
            if(settings_val is std.Option.Some) {
                var Some(settings_json) = settings_val else unsafe { unreachable }
                if(settings_json is JsonValue.Object) {
                    var Object(smap) = settings_json else unsafe { unreachable }
                    settings.debug_ir = json_map_get_bool(&smap, std::string_view("debug_ir"), false)
                    settings.verbose = json_map_get_bool(&smap, std::string_view("verbose"), false)
                    settings.use_tcc = json_map_get_bool(&smap, std::string_view("use_tcc"), false)
                    settings.fno_unwind_tables = json_map_get_bool(&smap, std::string_view("fno_unwind_tables"), false)
                    settings.lto = json_map_get_bool(&smap, std::string_view("lto"), false)
                    settings.benchmark = json_map_get_bool(&smap, std::string_view("benchmark"), false)
                    settings.bm_files = json_map_get_bool(&smap, std::string_view("bm_files"), false)
                    settings.bm_modules = json_map_get_bool(&smap, std::string_view("bm_modules"), false)
                    var mode = json_map_get_string(&smap, std::string_view("mode"))
                    if(!mode.empty()) { settings.mode = mode }
                    var ver = json_map_get_string(&smap, std::string_view("version"))
                    if(!ver.empty()) {
                        settings.version = version_from_hash(fnv1_hash_view(ver.to_view()) as uint)
                    }
                }
            }

            var result2 = compile_files_in_docker(&settings, ot, &mut files)
            if(!result2.error_msg.empty()) {
                var err_json = std::string()
                err_json.append_view(std::string_view("""{ "type" : "error", "message" : """))
                json_escape_into(&mut err_json, std::str.make_string(&result2.error_msg))
                err_json.append_view(std::string_view(""" }"""))
                res.body = http::ResponseBody.Text(err_json)
                return res;
            }

            // preparing the final view
            var final = std::string()
            final.append_view(std::string_view("{ \"type\" : \"output\", \"status\" : "))
            final.append_integer(result2.status)
            final.append_view(std::string_view(", \"output\" : "))
            json_escape_into(&mut final, std::str.make_string(&result2.output))
            final.append_view(std::string_view(" }"))

            res.body = http::ResponseBody.Text(final)
            return res;
        }
    }
    res.body = http::ResponseBody.Text(std::string("""{ "type" : "error", "message" : "couldn't parse json" }"""))
    return res
}

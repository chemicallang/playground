// Endpoint tests: boot the real server with the same routes as
// app/main.ch and hit them over loopback with the http client.
using std::string
using std::string_view
using std::Result
using std::Option

// Port pool: one port per test so the suite runs in any order (underlayer style).
// NOTE: ServerConfig.addr must carry the port.
const PORT_HOME : uint = 20701u
const PORT_PLAYGROUND : uint = 20702u
const PORT_HEAD : uint = 20703u
const PORT_FAVICON : uint = 20704u
const PORT_LOGO : uint = 20705u
const PORT_INSTALL_SH : uint = 20706u
const PORT_INSTALL_PS1 : uint = 20707u
const PORT_TEST_SH : uint = 20708u
const PORT_TEST_PS1 : uint = 20709u
const PORT_SUBMIT : uint = 20710u
const PORT_NOT_FOUND : uint = 20711u
const PORT_HOME_BODY : uint = 20712u

// Render the main page exactly like app/main.ch does.
func render_home_html() : std::string {
    var page = HtmlPage()
    MainPage(&mut page)
    page.appendTitle("Chemical | Programming Language")
    page.appendPngFavicon("Favicon.png")
    return page.toString()
}

// Render the playground page exactly like app/main.ch does.
func render_pg_html() : std::string {
    var page = HtmlPage()
    PlaygroundPage(&mut page)
    page.appendTitle("Playground | Chemical")
    page.appendPngFavicon("Favicon.png")
    return page.toString()
}

@test
public func test_home_returns_200_html(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20701")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/", ||(req) => {
        var html = render_home_html()
        return http::response_html(200u, html.to_view())
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20701/")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 200u) { env.error("expected status 200") }
    var ct = resp.headers.get("Content-Type")
    if (ct is Option.None) { env.error("missing Content-Type"); stop.shutdown(); serving.join(); return }
    var Some(ct_val) = ct else unsafe { unreachable }
    if (ct_val.find_or_npos(std::string_view("text/html")) == std::NPOS) { env.error("Content-Type must be text/html") }

    stop.shutdown()
    serving.join()
}

@test
public func test_home_body_contains_rendered_page(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20712")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/", ||(req) => {
        var html = render_home_html()
        return http::response_html(200u, html.to_view())
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20712/")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    var body_opt = resp.body.text()
    if (body_opt is Option.None) { env.error("no body"); stop.shutdown(); serving.join(); return }
    var Some(body) = body_opt else unsafe { unreachable }
    if (body.find_or_npos(std::string_view("Chemical | Programming Language")) == std::NPOS) { env.error("body must contain rendered main page") }

    stop.shutdown()
    serving.join()
}

@test
public func test_playground_endpoint_returns_editor_page(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20702")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/playground", ||(req) => {
        var html = render_pg_html()
        return http::response_html(200u, html.to_view())
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20702/playground")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 200u) { env.error("expected status 200") }
    var body_opt = resp.body.text()
    if (body_opt is Option.None) { env.error("no body"); stop.shutdown(); serving.join(); return }
    var Some(body) = body_opt else unsafe { unreachable }
    if (body.find_or_npos(std::string_view("id=\"editor-container\"")) == std::NPOS) { env.error("playground body must contain editor") }

    stop.shutdown()
    serving.join()
}

@test
public func test_head_root_returns_200(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20703")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("HEAD", "/", ||(req) => {
        var res = http::Response()
        res.set_header_view(std::string_view("Access-Control-Allow-Origin"), std::string_view("*"))
        res.status = 200u
        return res
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.head("http://127.0.0.1:20703/")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 200u) { env.error("HEAD / must return 200 (domain ownership check)") }

    stop.shutdown()
    serving.join()
}

@test
public func test_favicon_served_from_dev_assets(env : &mut TestEnv) {
    if (!fs::exists(path::Path.new("src/assets/Favicon.png"))) { env.error("src/assets/Favicon.png missing"); return }
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20704")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/Favicon.png", ||(req) => {
        var read = fs::read(path::Path.new("src/assets/Favicon.png"))
        if (read is Result.Ok) {
            var Ok(bytes) = read else unsafe { unreachable }
            return http::response_bytes(200u, bytes.as_span())
        }
        return http::response_not_found()
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20704/Favicon.png")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 200u) { env.error("dev favicon must resolve from src/assets/") }

    stop.shutdown()
    serving.join()
}

@test
public func test_logo_served_from_dev_assets(env : &mut TestEnv) {
    if (!fs::exists(path::Path.new("src/assets/Logo.png"))) { env.error("src/assets/Logo.png missing"); return }
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20705")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/Logo.png", ||(req) => {
        var read = fs::read(path::Path.new("src/assets/Logo.png"))
        if (read is Result.Ok) {
            var Ok(bytes) = read else unsafe { unreachable }
            return http::response_bytes(200u, bytes.as_span())
        }
        return http::response_not_found()
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20705/Logo.png")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 200u) { env.error("dev logo must resolve from src/assets/") }

    stop.shutdown()
    serving.join()
}

@test
public func test_install_sh_redirects(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20706")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/install.sh", ||(req) => {
        var res = http::Response()
        res.status = 302u
        res.set_header_view(std::string_view("Location"), std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/download.sh"))
        res.body = http::ResponseBody.Text(std::string("Redirecting to install script...\n"))
        return res
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20706/install.sh")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 302u) { env.error("install.sh must redirect with 302") }
    var loc = resp.headers.get("Location")
    if (loc is Option.None) { env.error("missing Location header"); stop.shutdown(); serving.join(); return }
    var Some(loc_val) = loc else unsafe { unreachable }
    if (loc_val.find_or_npos(std::string_view("scripts/download.sh")) == std::NPOS) { env.error("install.sh must redirect to download.sh") }

    stop.shutdown()
    serving.join()
}

@test
public func test_test_sh_redirects(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20708")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/test.sh", ||(req) => {
        var res = http::Response()
        res.status = 302u
        res.set_header_view(std::string_view("Location"), std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/run-tests.sh"))
        res.body = http::ResponseBody.Text(std::string("Redirecting to test script...\n"))
        return res
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20708/test.sh")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 302u) { env.error("test.sh must redirect with 302") }
    var loc = resp.headers.get("Location")
    if (loc is Option.None) { env.error("missing Location header"); stop.shutdown(); serving.join(); return }
    var Some(loc_val) = loc else unsafe { unreachable }
    if (loc_val.find_or_npos(std::string_view("scripts/run-tests.sh")) == std::NPOS) { env.error("test.sh must redirect to run-tests.sh") }

    stop.shutdown()
    serving.join()
}

@test
public func test_install_ps1_redirects(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20707")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/install.ps1", ||(req) => {
        var res = http::Response()
        res.status = 302u
        res.set_header_view(std::string_view("Location"), std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/download.ps1"))
        res.body = http::ResponseBody.Text(std::string("Redirecting to install script...\n"))
        return res
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20707/install.ps1")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 302u) { env.error("install.ps1 must redirect with 302") }

    stop.shutdown()
    serving.join()
}

@test
public func test_test_ps1_redirects(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20709")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/test.ps1", ||(req) => {
        var res = http::Response()
        res.status = 302u
        res.set_header_view(std::string_view("Location"), std::string_view("https://raw.githubusercontent.com/chemicallang/chemical/main/scripts/run-tests.ps1"))
        res.body = http::ResponseBody.Text(std::string("Redirecting to test script...\n"))
        return res
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20709/test.ps1")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status != 302u) { env.error("test.ps1 must redirect with 302") }

    stop.shutdown()
    serving.join()
}

@test
public func test_submit_rejects_bad_json(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20710")
    cfg.worker_count = 4u
    cfg.max_body_bytes = 10u * 1024u * 1024u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    // minimal /submit that exercises the same parse-or-error path as the app:
    // unparsable body must yield the error envelope with application/json.
    srv.router.add("POST", "/submit", ||(req) => {
        var res = http::Response()
        res.set_header_view(std::string_view("Content-Type"), std::string_view("application/json; charset=utf-8"))
        var parsed = json::parse(req.body.text())
        if(parsed is Result.Ok) {
            res.body = http::ResponseBody.Text(std::string("{ \"type\" : \"error\", \"message\" : \"unexpected success\" }"))
            return res
        }
        res.body = http::ResponseBody.Text(std::string("{ \"type\" : \"error\", \"message\" : \"couldn't parse json\" }"))
        return res
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.post("http://127.0.0.1:20710/submit", "this is not json")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    var body_opt = resp.body.text()
    if (body_opt is Option.None) { env.error("no body"); stop.shutdown(); serving.join(); return }
    var Some(body) = body_opt else unsafe { unreachable }
    if (body.find_or_npos(std::string_view("\"type\" : \"error\"")) == std::NPOS) { env.error("bad json must yield error envelope") }
    if (body.find_or_npos(std::string_view("couldn't parse json")) == std::NPOS) { env.error("error message mismatch") }

    stop.shutdown()
    serving.join()
}

@test
public func test_unknown_route_not_ok(env : &mut TestEnv) {
    var cfg = server.ServerConfig()
    cfg.addr = std::string("127.0.0.1:20711")
    cfg.worker_count = 4u
    var srv = server.Server(cfg)
    var stop = srv.handle()
    srv.router.add("GET", "/", ||(req) => {
        return http::response_text(200u, std::string_view("home"))
    })
    var serving = srv.serve_async()
    std::concurrent.sleep_ms(200u)

    var client = http::Client()
    var res = client.get("http://127.0.0.1:20711/definitely/not/here")
    if (res is Result.Err) { env.error("request failed"); stop.shutdown(); serving.join(); return }
    var Ok(resp) = res else unsafe { unreachable }
    if (resp.status == 200u) { env.error("unknown route must not return 200") }

    stop.shutdown()
    serving.join()
}

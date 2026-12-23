
struct CompilationSet {
    var main : *char
    var mod : *char
}

func getStrListMapCompSet() : CompilationSet {
    return CompilationSet {
        main : """
// please note that this stuff is experimental
// expected to mostly work, if fails, file an issue

public func main() : int {
    // creating a string
    var str = std::string()
    str.append_view(std::string_view("Your name is "))
    str.append_view("Patrick, You have ")
    str.append_integer(5)
    str.append_view(" apples")
    println(`Final String : '${str.to_view()}'`)

    // substr
    var substr = str.substring(13, 20)
    println(`The name is 'Mamdani', no wait its '${substr.to_view()}'`)

    // creating a vector
    var vec = std::vector<int>()
    vec.push(10)
    vec.push(20)
    vec.push(30)
    vec.push(40)
    print_vec(&vec)
    vec.clear()
    print_vec(&vec)

    // creating map
    var map = std::unordered_map<std::string_view, std::string_view>()
    map.insert(std::string_view("person1"), std::string_view("Patrick"))
    map.insert(std::string_view("person2"), std::string_view("Ulrich"))
    map.insert(std::string_view("person3"), std::string_view("Sarah"))
    map.insert(std::string_view("person4"), std::string_view("Scott"))
    map.insert(std::string_view("person5"), std::string_view("Yuri"))
    print_map(&map)
    println(`does the map contain person5 ? ${map.contains(std::string_view("person5"))}`)
    println(`does the map contain Person8 ? ${map.contains(std::string_view("Person8"))}`)
    return 0
}

func print_vec(vec : &std::vector<int>) {
    var out = std::string()
    out.append_view("Your vector contains : ")
    if(vec.empty()) {
        out.append_view("empty vector")
    } else {
        for (var i = 0u; i < vec.size(); i++) {
            out.append_integer(*vec.at_ref(i))
            out.append_view(", ")
        }
    }
    println(`${out.to_view()}`)
}

func print_map(map : &std::unordered_map<std::string_view, std::string_view>) {
    var out = std::string()
    out.append_view("your map contains: {\n")
    var itr = map.iterator()
    while(itr.valid()) {
        var k = itr.key()
        var v = itr.value()
        out.append_view("\t")
        out.append_view(k)
        out.append_view(" : ")
        out.append_view(v)
        out.append_view("\n")
        itr.next()
    }
    out.append_view("}\n")
    println(`${out.to_view()}`)
}
""",
        mod : """
application main
source "main.ch"
import std
"""
    }
}

func getExprStrCompSet() : CompilationSet {
    return CompilationSet {
        main : """
public func main() : int {

    // lets try some expressive strings
    var day = std::string_view("Friday")
    var count = 7
    var str = std::string()
    str.append_expr(`Today is ${day} and there are ${count} days in a week`)
    println(`${str.to_view()}`)

    // send to command line
    var pi = 3.14f
    var msg = std::string_view("I remember it")
    println(`The value of pi is ${pi} and ${msg}`)

    println(`Long Live Chemical`)
    return 0;
}
"""
        mod : """
application main
source "main.ch"
import std
"""
    }
}

func getEmbeddedLangsCompSet() : CompilationSet {
    return CompilationSet {
        main : """
// please note that this stuff is experimental

func give_me_fruit() : *char {
    return "Bell pepper"
}

func style_banana(page : &mut HtmlPage) : *char {
    // notice: multiple invocations of this function won't cause multiple styles
    return #css {
       color : yellow;
       background-color : red;
       padding : 6px;
       border-radius : 6px;
    }
}

func color_cucumber() : *char {
    return "green"
}

func style_cucumber(page : &mut HtmlPage) : *char {
    return #css {
        color : {color_cucumber()};
    }
}

func MainPage(page : &mut HtmlPage) {
    #html {
       <div id="fruits" class="lists-container">
         <ul>
             <li class={style_banana(page)}>Banana</li>
             <li class={style_cucumber(page)}>Pineapple</li>
             <li class={style_cucumber(page)}>Cucumber</li>
             <li>Tomato</li>
             <li>{give_me_fruit()}</li>
         </ul>
       </div>
    }
}

public func main() : int {

    var page = HtmlPage()
    MainPage(&mut page)

    var completePage = page.toString();
    println(`${completePage.to_view()}`)

    return 0;
}
"""
        mod : """
application main
source "main.ch"
import std
import html_cbi
import css_cbi
import page
"""
    }
}

func getComponentsCompSet() : CompilationSet {
    return CompilationSet {
        main : """
// please note that this stuff is experimental

#universal Counter(props) {
    const [count, setCount] = useState(0)
    return (
        <button class="counter" onClick={() => setCount((c) => c + 1)}>
            Count: {count}
        </button>
    )
}

func MainPage(page : &mut HtmlPage) {

    page.defaultPrepare()
    page.defaultUniversalSetup()
    page.appendTitle("Component Interaction - Chemical")

    var btnStyle = #css {
        padding: 0.75rem 2rem; border-radius: 12px; border: none; font-weight: 700;
        background: linear-gradient(135deg, #00d4ff, #9130ff); color: #fff;
        letter-spacing: 0.05em;
    }

    #css {
        .page-header { padding: 4rem 0 2rem; text-align: center; }
        .comp-showcase { display: grid; grid-template-columns: repeat(3, 1fr); gap: 3rem; margin-top: 4rem; }
    }

    #html {
       <div>
           <header class="page-header">
               <h1>Components</h1>
               <p>HTML, CSS and reactive components are part of the language.</p>
           </header>
           <div class="comp-showcase">
               <div class="comp-item">
                   <Counter />
               </div>
               <div class="comp-item">
                   <button class={btnStyle}>Styled by #css</button>
               </div>
           </div>
       </div>
    }

}

public func main() : int {

    var page = HtmlPage()
    MainPage(&mut page)

    var completePage = page.toString();
    println(`${completePage.to_view()}`)

    return 0;
}
"""
        mod : """
application main
source "main.ch"
import std
import html_cbi
import css_cbi
import page
import universal_cbi
"""
    }
}
// ===== Library Examples =====

func getFileopsSet() : CompilationSet {
    return CompilationSet {
        main : """
// File System - create, read, write, delete files

using namespace std;

public func main() : int {
    var dir = std::string("_demo");
    var dir_path = path::Path.new(std::str.make_view(dir.to_view()));
    fs::remove_dir_all(&dir_path);
    fs::create_dir(&dir_path);

    var file_path = std::string()
    file_path.append_string(&dir)
    file_path.append_view("/hello.txt")
    var p = path::Path.new(std::str.make_view(file_path.to_view()));

    var content = std::string("Hello from Chemical!\n");
    fs::write(&p, content.as_bytes());

    var rd = fs::read_to_string(&p);
    switch(rd) {
        Ok(text) => {
            println(`Read: ${text.to_view()}`)
            println(`Size: ${text.size()} bytes`)
        }
        default => { }
    }

    var m = fs::metadata(&p);
    switch(m) {
        Ok(meta) => {
            var kind = std::string_view("no")
            if(meta.is_file) { kind = std::string_view("yes") }
            println(`File: ${kind}, Size: ${meta.len}`)
        }
        default => { }
    }

    fs::remove_dir_all(&dir_path);
    println("Done!")
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import fs
import std
import path
"""
    }
}

func getTimetellerSet() : CompilationSet {
    return CompilationSet {
        main : """
// Date & Time - create, format, compare dates

using namespace std;
using namespace datetime;

public func main() : int {
    var now = std::chrono::SystemTime::now();
    var dt_now = DateTime::from_system_time(&now);
    var now_text = dt_now.format("%Y-%m-%d %H:%M:%S");
    println(`Now (UTC): ${now_text.to_view()}`)

    var dt = DateTime::from_components(2024, 12, 25, 10, 30, 45, 0, TimeZone::utc());
    var xmas_text = dt.format("%Y-%m-%d %H:%M:%S");
    println(`Xmas 2024: ${xmas_text.to_view()}`)
    println(`Day of week: ${dt.day_of_week_val()}, Day of year: ${dt.day_of_year_val()}`)

    var ist = TimeZone::fixed(19800, string_view("IST"));
    var dt_ist = DateTime::from_components(2024, 6, 15, 17, 30, 0, 0, ist);
    var ist_text = dt_ist.format("%Y-%m-%d %H:%M:%S %z");
    println(`IST time: ${ist_text.to_view()}`)

    var dur = std::chrono::Duration::from_secs(86400 * 7);
    var future = dt.add_duration(&dur);
    var future_text = future.format("%Y-%m-%d");
    println(`Xmas + 7d: ${future_text.to_view()}`)

    println(`Leap 2000=${is_leap_year(2000)}, 2024=${is_leap_year(2024)}, 1900=${is_leap_year(1900)}`)
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import datetime
import std
import cstd
"""
    }
}

func getJsnSet() : CompilationSet {
    return CompilationSet {
        main : """
// JSON - parse, access, and encode JSON

using namespace std;

public func main() : int {
    var input = string_view("{\"name\":\"Alice\",\"age\":30,\"active\":true}");
    var parsed = json::parse(input)
    switch(parsed) {
        Ok(value) => {
            var text = json::stringify(&value)
            println(`Parsed OK: ${text.to_view()}`)
        }
        Err(e) => {
            var msg = e.message
            println(`Parse failed: ${msg.to_view()}`)
            return 1
        }
    }

    var arr = string_view("[1, 2, 3, \"four\", true, null]");
    var parsed2 = json::parse(arr)
    switch(parsed2) {
        Ok(value2) => {
            var text2 = json::stringify(&value2)
            println(`Array: ${text2.to_view()}`)
        }
        default => { }
    }

    var output = string();
    var counts = vector<u64>();
    var encoder = JsonEncoder::from_parts(&mut output, &mut counts);
    encoder.encode_null();
    println(`null -> ${output.to_view()}`)

    output.clear();
    var encoder2 = JsonEncoder::from_parts(&mut output, &mut counts);
    encoder2.encode_str("hello chemical");
    println(`str -> ${output.to_view()}`)

    return 0;
}
""",
        mod : """
application main
source "main.ch"
import json
import std
import cstd
"""
    }
}

func getUuidgenSet() : CompilationSet {
    return CompilationSet {
        main : """
// UUID - generate and parse UUIDs

using namespace std;
using namespace uuid;

public func main() : int {
    println("UUID v4 (random):")
    for(var i = 0; i < 3; i++) {
        var gen = uuid::v4();
        switch(gen) {
            Ok(u) => {
                var text = u.to_string();
                println(`  ${text.to_view()}`)
            }
            default => { }
        }
    }

    println("")
    println("UUID v7 (time-ordered):")
    for(var i = 0; i < 3; i++) {
        var gen = uuid::v7();
        switch(gen) {
            Ok(u) => {
                var text = u.to_string();
                println(`  ${text.to_view()}`)
            }
            default => { }
        }
    }

    var parsed = uuid::parse(string_view("550e8400-e29b-41d4-a716-446655440000"));
    switch(parsed) {
        Ok(u) => {
            var text = u.to_string();
            println(`Parsed: ${text.to_view()}`)
        }
        default => { }
    }

    var g1 = uuid::v4();
    var g2 = uuid::v4();
    switch(g1) {
        Ok(u1) => {
            switch(g2) {
                Ok(u2) => {
                    var equal = u1.equals(&u2)
                    println(`u1 == u2: ${equal}`)
                    println(`u1 cmp u2: ${u1.compare(&u2)}`)
                }
                default => { }
            }
        }
        default => { }
    }
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import uuid
import std
import cstd
"""
    }
}

func getHashpassSet() : CompilationSet {
    return CompilationSet {
        main : """
// Bcrypt - hash and verify passwords

using namespace std;

public func main() : int {
    var password = string_view("my_secure_p@ss!");
    println(`Password: ${password}`)

    var hash = bcrypt::hash_password(password);
    if(hash.empty()) { println("Hashing failed!"); return 1; }
    println(`Hash: ${hash.to_view()}`)

    var ok = bcrypt::check_password(password, hash.to_view());
    var ok_text = string_view("FAIL")
    if(ok) { ok_text = string_view("MATCH") }
    println(`Verify correct: ${ok_text}`)

    var bad = bcrypt::check_password(string_view("wrong!"), hash.to_view());
    var bad_text = string_view("REJECTED")
    if(bad) { bad_text = string_view("MATCH") }
    println(`Verify wrong:   ${bad_text}`)

    var salt = bcrypt::generate_salt(10);
    println(`Salt (cost=10): ${salt.to_view()}`)
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import bcrypt
import std
"""
    }
}

func getFetchrSet() : CompilationSet {
    return CompilationSet {
        main : """
// HTTP Client - fetch web resources

using namespace std;
using namespace http;

public func main() : int {
    println("Starting local server...")
    var cfg = server::ServerConfig();
    cfg.addr = std::string("127.0.0.1:9090");
    var srv = server::Server(cfg);
    var stop = srv.handle()

    srv.router.add("GET", "/", ||(req) => {
        return http::response_text(200u, string_view("Hello from Chemical HTTP!"))
    });

    srv.router.add("GET", "/api", ||(req) => {
        return http::response_json_text(200u, string_view("{\"lang\":\"Chemical\",\"version\":\"0.0.32\"}"))
    });

    var thread = srv.serve_async();
    std::concurrent::sleep_ms(200u);

    var client = http::Client();

    var r1 = client.get_view(string_view("http://127.0.0.1:9090/"));
    switch(r1) {
        Ok(resp) => {
            var text_opt = resp.body.text()
            switch(text_opt) {
                Some(body) => { println(`GET /: ${body} (status=${resp.status})`) }
                default => { }
            }
        }
        default => { }
    }

    var r2 = client.get_view(string_view("http://127.0.0.1:9090/api"));
    switch(r2) {
        Ok(resp) => {
            var text_opt = resp.body.text()
            switch(text_opt) {
                Some(body) => { println(`GET /api: ${body}`) }
                default => { }
            }
        }
        default => { }
    }

    stop.shutdown()
    thread.join();
    println("Done!")
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import http
import net
import std
"""
    }
}

func getEnvbeeSet() : CompilationSet {
    return CompilationSet {
        main : """
// Environment - read environment variables

using namespace std;
using namespace environment;

public func main() : int {
    var home_opt = environment::home_dir();
    switch(home_opt) {
        Some(home) => { println(`HOME: ${home}`) }
        default => { }
    }

    var user_opt = environment::user_name();
    switch(user_opt) {
        Some(user) => { println(`USER: ${user}`) }
        default => { }
    }

    var shell_opt = environment::shell();
    switch(shell_opt) {
        Some(s) => { println(`SHELL: ${s}`) }
        default => { }
    }

    // `get_or` falls back when the variable is not set
    var lang = environment::get_or(string_view("LANG"), string_view("en_US.UTF-8"));
    println(`LANG: ${lang}`)

    return 0;
}
""",
        mod : """
application main
source "main.ch"
import environment
import std
"""
    }
}

func getRunprocSet() : CompilationSet {
    return CompilationSet {
        main : """
// Process - run system commands

using namespace std;

public func main() : int {
    println("Running 'echo hello':")
    var cmd = process::Command.new("echo")
    cmd.arg("hello from Chemical")
    var r = cmd.output()
    switch(r) {
        Ok(result) => {
            var out_opt = result.stdout_str()
            switch(out_opt) {
                Some(out) => { println(`  stdout: ${out.to_view()}`) }
                default => { }
            }
            println(`  exit: ${result.exit_code()}, success: ${result.success()}`)
        }
        default => { }
    }

    println("")
    println("Running 'whoami':")
    var who = process::Command.new("whoami")
    var r2 = who.output()
    switch(r2) {
        Ok(result) => {
            var out_opt = result.stdout_str()
            switch(out_opt) {
                Some(out) => { println(`  user: ${out.to_view()}`) }
                default => { }
            }
        }
        default => { }
    }
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import process
import std
"""
    }
}

func getPathwaysSet() : CompilationSet {
    return CompilationSet {
        main : """
// Paths - manipulate file paths

using namespace std;
using namespace path;

public func main() : int {
    var p = PathBuf.from("/usr/bin/gcc");

    var base = p.basename();
    println(`basename('/usr/bin/gcc'): ${base.as_view()}`)

    var dir = p.dirname();
    println(`dirname('/usr/bin/gcc'):  ${dir.as_view()}`)

    var archive = PathBuf.from("archive.tar.gz");
    var ext = archive.extension();
    switch(ext) {
        Some(e) => { println(`extension('archive.tar.gz'): '${e.as_view()}'`) }
        default => { }
    }

    var st = archive.stem();
    switch(st) {
        Some(s) => { println(`stem('archive.tar.gz'):    ${s.as_view()}`) }
        default => { }
    }

    var usr = PathBuf.from("/usr");
    var other = Path.new("bin/gcc");
    var joined = usr.join(&other);
    println(`join('/usr','bin/gcc'):    ${joined.as_view()}`)

    var norm = PathBuf.from("/usr/bin/../lib/./file.txt").normalize();
    switch(norm) {
        Ok(n) => { println(`normalize:                 ${n.as_view()}`) }
        default => { }
    }

    println(`is_absolute('/usr'): ${PathBuf.from("/usr").is_absolute()}`)
    println(`is_absolute('rel'):  ${PathBuf.from("rel").is_absolute()}`)
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import path
import std
import cstd
"""
    }
}

func getDigestSet() : CompilationSet {
    return CompilationSet {
        main : """
// Encoding - hex, base64 and constant-time comparison

using namespace std;

func show_bytes(label : string_view, bytes : &[u8]) {
    var hex = encoding::hex_encode(bytes)
    switch(hex) {
        Ok(text) => { println(`${label} hex: ${text.to_view()}`) }
        default => { }
    }
    var b64 = encoding::base64_encode(bytes)
    switch(b64) {
        Ok(text) => { println(`${label} base64: ${text.to_view()}`) }
        default => { }
    }
}

public func main() : int {
    var data : [5]u8 = [ 0x48, 0x65, 0x6C, 0x6C, 0x6F ]; // "Hello"
    var view : [u8] = data
    show_bytes(string_view("data"), view)

    var a : [3]u8 = [1, 2, 3];
    var b : [3]u8 = [1, 2, 3];
    var c : [3]u8 = [1, 0xFF, 3];
    var va : [u8] = a
    var vb : [u8] = b
    var vc : [u8] = c
    var ab = crypto::constant_time_equal(va, vb)
    var ac = crypto::constant_time_equal(va, vc)
    println(`constant_time_equal: a==b: ${ab}, a==c: ${ac}`)
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import crypto
import encoding
import std
"""
    }
}

func getShrinkitSet() : CompilationSet {
    return CompilationSet {
        main : """
// Compression - RLE encode/decode

using namespace std;

public func main() : int {
    var input : [12]u8 = [ 0x41, 0x41, 0x41, 0x41, 0x42, 0x42, 0x42, 0x42, 0x43, 0x44, 0x44, 0x44 ];
    var view : [u8] = input

    var r = compression::compress(view);
    switch(r) {
        Ok(compressed) => {
            println(`Original: 12 bytes -> Compressed: ${compressed.size()} bytes`)
            var dec = compression::decompress(compressed.as_span())
            switch(dec) {
                Ok(decompressed) => { println(`Decompressed: ${decompressed.size()} bytes`) }
                default => { println("Decompress failed!") }
            }
        }
        default => { println("Compress failed!"); return 1 }
    }

    var same : [30]u8;
    for(var i = 0u; i < 30u; i++) { same[i] = 0xFF; }
    var same_view : [u8] = same
    var r2 = compression::compress(same_view);
    switch(r2) {
        Ok(compressed2) => {
            var before : size_t = 30u
            var after = compressed2.size()
            var saved = (before - after) as float
            var total = before as float
            var ratio = saved / total * 100.0f
            println(`30 identical bytes -> ${after} bytes (${ratio}% reduction)`)
        }
        default => { }
    }

    println("Algorithm: RLE (run-length encoding)")
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import compression
import std
import cstd
"""
    }
}

func getHexitSet() : CompilationSet {
    return CompilationSet {
        main : """
// Encoding - hex, URL, UTF-8 utilities

using namespace std;

public func main() : int {
    var data : [5]u8 = [ 0x48, 0x65, 0x6C, 0x6C, 0x6F ];
    var view : [u8] = data

    var hex = encoding::hex_encode(view);
    switch(hex) { Ok(text) => { println(`Hex encode: ${text.to_view()}`) } default => { } }

    var hexu = encoding::hex_encode_upper(view);
    switch(hexu) { Ok(text) => { println(`Hex upper:  ${text.to_view()}`) } default => { } }

    var dec = encoding::hex_decode("48656C6C6F");
    switch(dec) {
        Ok(bytes) => {
            var out = std::string()
            for(var i = 0u; i < bytes.size(); i++) {
                out.append(*bytes.at_ref(i) as char)
            }
            println(`Hex decode: ${out.to_view()}`)
        }
        default => { }
    }

    var enc = encoding::url_encode("hello world!?q=test");
    switch(enc) { Ok(text) => { println(`URL encode: ${text.to_view()}`) } default => { } }

    var dec2 = encoding::url_decode("hello+world%21");
    switch(dec2) { Ok(text) => { println(`URL decode: ${text.to_view()}`) } default => { } }

    var hello : [5]u8 = [0x68,0x65,0x6c,0x6c,0x6f]
    var hello_view : [u8] = hello
    var cafe : [5]u8 = [0x63,0x61,0x66,0xC3,0xA9]
    var cafe_view : [u8] = cafe
    var invalid : [2]u8 = [0xFF,0xFE]
    var invalid_view : [u8] = invalid
    var hello_ok = encoding::utf8_is_valid(hello_view)
    var cafe_ok = encoding::utf8_is_valid(cafe_view)
    var invalid_ok = encoding::utf8_is_valid(invalid_view)
    println(`UTF-8 valid 'hello': ${hello_ok}`)
    println(`UTF-8 valid cafe:    ${cafe_ok}`)
    println(`UTF-8 invalid bytes: ${invalid_ok}`)

    var len_c0 = encoding::utf8_char_len(0xC0)
    var len_f0 = encoding::utf8_char_len(0xF0)
    println(`Char len 0xC0: ${len_c0}`)
    println(`Char len 0xF0: ${len_f0}`)
    return 0;
}
""",
        mod : """
application main
source "main.ch"
import encoding
import std
import cstd
"""
    }
}

func getDocsmithSet() : CompilationSet {
    return CompilationSet {
        main : """
// Docsmith - render Markdown documentation

using namespace std;

public func main() : int {
    var page = HtmlPage()
    #md
# Chemical Docs

Welcome to **Chemical**! This is a small docs page.

- fast
- memory safe
- no garbage collector

## Usage

Call main and read the generated HTML.
#endmd
    var html = page.toString();
    println(`${html.to_view()}`)
    return 0
}
""",
        mod : """
application main
source "main.ch"
import std
import page
import md_cbi
"""
    }
}

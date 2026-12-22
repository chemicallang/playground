// Tests for src/versions.ch — the single source of truth for supported
// compiler versions, docker tags, labels, and dropdown option HTML.
using std::string
using std::string_view

@test
public func test_supported_versions_count(env : &mut TestEnv) {
    if (SUPPORTED_COUNT != 3) { env.error("expected exactly 3 supported versions") }
}

@test
public func test_default_is_newest(env : &mut TestEnv) {
    if (V_DEFAULT != V_67) { env.error("default version must be the newest (V_67)") }
}

@test
public func test_versions_descending(env : &mut TestEnv) {
    if (!(V_67 > V_66 && V_66 > V_65)) { env.error("supported versions must be strictly descending") }
    if (SUPPORTED_VERSIONS[0] != V_67 || SUPPORTED_VERSIONS[1] != V_66 || SUPPORTED_VERSIONS[2] != V_65) {
        env.error("SUPPORTED_VERSIONS must list versions newest-first")
    }
}

@test
public func test_version_from_hash_roundtrip(env : &mut TestEnv) {
    // the hashes are computed from the same strings the compiler switches on
    if (version_from_hash(version_hash(std::string_view("67"))) != V_67) { env.error("hash of 67 must map back to V_67") }
    if (version_from_hash(version_hash(std::string_view("66"))) != V_66) { env.error("hash of 66 must map back to V_66") }
    if (version_from_hash(version_hash(std::string_view("65"))) != V_65) { env.error("hash of 65 must map back to V_65") }
}

@test
public func test_version_from_hash_unknown_falls_back_to_default(env : &mut TestEnv) {
    var bogus : uint = 1u
    if (version_from_hash(bogus) != V_DEFAULT) { env.error("unknown hash must fall back to V_DEFAULT") }
}

@test
public func test_docker_tag_suffix(env : &mut TestEnv) {
    var tag67 = docker_tag_suffix(V_67)
    if (!tag67.equals(std::string_view("v0.6.7-ubuntu"))) { env.error("wrong tag for V_67") }
    var tag66 = docker_tag_suffix(V_66)
    if (!tag66.equals(std::string_view("v0.6.6-ubuntu"))) { env.error("wrong tag for V_66") }
    var tag65 = docker_tag_suffix(V_65)
    if (!tag65.equals(std::string_view("v0.6.5-ubuntu"))) { env.error("wrong tag for V_65") }
}

@test
public func test_docker_tag_suffix_fallback(env : &mut TestEnv) {
    var tag = docker_tag_suffix(1)
    if (!tag.equals(std::string_view("v0.6.5-ubuntu"))) { env.error("unknown version must fall back to oldest tag") }
}

@test
public func test_version_label(env : &mut TestEnv) {
    var l67 = version_label(V_67)
    if (!l67.equals(std::string_view("v0.6.7"))) { env.error("wrong label for V_67") }
    var l66 = version_label(V_66)
    if (!l66.equals(std::string_view("v0.6.6"))) { env.error("wrong label for V_66") }
    var l65 = version_label(V_65)
    if (!l65.equals(std::string_view("v0.6.5"))) { env.error("wrong label for V_65") }
}

@test
public func test_version_options_html(env : &mut TestEnv) {
    var html = version_options_html()
    var view = html.to_view()
    // every supported version appears once as an <option>
    if (view.find_or_npos(std::string_view("<option value=\"67\" selected>")) == std::NPOS) { env.error("default version must be selected in options html") }
    if (view.find_or_npos(std::string_view("<option value=\"66\">")) == std::NPOS) { env.error("V_66 option missing") }
    if (view.find_or_npos(std::string_view("<option value=\"65\">")) == std::NPOS) { env.error("V_65 option missing") }
    if (view.find_or_npos(std::string_view("</option>")) == std::NPOS) { env.error("options html missing closing tags") }
}

@test
public func test_version_options_html_only_default_selected(env : &mut TestEnv) {
    var html = version_options_html()
    var view = html.to_view()
    // 'selected' must appear exactly once: only the default option carries it
    var first = view.find_or_npos(std::string_view("selected"))
    if (first == std::NPOS) { env.error("default version must be marked selected") }
    var rest = view.skip(first + 8)
    if (rest.find_or_npos(std::string_view("selected")) != std::NPOS) { env.error("only the default version may carry the selected attribute") }
}

// Supported compiler version constants — single source of truth
// Keep only the latest 3 versions; update when cutting a new release

public comptime const V_67 : int = 67;
public comptime const V_66 : int = 66;
public comptime const V_65 : int = 65;
public comptime const V_DEFAULT : int = V_67;

public const SUPPORTED_COUNT : int = 3;
public const SUPPORTED_VERSIONS : [3]int = [V_67, V_66, V_65];

// FNV1a hash of a version string, matching the value the request handler
// computes with fnv1_hash_view. Kept as a function because comptime calls
// are not folded in global const initializers.
public func version_hash(text : std::string_view) : uint {
    return fnv1_hash_view(&text) as uint
}

// Map an FNV1a hash to a version number
public func version_from_hash(hash : uint) : int {
    if (hash == version_hash(std::string_view("67"))) { return V_67 }
    else if (hash == version_hash(std::string_view("66"))) { return V_66 }
    else if (hash == version_hash(std::string_view("65"))) { return V_65 }
    else { return V_DEFAULT }
}

// Docker image tag suffix from version number
public func docker_tag_suffix(v : int) : std::string_view {
    if (v == V_67) { return std::string_view("v0.6.7-ubuntu") }
    else if (v == V_66) { return std::string_view("v0.6.6-ubuntu") }
    else { return std::string_view("v0.6.5-ubuntu") }
}

// Display label for version dropdown
public func version_label(v : int) : std::string_view {
    if (v == V_67) { return std::string_view("v0.6.7") }
    else if (v == V_66) { return std::string_view("v0.6.6") }
    else { return std::string_view("v0.6.5") }
}

// Generate version <option> HTML for the settings dropdown
public func version_options_html() : std::string {
    var out = std::string()
    for (var i = 0u; i < SUPPORTED_COUNT; i++) {
        var v = SUPPORTED_VERSIONS[i]
        if (i > 0u) { out.append_view(std::string_view("\n")) }
        out.append_view(std::string_view("                      <option value=\""))
        out.append_integer(v)
        if (v == V_DEFAULT) {
            out.append_view(std::string_view("\" selected>"))
        } else {
            out.append_view(std::string_view("\">"))
        }
        out.append_view(version_label(v))
        out.append_view(std::string_view("</option>"))
    }
    return out
}

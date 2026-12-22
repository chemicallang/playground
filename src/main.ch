enum OutputType {
    RunOut,
    LLVMIR,
    CTranslation,
    CompilerOutput,
    AssemblyOutput
}

public func (value : &mut JsonValue) take_string() : std::string {
    if(value !is JsonValue.String) return std::string()
    var String(str) = value else unsafe { unreachable }
    // TODO: can't move while pattern matching
    var my_str = std::string()
    my_str.append_string(&str)
    return my_str;
}

// Small cross-platform executor: returns (exit_code, combined stdout+stderr)
public struct ExecResult {
    var status : int = 0
    var output : std::string
}

// Run a shell command line, capturing combined stdout+stderr.
// timeout_ms == 0 means no timeout (the process library kills the child on
// timeout).
public func run_command(cmd_view : std::string_view, timeout_ms : int = 0) : ExecResult {
    var res = ExecResult()
    res.status = -1

    var cmd = process::Command.new("/bin/sh")
    cmd.arg("-c")
    comptime if (def.windows) {
        cmd = process::Command.new("cmd.exe")
        cmd.arg("/C")
    }
    cmd.arg(std::str.make_view(cmd_view))
    cmd.stdout(process::Stdio.Piped())
    cmd.stderr(process::Stdio.Piped())
    cmd.merge_stdout_stderr(true)
    if (timeout_ms > 0) { cmd.timeout_ms(timeout_ms) }

    var out = cmd.output()
    if (out is std.Result.Ok) {
        var Ok(o) = out else unsafe { unreachable }
        res.status = o.exit_code()
        var bytes = o.stdout_bytes()
        res.output.append_with_len(bytes.data() as *char, bytes.size())
    } else {
        var Err(e) = out else unsafe { unreachable }
        res.output = e.message()
    }
    return res
}

// Six base64 characters for a 32-bit hash, most significant digit first.
func base64_encode_32bit(hash : u32) : std::string {
    const BASE64_CHARS : std::string_view = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789__";
    var out = std::string()
    for (var i = 0; i < 6; i++) {
        var shift = (5 - i) * 6
        out.append(BASE64_CHARS.at((hash >> (shift as u32)) & 0x3F));
    }
    return out
}

func generate_random_32bit() : u32 {
    return (unsafe(rand()) as u32 << 16) | unsafe(rand()) as u32;
}

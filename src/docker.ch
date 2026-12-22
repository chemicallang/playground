// result returned from compiling in Docker
public struct DockerCompilationResult {
    var status : int = 0              // exit code of compiler inside container (or -1 on internal error)
    var stdout_and_stderr : std::string
    var output : std::string // e.g. llvm_ir.ll or compiled binary (text here)
    var error_msg : std::string
}

// new: compile settings carried from the UI
public struct CompileSettings {
    var verbose : bool = false;
    var use_tcc : bool = false;
    var debug_ir : bool = false;
    var fno_unwind_tables : bool = false;
    var mode : std::string
    var lto : bool = false;
    var benchmark : bool = false;
    var bm_files : bool = false;
    var bm_modules : bool = false;
    var version : int = V_DEFAULT;
}

func write_entrypoint_script_new(settings : &CompileSettings, outputType : OutputType, host_dir : std::string) : std::Result<UnitTy, fs::FsError> {

    // script path
    var script_path = std::string()
    script_path.append_string(&host_dir)
    script_path.append_view(std::string_view("/run_compile.sh"))

    // script content (POSIX shell). Note: on Windows docker images you'll still run this inside *container* POSIX shell if image has sh.
    var content = std::string()
    content.append_view(std::string_view("#!/bin/sh\n"))
    content.append_view(std::string_view("'chemical' 'chemical.mod' '--no-cache' -o 'build.exe'"))

    if(!settings.mode.empty()) {
        // allowed modes list
        const modesAllowed : [6]std::string_view = [
            std::string_view("debug_quick"),
            std::string_view("debug"),
            std::string_view("debug_complete"),
            std::string_view("release"),
            std::string_view("release_fast"),
            std::string_view("release_small")
        ];
        var okMode = false;
        for (var i=0; i < 6; i++) {
            if (settings.mode.equals_view(&modesAllowed[i])) { okMode = true; break; }
        }
        if (okMode) {
            // quote mode
            content.append_view(std::string_view(" --mode '"));
            content.append_string(&settings.mode);
            content.append_view(std::string_view("'"));
        }
    }

    // debug-ir
    if (settings.debug_ir) {
        content.append_view(std::string_view(" --debug-ir"));
    }

    // fno-unwind-tables: if true, append flag to disable unwind tables (adjust flag name to actual compiler flag)
    if (settings.fno_unwind_tables) {
        content.append_view(std::string_view(" --fno-unwind-tables"));
    }

    // lto
    if (settings.lto) {
        content.append_view(std::string_view(" --lto"));
    }

    // benchmark flags
    if(outputType == OutputType.CompilerOutput) {
        if (settings.verbose) { content.append_view(std::string_view(" --verbose")); }
        if (settings.benchmark) { content.append_view(std::string_view(" --benchmark")); }
        if (settings.bm_files) { content.append_view(std::string_view(" --bm-files")); }
        if (settings.bm_modules) { content.append_view(std::string_view(" --bm-modules")); }
    }

    // check use tcc
    if(outputType == OutputType.RunOut || outputType == OutputType.CompilerOutput) {
        if(settings.use_tcc) {
            content.append_view(" --use-tcc")
        }
    }

    if(outputType == OutputType.CTranslation) {
        content.append_view(std::string_view(" -jt"))
        content.append_view(std::string_view(" 2c"))
    } else if(outputType == OutputType.LLVMIR) {
        content.append_view(std::string_view(" -jt"))
        content.append_view(std::string_view(" inter"))
        content.append_view(std::string_view(" -out-ll-all"))
    } else if(outputType == OutputType.AssemblyOutput) {
        content.append_view(std::string_view(" -jt"))
        content.append_view(std::string_view(" inter"))
        content.append_view(std::string_view(" -out-asm-all"))
    } else if(outputType == OutputType.RunOut) {
        // send the compiler output to nowhere
        content.append_view(std::string_view(" > /dev/null 2>&1\n"))
        // execute the build.exe (only if compiler command returned status code 0)
        content.append_view(std::string_view("status=$?\n"))
        content.append_view(std::string_view("if [ $status -ne 0 ]; then\n\texit $status\nfi\n"))
        content.append_view(std::string_view("exec ./build.exe\n"))
    } else {
        // case: CompilerOutput
        // get both output stdout and stderr
        content.append_view(std::string_view(" 2>&1\n"))
        // automatically produce executable and get the compiler output
        // we must get the complete ouptut
    }


    // write the file
    var script_file_path = path::Path.new(std::str.make_view(script_path.to_view()))
    var w = fs::write(&script_file_path, content.as_bytes())
    if (w is std.Result.Err) { return w }

    // set the permissions on the script file
    var perm = unsafe(fs::raw::set_permissions(script_path.data(), 0o755))
    if(perm is std.Result.Err) { return perm }

    // if hosting on POSIX we would chmod +x, but inside container we will invoke "sh /work/run_compile.sh" so executable bit not strictly necessary.
    return std.Result.Ok(UnitTy{})
}

func shell_escape_single_quotes(orig: std::string) : std::string {
    var out = std::string();
    // For every ' -> replace with '\'' (that's: single-quote, double-quote, single-quote)
    // Implementation: replace ' with '"'"'
    for (var i = 0; i < orig.size(); i += 1) {
        const c = orig.at(i as size_t);
        if (c == '\'') {
            out.append_view(std::string_view("'\"'\"'")); // yields: '\'' when concatenated in shell
        } else {
            out.append(c);
        }
    }
    return out;
}

func docker_run_command(container_name: &std.string, host_dir: &std.string, image_name: &std.string) : std::string {

    var docker_cmd = std::string()
    // Use conservative flags. You can tweak memory/cpus.
    docker_cmd.append_view(std::string_view("docker run --rm --name "))
    docker_cmd.append_string(container_name)
    docker_cmd.append_view(std::string_view(" --workdir /work --network none --user 1000:1000 --cap-drop ALL"))
    docker_cmd.append_view(std::string_view(" --security-opt no-new-privileges")); // no new privs
    // resource limits
    docker_cmd.append_view(std::string_view(" --pids-limit=32 --memory=128m --memory-swap=256m --cpus=0.25 --ulimit core=0"));
    // make root filesystem read-only (only /work will be writable via a volume/tmpfs)
    docker_cmd.append_view(std::string_view(" --read-only"));
    docker_cmd.append_view(std::string_view(" --tmpfs /tmp:rw,mode=1777 -e TMPDIR=/work"));
    // mount the host dir
    // NOTE: quoting is important: we put the host_dir in double quotes
    docker_cmd.append_view(std::string_view(" -v \""))
    docker_cmd.append_string(host_dir)
    docker_cmd.append_view(std::string_view(":/work:rw\" "))
    docker_cmd.append_string(image_name)
    docker_cmd.append_view(std::string_view(" sh /work/run_compile.sh"))
    return docker_cmd
}

public func run_docker(container_name: &std.string, host_dir: &std.string, image_name: &std.string) : ExecResult {
    var docker_cmd = docker_run_command(container_name, host_dir, image_name)
    return run_command(docker_cmd.to_view())
}

public func run_docker_with_timeout(container_name: &std.string, host_dir: &std.string, image_name: &std.string) : ExecResult {
    // The process runner kills the child when the timeout elapses.
    var docker_cmd = docker_run_command(container_name, host_dir, image_name)
    return run_command(docker_cmd.to_view(), 10 * 1000)
}


func compile_files_in_docker(settings : &CompileSettings, outputType : OutputType, files : &mut std::vector<std::pair<std::string, std::string>>) : DockerCompilationResult {
    // generate safe random id (as you already do)
    var r1 = generate_random_32bit()
    var r2 = generate_random_32bit()
    var dir_name = std::string()
    dir_name.append_string(&base64_encode_32bit(r1))
    dir_name.append_string(&base64_encode_32bit(r2))

    var host_dir = std::string()

    if(def.windows || def.debug) {
        host_dir.append_view(std::string_view("./play-"))
    } else {
        host_dir.append_view(std::string_view("/home/playground/app/play-"))
    }

    host_dir.append_string(&dir_name)

    var created = fs::create_dir(path::Path.new(std::str.make_view(host_dir.to_view())))
    if (created is std.Result.Err) {
        var Err(error) = created else unsafe { unreachable }
        var msg = error.message()
        var res = DockerCompilationResult()
        res.status = -1
        var error_msg = &mut res.error_msg;
        error_msg.append_expr(`couldn't create workspace dir at '${host_dir}' because '${msg}'`)
        return res
    }

    // set the permissions
    var perm_res = unsafe(fs::raw::set_permissions(host_dir.data(), 0o755));
    if (perm_res is std.Result.Err) {
        // cleanup and return error
        fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())));
        var res = DockerCompilationResult()
        res.status = -1
        var error_msg = &mut res.error_msg;
        error_msg.append_expr(`couldn't set permissions on host directory '${host_dir}'`)
        return res
    }

    // write each file into host_dir; validate file names
    while (!files.empty()) {
        var file = files.pop_unchecked()
        if (!is_valid_filename(file.first.to_view())) {
            var res = DockerCompilationResult()
            res.status = -1
            var error_msg = &mut res.error_msg;
            error_msg.append_expr(`invalid file name`)
            // cleanup
            fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())))
            return res
        }
        if (file.second.size() > 5000) {
            var res = DockerCompilationResult()
            res.status = -1
            var error_msg = &mut res.error_msg;
            error_msg.append_expr(`file too large`)
            fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())))
            return res
        }
        var file_path = std::string()
        // normalize path join with forward slash inside workspace
        file_path.append_string(&host_dir)
        // ensure backslash on Windows and forward slash on POSIX inside host path is OK; Docker will map host path
        if (file_path.size() > 0 && file_path.at(file_path.size() - 1) != '/' && file_path.at(file_path.size() - 1) != '\\') {
            file_path.append_view(std::string_view("/"))
        }
        file_path.append_string(&file.first)
        var written = fs::write(path::Path.new(std::str.make_view(file_path.to_view())), file.second.as_bytes())
        if (written is std.Result.Err) {
            var Err(err) = written else unsafe { unreachable };
            var msg = err.message()
            unsafe { printf("failed writing text file to path %s because %s\n", file_path.data(), msg.data()); }
            var res = DockerCompilationResult()
            res.status = -1
            var error_msg = &mut res.error_msg;
            error_msg.append_expr(`couldn't write file '${file_path}' in workspace '${msg}'`)
            fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())))
            return res
        }
        var perm = unsafe(fs::raw::set_permissions(file_path.data(), 0o755))
        if(perm is std.Result.Err) {
            var Err(err) = perm else unsafe { unreachable };
            var msg = err.message()
            unsafe { printf("failed to set permissions on path %s because %s\n", file_path.data(), msg.data()); }
        }
    }

    // // prepare the command you already create in your original code (cmake/Compiler invocation).
    // var command = std::vector<std::string>()
    // // example: you previously did command.push("cmake-build-debugubuntu/Compiler") etc
    // // reproduce that here:
    // var modFilePath = std::string()
    // // modFilePath.append_string(host_dir)
    // modFilePath.append_view(std::string_view("chemical.mod"))
    // command.push(std::string("chemical"))
    // command.push(modFilePath)
    // command.push(std::string("--no-cache"))
    // command.push(std::string("-o"))
    // var outputFilePath = std::string()
    // // outputFilePath.append_string(host_dir)
    // outputFilePath.append_view(std::string_view("build.exe"))
    // command.push(outputFilePath.copy())
    // if (outputType == OutputType.CTranslation) {
    //     command.push(std::string("-jt"))
    //     command.push(std::string("2c"))
    // } else if(outputType == OutputType.LLVMIR) {
    //     command.push(std::string("-jt"))
    //     command.push(std::string("inter"))
    //     command.push(std::string("-out-ll-all"))
    // } else {
    //     command.push(std::string("&&"))
    //     command.push(outputFilePath.copy())
    // }

    var outputFilePath = std::string_view("build.exe")

    // write entrypoint script into host_dir
    var wr = write_entrypoint_script_new(settings, outputType, host_dir.copy())
    if (wr is std.Result.Err) {
        var res = DockerCompilationResult()
        res.status = -1
        var error_msg = &mut res.error_msg;
        error_msg.append_expr(`couldn't write entrypoint script`)
        fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())))
        return res
    }

    if(!def.windows) {
        const esc = shell_escape_single_quotes(host_dir.copy());

        // 1) clear any ACLs recursively (harmless if none)
        var cmd_clear_acl = std::string();
        cmd_clear_acl.append_view(std::string_view("setfacl -bR '"));
        cmd_clear_acl.append_string(&esc);
        cmd_clear_acl.append_view(std::string_view("' 2>/dev/null || true"));
        var rc1 = run_command(cmd_clear_acl.to_view());
        if (rc1.status != 0) {
            unsafe { printf("warning: setfacl returned %d (ignored)\n", rc1.status); }
        }

        // 2) set sane unix permissions: dirs get +x (X), files get rw for owner/group, r for others
        var cmd_chmod = std::string();
        cmd_chmod.append_view(std::string_view("chmod -R u=rwX,g=rwX,o=rx '"));
        cmd_chmod.append_string(&esc);
        cmd_chmod.append_view(std::string_view("' 2>/dev/null || true"));
        var rc2 = run_command(cmd_chmod.to_view());
        if (rc2.status != 0) {
            unsafe { printf("warning: chmod returned %d (ignored)\n", rc2.status); }
        }

        // 3) chown everything to the unprivileged container user (UID 1000) so builds can write
        var cmd_chown = std::string();
        cmd_chown.append_view(std::string_view("chown -R 1000:1000 '"));
        cmd_chown.append_string(&esc);
        cmd_chown.append_view(std::string_view("' 2>/dev/null || true"));
        var rc3 = run_command(cmd_chown.to_view());
        if (rc3.status != 0) {
            unsafe { printf("warning: chown returned %d (ignored)\n", rc3.status); }
        }
    }

    // Build docker run CLI string.
    // We mount host_dir -> /work inside container and run "sh /work/run_compile.sh"
    var container_name = std::string()
    container_name.append_view(std::string_view("chemical-play-"))
    container_name.append_string(&dir_name)

    var image_name = std::string()
    image_name.append_view(std::string_view("chemicallang/chemical:"))
    image_name.append_view(docker_tag_suffix(settings.version))

    // run the docker command using your run_command helper (captures combined stdout+stderr)
    var procRes = run_docker_with_timeout(&container_name, &host_dir, &image_name)
    // procRes.status is exit code of docker run (if docker CLI succeeded it will be the exit code of the process inside container).
    // procRes.output is combined stdout+stderr from docker run

    // read the expected output file from host_dir
    var finalOutPath = std::string()
    if (outputType == OutputType.CTranslation) {
        finalOutPath.append_string(&host_dir)
        finalOutPath.append('/');
        finalOutPath.append_view(&outputFilePath)
    } else if(outputType == OutputType.LLVMIR) {
        finalOutPath.append_string(&host_dir)
        finalOutPath.append_view(std::string_view("/build/main/llvm_ir.ll"))
    } else if(outputType == OutputType.AssemblyOutput) {
        finalOutPath.append_string(&host_dir)
        finalOutPath.append_view(std::string_view("/build/main/mod_asm.s"))
    } else {
        // keep final output path empty, as no file to read
    }

    var read_res = fs::read_to_string(path::Path.new(std::str.make_view(finalOutPath.to_view())))
    var out_file_content = std::string()
    if(finalOutPath.empty()) {
        out_file_content.append_string(&procRes.output)
    } else {
        if (read_res is std.Result.Err) {
            var Err(err) = read_res else unsafe { unreachable };
            var msg = err.message()
            // Could not read output — return whatever logs we have
            var res = DockerCompilationResult()
            res.status = procRes.status
            res.stdout_and_stderr = std::replace(&mut procRes.output, std::string())
            res.output = std::string() // empty
            var error_msg = &mut res.error_msg;
            error_msg.append_expr(`couldn't read output file '${finalOutPath}' because ${msg}`)
            // cleanup
            var rem_res = fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())))
            if (rem_res is std.Result.Err) {
                // print removal error but continue
                var Err(err2) = rem_res else unsafe { unreachable }
                var msg2 = err2.message()
                unsafe { printf("error removing directory at '%s' with message '%s'\n", host_dir.data(), msg2.data()); }
            }
            return res
        } else {
            var Ok(value) = read_res else unsafe { unreachable }
            out_file_content.append_view(value.to_view())
        }
    }

    // cleanup host_dir
    var rem_res2 = fs::remove_dir_all(path::Path.new(std::str.make_view(host_dir.to_view())))
    if (rem_res2 is std.Result.Err) {
        var Err(err) = rem_res2 else unsafe { unreachable }
        var msg = err.message()
        unsafe { printf("error removing directory at '%s' with message '%s'\n", host_dir.data(), msg.data()); }
    }

    // return success
    var cres = DockerCompilationResult()
    cres.status = procRes.status
    cres.stdout_and_stderr = std::replace(&mut procRes.output, std::string())
    cres.output = out_file_content
    return cres
}

# Device tree build rules.

load("@kernel_toolchain_info//:dict.bzl", "CLANG_VERSION")
load("//build/kernel/kleaf:hermetic_tools.bzl", "hermetic_toolchain")

DtIncludesInfo = provider(
    doc = "Include directories for device tree sources.",
    fields = {
        "dirs": "list of include directories (paths in the execroot)",
        "files": "depset of the header files",
    },
)

# scripts/Makefile.lib, KBUILD_EXTRA_WARN unset; -@ is DTC_FLAGS of
# build.config.msm.common (every dtb/dtbo is built with symbols).
_DTC_FLAGS = [
    "-@",
    "-Wno-interrupt_provider",
    "-Wno-unique_unit_address",
    "-Wno-unit_address_vs_reg",
    "-Wno-avoid_unnecessary_addr_size",
    "-Wno-alias_paths",
    "-Wno-graph_child_address",
    "-Wno-simple_bus_reg",
]

def _dt_headers_impl(ctx):
    dirs = []
    files = []

    # <dt-bindings/...> of the kernel: the directory containing dt-bindings/.
    kernel_files = ctx.files.kernel
    if kernel_files:
        path = kernel_files[0].path
        if "/dt-bindings/" not in path:
            fail("{}: {} is not under a dt-bindings/ directory".format(ctx.label, path))
        dirs.append(path[:path.index("/dt-bindings/")])
        files += kernel_files

    # Techpack headers, staged at the path the device trees include them by.
    staged_root = ctx.label.name + "/include"
    for target, include_path in ctx.attr.hdrs.items():
        srcs = target.files.to_list()
        if len(srcs) != 1:
            fail("{}: {} must be a single file".format(ctx.label, target.label))
        staged = ctx.actions.declare_file("{}/{}".format(staged_root, include_path))
        ctx.actions.symlink(output = staged, target_file = srcs[0])
        files.append(staged)
    if ctx.attr.hdrs:
        dirs.append("/".join([p for p in [
            ctx.bin_dir.path,
            ctx.label.workspace_root,
            ctx.label.package,
            staged_root,
        ] if p]))

    return [
        DefaultInfo(files = depset(files)),
        DtIncludesInfo(dirs = dirs, files = depset(files)),
    ]

dt_headers = rule(
    implementation = _dt_headers_impl,
    doc = "Include directories for device trees.",
    attrs = {
        "kernel": attr.label(
            allow_files = True,
            doc = "kernel include/dt-bindings/** files",
        ),
        "hdrs": attr.label_keyed_string_dict(
            allow_files = [".h"],
            doc = "header file -> path the device trees include it by",
        ),
    },
)

def _dt_compile_impl(ctx):
    src = ctx.file.src
    out = ctx.actions.declare_file(ctx.attr.out)
    clang = [f for f in ctx.files._clang if f.basename == "clang.real"]
    if not clang:
        fail("{}: clang.real not found in {}".format(ctx.label, ctx.attr._clang.label))
    clang = clang[0]

    # The root of this repo first: the sources include each other by their
    # path in it.
    include_dirs = ["/".join([p for p in [ctx.label.workspace_root, ctx.label.package] if p])]
    include_files = []
    for target in ctx.attr.includes:
        info = target[DtIncludesInfo]
        include_dirs += info.dirs
        include_files.append(info.files)

    # The sources use #include only (no dtc /include/ or /incbin/), so dtc
    # needs no include path.
    cpp = [
        clang.path,
        "-E",
        "-nostdinc",
    ] + ["-I" + d for d in include_dirs] + [
        "-undef",
        "-D__DTS__",
        "-x",
        "assembler-with-cpp",
        "-o",
        "-",
        src.path,
    ]
    dtc = [ctx.executable._dtc.path, "-o", out.path, "-b", "0"] + _DTC_FLAGS + ["-"]

    ctx.actions.run_shell(
        mnemonic = "DtCompile",
        inputs = depset([src] + ctx.files.srcs, transitive = include_files),
        outputs = [out],
        tools = depset([ctx.executable._dtc] + ctx.files._clang),
        progress_message = "Compiling device tree %{input}",
        command = "set -eo pipefail\n{} | {}".format(" ".join(cpp), " ".join(dtc)),
    )
    return DefaultInfo(files = depset([out]))

dt_compile = rule(
    implementation = _dt_compile_impl,
    doc = "Compile a .dts to a .dtb or .dtbo (/plugin/) like kbuild.",
    attrs = {
        "src": attr.label(mandatory = True, allow_single_file = [".dts"]),
        "srcs": attr.label_list(
            allow_files = True,
            doc = "the sources it may include (dtsi, ...), by their path from the repo root",
        ),
        "includes": attr.label_list(providers = [DtIncludesInfo]),
        "out": attr.string(mandatory = True),
        # The kernel's clang (CLANG_VERSION of common/build.config.constants).
        "_clang": attr.label(
            default = "//prebuilts/clang/host/linux-x86/clang-{}:binaries".format(CLANG_VERSION),
            cfg = "exec",
        ),
        "_dtc": attr.label(
            default = "@dtc//:dtc",
            executable = True,
            cfg = "exec",
        ),
    },
)

def _dt_apply_impl(ctx):
    out = ctx.actions.declare_file(ctx.attr.out)
    base = ctx.file.base
    overlays = ctx.files.overlays
    if not overlays:
        ctx.actions.symlink(output = out, target_file = base)
        return DefaultInfo(files = depset([out]))
    ctx.actions.run(
        mnemonic = "DtApply",
        executable = ctx.executable._fdtoverlay,
        arguments = ["-i", base.path, "-o", out.path] + [f.path for f in overlays],
        inputs = [base] + overlays,
        outputs = [out],
        progress_message = "Applying device tree overlays %{label}",
    )
    return DefaultInfo(files = depset([out]))

dt_apply = rule(
    implementation = _dt_apply_impl,
    doc = "Apply overlays to a base dtb with fdtoverlay.",
    attrs = {
        "base": attr.label(mandatory = True, allow_single_file = [".dtb"]),
        "overlays": attr.label_list(allow_files = [".dtbo"], doc = "in order"),
        "out": attr.string(mandatory = True),
        "_fdtoverlay": attr.label(
            default = "@dtc//:fdtoverlay",
            executable = True,
            cfg = "exec",
        ),
    },
)

def _merge_dtbos_impl(ctx):
    hermetic_tools = hermetic_toolchain.get(ctx)
    out = ctx.actions.declare_file(ctx.attr.out)

    base = ctx.file.base
    overlays = ctx.files.overlays
    dtb = ctx.file.dtb

    if overlays:
        merge_cmd = "{fdtoverlaymerge} -i {base} {overlays} -o {out}".format(
            fdtoverlaymerge = ctx.executable._fdtoverlaymerge.path,
            base = base.path,
            overlays = " ".join([f.path for f in overlays]),
            out = out.path,
        )
    else:
        # Nothing to merge: the board overlay as is (still validated below).
        merge_cmd = "cp {base} {out}".format(base = base.path, out = out.path)

    applied = out.path + ".applied.dtb"
    command = hermetic_tools.setup + """
        {merge_cmd}
        # Make sure the merged overlay applies to the SoC device tree.
        # ufdt_apply_overlay only says that the fixups failed: the check names
        # the node and property of each bad reference.
        if ! ufdt_apply_overlay {dtb} {out} {applied} >/dev/null 2>&1; then
            echo "ERROR: {out_name} does not apply to {dtb_name}:" >&2
            python3 {check} {dtb} {out} >&2
            exit 1
        fi
        # ufdt_apply_overlay only checks the fixups: fdtoverlaymerge can
        # leave a phandle to no node in a property of a node that an earlier
        # overlay added, with no fixup for it. dtc checks the phandles of the
        # properties it knows (clocks, *-supply, *-gpios, pinctrl-N, ...).
        dangling=$({dtc} -I dtb -O dtb -o /dev/null {applied} 2>&1 | grep phandle || true)
        rm -f {applied}
        if [ -n "$dangling" ]; then
            echo "ERROR: {out_name} applied to {dtb_name} has dangling phandles:" >&2
            echo "$dangling" >&2
            exit 1
        fi
    """.format(
        merge_cmd = merge_cmd,
        dtb = dtb.path,
        dtb_name = dtb.basename,
        dtc = ctx.executable._dtc.path,
        check = ctx.file._dtbo_check.path,
        applied = applied,
        out = out.path,
        out_name = out.basename,
    )

    ctx.actions.run_shell(
        mnemonic = "MergeDtbos",
        inputs = [base, dtb, ctx.file._dtbo_check] + overlays,
        outputs = [out],
        tools = depset([ctx.executable._fdtoverlaymerge, ctx.executable._dtc], transitive = [hermetic_tools.deps]),
        progress_message = "Merging device tree overlays %{label}",
        command = command,
    )
    return DefaultInfo(files = depset([out]))

merge_dtbos = rule(
    implementation = _merge_dtbos_impl,
    doc = "Merge a board overlay with more overlays into one .dtbo and validate it.",
    attrs = {
        "base": attr.label(
            mandatory = True,
            allow_single_file = [".dtbo"],
            doc = "board overlay: its root properties (board-id, ...) are kept",
        ),
        "overlays": attr.label_list(
            allow_files = [".dtbo"],
            doc = "overlays merged into base, in order (later ones win)",
        ),
        "dtb": attr.label(
            mandatory = True,
            allow_single_file = [".dtb"],
            doc = "SoC device tree the result must apply to",
        ),
        "out": attr.string(mandatory = True),
        "_fdtoverlaymerge": attr.label(
            default = "@dtc//:fdtoverlaymerge",
            executable = True,
            cfg = "exec",
        ),
        "_dtc": attr.label(
            default = "@dtc//:dtc",
            executable = True,
            cfg = "exec",
        ),
        "_dtbo_check": attr.label(
            default = "//devicetree:tools/dtbo_check.py",
            allow_single_file = True,
        ),
    },
    toolchains = [hermetic_toolchain.type],
)

def _dtbo_image_impl(ctx):
    hermetic_tools = hermetic_toolchain.get(ctx)
    out = ctx.actions.declare_file(ctx.attr.out)

    command = hermetic_tools.setup + """
        mkdtimg create {out} {flags} {srcs}
    """.format(
        out = out.path,
        flags = " ".join(ctx.attr.flags),
        srcs = " ".join([f.path for f in ctx.files.srcs]),
    )

    ctx.actions.run_shell(
        mnemonic = "DtboImage",
        inputs = ctx.files.srcs,
        outputs = [out],
        tools = hermetic_tools.deps,
        progress_message = "Creating dtbo image %{label}",
        command = command,
    )
    return DefaultInfo(files = depset([out]))

dtbo_image = rule(
    implementation = _dtbo_image_impl,
    doc = "Pack .dtbo files into a dtbo image with mkdtimg.",
    attrs = {
        "srcs": attr.label_list(mandatory = True, allow_files = [".dtbo"]),
        "out": attr.string(mandatory = True),
        "flags": attr.string_list(doc = "global mkdtimg options, e.g. --page_size=4096"),
    },
    toolchains = [hermetic_toolchain.type],
)

def _compile(compiled, src, ext, srcs, includes):
    """dt_compile target for src, defined once per package; returns its label."""

    # qcom/audio/parrot-audio.dts -> obj_qcom_audio_parrot-audio
    name = "obj_" + src.removesuffix(".dts").replace("/", "_")
    if name not in compiled:
        dt_compile(
            name = name,
            src = src,
            srcs = srcs,
            includes = includes,
            out = "obj/" + src.removesuffix(".dts") + ext,
        )
        compiled[name] = True
    return ":" + name

def define_devicetrees(socs, platforms, srcs, includes):
    """Defines the device tree targets of all SoCs and platforms.

    Per platform:
      :<platform>_dtb                 out/<platform>/<dtb>: base dtb + SoC overlays
    Per platform and device:
      :<platform>_<device>_dtbo       out/<platform>/<device>.dtbo (merged)
      :<platform>_<device>_dtbo_img   out/<platform>/dtbo-<device>.img
      :<platform>_dt                  the platform's dtb, dtbo and dtbo images

    Args:
      socs: SoC table (SOCS of qcom/socs.bzl)
      platforms: platform table (PLATFORMS of somc/platforms.bzl)
      srcs: all device tree sources (for relative includes)
      includes: dt_headers targets
    """
    compiled = {}
    compile = lambda src, ext: _compile(compiled, src, ext, srcs, includes)

    for platform, cfg in platforms.items():
        soc = socs[cfg.soc]
        dt_apply(
            name = "{}_dtb".format(platform),
            base = compile(soc.dtb, ".dtb"),
            overlays = [compile(o, ".dtbo") for o in soc.overlays],
            out = "out/{}/{}.dtb".format(platform, soc.dtb.split("/")[-1].removesuffix(".dts")),
            visibility = ["//visibility:public"],
        )

        images = []
        for device, overlays in cfg.devices.items():
            dtbos = [compile(o, ".dtbo") for o in overlays]
            merge_dtbos(
                name = "{}_{}_dtbo".format(platform, device),
                base = dtbos[0],
                overlays = dtbos[1:],
                dtb = ":{}_dtb".format(platform),
                out = "out/{}/{}.dtbo".format(platform, device),
            )
            dtbo_image(
                name = "{}_{}_dtbo_img".format(platform, device),
                srcs = [":{}_{}_dtbo".format(platform, device)],
                out = "out/{}/dtbo-{}.img".format(platform, device),
            )
            images += [
                ":{}_{}_dtbo".format(platform, device),
                ":{}_{}_dtbo_img".format(platform, device),
            ]

        native.filegroup(
            name = "{}_dt".format(platform),
            srcs = [":{}_dtb".format(platform)] + images,
            visibility = ["//visibility:public"],
        )

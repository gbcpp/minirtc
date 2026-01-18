package("openh264")
    set_homepage("http://www.openh264.org/")
    set_description("OpenH264 is a codec library which supports H.264 encoding and decoding.")
    set_license("BSD-2-Clause")

    set_urls("https://github.com/cisco/openh264/archive/refs/tags/$(version).tar.gz",
             "https://github.com/cisco/openh264.git")

    add_versions("v2.6.0", "558544ad358283a7ab2930d69a9ceddf913f4a51ee9bf1bfb9e377322af81a69")
    add_versions("v2.4.1", "8ffbe944e74043d0d3fb53d4a2a14c94de71f58dbea6a06d0dc92369542958ea")
    add_versions("v2.1.1", "af173e90fce65f80722fa894e1af0d6b07572292e76de7b65273df4c0a8be678")

    if is_plat("linux") then
        add_syslinks("pthread", "rt")
    end

    add_deps("meson", "ninja", "nasm")

    on_load("windows", function (package)
        if package:is_plat("windows") and package:is_arch("arm.*") and (not package:is_precompiled()) then
            package:add("deps", "strawberry-perl")
        end
    end)

    on_install("windows", "linux", "macosx", function (package)
        if package:version():ge("2.4.1") then
            import("package.tools.meson")

            local opt = {}
            opt.envs = meson.buildenvs(package)
            -- add gas-preprocessor to PATH
            if package:is_plat("windows") and package:is_arch("arm.*") then
                opt.envs.PATH = path.join(os.programdir(), "scripts") .. path.envsep() .. opt.envs.PATH
            end

            if package:is_plat("linux") and package:has_tool("cc", "clang", "clangxx") then
                opt.ldflags = "-lstdc++"
                opt.shflags = "-lstdc++"
            end

            -- Fix C++ standard library header not found issue on macOS
            if package:is_plat("macosx") then
                -- Set SDKROOT to help compiler find system headers
                if not opt.envs.SDKROOT or opt.envs.SDKROOT == "" then
                    local sdkroot = os.getenv("SDKROOT")
                    if not sdkroot or sdkroot == "" then
                        -- Try to get SDK path from xcode-select
                        sdkroot = "/Applications/Xcode.app/Contents/Developer/Platforms/MacOSX.platform/Developer/SDKs/MacOSX.sdk"
                    end
                    if sdkroot and sdkroot ~= "" then
                        opt.envs.SDKROOT = sdkroot
                    end
                end
                -- Set CXXFLAGS to ensure C++ standard library headers are found
                local cxxflags = opt.envs.CXXFLAGS or ""
                if not cxxflags:match("-stdlib=libc%+%+") then
                    if cxxflags ~= "" then
                        cxxflags = cxxflags .. " "
                    end
                    cxxflags = cxxflags .. "-stdlib=libc++"
                    opt.envs.CXXFLAGS = cxxflags
                end
                -- Ensure CXX is set to clang++ for proper C++ standard library support
                if not opt.envs.CXX or opt.envs.CXX == "" then
                    local cxx = os.getenv("CXX")
                    if not cxx or cxx == "" then
                        cxx = "clang++"
                    end
                    opt.envs.CXX = cxx
                end
            end

            local configs = {"-Dtests=disabled"}
            table.insert(configs, "-Ddefault_library=" .. (package:config("shared") and "shared" or "static"))
            -- Set C++ standard for meson to ensure proper C++ library detection
            if package:is_plat("macosx") then
                table.insert(configs, "-Dcpp_std=c++11")
            end
            meson.install(package, configs, opt)
        else
            import("package.tools.meson").build(package, {"-Dtests=disabled"}, {buildir = "out"})
            import("package.tools.ninja").install(package, {}, {buildir = "out"})
            if package:config("shared") then
                os.tryrm(path.join(package:installdir("lib"), "libopenh264.a"))
            else
                os.tryrm(path.join(package:installdir("lib"), "libopenh264.so*"))
                os.tryrm(path.join(package:installdir("lib"), "openh264.lib"))
                os.tryrm(path.join(package:installdir("bin"), "openh264-*.dll"))
            end
            if package:is_plat("windows") then
                os.trymv(path.join(package:installdir("lib"), "libopenh264.a"), path.join(package:installdir("lib"), "openh264.lib"))
            end
        end
    end)

    on_test(function (package)
        assert(package:has_cxxfuncs("WelsGetCodecVersion", {includes = "wels/codec_api.h"}))
    end)
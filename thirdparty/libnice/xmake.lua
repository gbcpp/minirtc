package("libnice")
    set_kind("library")
    set_homepage("https://libnice.freedesktop.org/")
    set_description("libnice is an implementation of the IETF's Interactive Connectivity Establishment (ICE) standard")

    add_urls("https://gitlab.freedesktop.org/libnice/libnice/-/archive/$(version)/libnice-$(version).tar.gz")

    add_deps("meson", "glib 2.84.1", "openssl3 3.3.2", "pkg-config")

    on_install(function (package)
        import("package.tools.meson")
        
        if package:is_plat("windows") then
            io.replace("meson.build",
                "syslibs += [cc.find_library('ws2_32')]",
                "syslibs += [cc.find_library('ws2_32')]\n  syslibs += [cc.find_library('crypt32')]",
                {plain = true})
        end

        -- Remove glib.wrap to prevent meson from trying to download glib as fallback
        local glib_wrap = path.join("subprojects", "glib.wrap")
        if os.isfile(glib_wrap) then
            os.rm(glib_wrap)
        end

        local  configs = {
            "-Ddefault_library=static",
            "-Dgstreamer=disabled",
            "-Dexamples=disabled",
            "-Dtests=disabled",
            "-Dgtk_doc=disabled",
            "-Dcrypto-library=openssl",
            "-Dintrospection=disabled",
            "--wrap-mode=nofallback"
        }

        local opt = {}
        opt.envs = meson.buildenvs(package)
        -- Set PKG_CONFIG_PATH to help find glib
        local glib_package = package:dep("glib")
        if glib_package then
            local glib_libdir = path.join(glib_package:installdir(), "lib")
            local glib_sharedir = path.join(glib_package:installdir(), "share")
            local pkg_config_path = opt.envs.PKG_CONFIG_PATH or os.getenv("PKG_CONFIG_PATH") or ""
            if pkg_config_path ~= "" then
                pkg_config_path = pkg_config_path .. path.envsep()
            end
            pkg_config_path = pkg_config_path .. path.join(glib_libdir, "pkgconfig")
            if os.isdir(path.join(glib_sharedir, "pkgconfig")) then
                pkg_config_path = pkg_config_path .. path.envsep() .. path.join(glib_sharedir, "pkgconfig")
            end
            opt.envs.PKG_CONFIG_PATH = pkg_config_path
        end

        meson.install(package, configs, opt)
    end)

    on_test(function (package)
        assert(package:has_cfuncs("nice_agent_new", {includes = "nice/agent.h"}))
    end)

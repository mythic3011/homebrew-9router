class NineRouter < Formula
  desc "Route AI coding tools across providers and models"
  homepage "https://github.com/decolua/9router"
  url "https://registry.npmjs.org/9router/-/9router-0.5.45.tgz"
  sha256 "e102bd7a2f09861ce2371f2e8eb61c6bf2fa6e3039f2046a9bfd5aec0aacf980"
  license "MIT"

  depends_on "node"

  # 0.5.40 omitted this direct CLI dependency. New releases bundle CLI runtime
  # dependencies; retain the pinned fallback so this initial Formula is complete.
  resource "node-machine-id" do
    url "https://registry.npmjs.org/node-machine-id/-/node-machine-id-1.1.12.tgz"
    sha256 "a4a345d6193582268871d0ad90862c89857fe58610d9b87d4f6a978ff37452f6"
  end

  def install
    # Published releases through 0.5.45 predate NINEROUTER_PACKAGE_MANAGER.
    # Patch only those immutable releases to prevent user-home npm installs.
    if version <= Version.new("0.5.45")
      inreplace "cli.js" do |s|
        s.gsub! "try { ensureSqliteRuntime({ silent: true }); } catch {}",
                "if (process.env.NINEROUTER_PACKAGE_MANAGER !== \"homebrew\") { " \
                "try { ensureSqliteRuntime({ silent: true }); } catch {} }"
        s.gsub! "try { ensureTrayRuntime({ silent: true }); } catch {}",
                "if (process.env.NINEROUTER_PACKAGE_MANAGER !== \"homebrew\") { " \
                "try { ensureTrayRuntime({ silent: true }); } catch {} }"
        s.gsub! "const INSTALL_CMD_LATEST = `npm i -g ${APP_NAME}@latest --prefer-online`;",
                "const INSTALL_CMD_LATEST = " \
                "process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\" ? " \
                "\"brew update && brew upgrade 9router\" : " \
                "`npm i -g ${APP_NAME}@latest --prefer-online`;"
        s.gsub! "  -t, --tray          Run in system tray mode (background)",
                "  -t, --tray          Run without the TUI (tray unavailable in Homebrew)"
        s.gsub! "  const initTrayIcon = () => {",
                "  const initTrayIcon = () => { " \
                "if (process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\") return null;"
        s.gsub! "      console.log(\"\\n💡 Router is now running in system tray. Close this terminal if you want.\");",
                "      console.log(process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\" ? " \
                "\"\\n💡 Router is running without a terminal interface.\" : " \
                "\"\\n💡 Router is now running in system tray. Close this terminal if you want.\");"
        s.gsub! "      console.log(\"   Right-click tray icon to open dashboard or quit.\\n\");",
                "      console.log(process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\" ? " \
                "\"   Homebrew installations do not enable the unsigned x86-only tray helper.\\n\" : " \
                "\"   Right-click tray icon to open dashboard or quit.\\n\");"
      end

      inreplace "hooks/sqliteRuntime.js" do |s|
        s.gsub! "const runtimeNm = getRuntimeNodeModules();",
                "const runtimeNm = process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\" " \
                "? null : getRuntimeNodeModules();"
      end

      inreplace "src/cli/tray/tray.js" do |s|
        s.gsub! "function initTray(options) {",
                "function initTray(options) { " \
                "if (process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\") return null;"
        s.gsub! "function resolveSystray() {",
                "function resolveSystray() { " \
                "if (process.env.NINEROUTER_PACKAGE_MANAGER === \"homebrew\") return null;"
      end
    end

    libexec.install Dir["*"]

    node_machine_id = libexec/"node_modules/node-machine-id"
    unless node_machine_id.exist?
      resource("node-machine-id").stage do
        node_machine_id.install Dir["*"]
      end
    end

    (bin/"9router").write_env_script libexec/"cli.js",
      PATH:                       "#{formula_opt_bin("node")}:$PATH",
      NINEROUTER_PACKAGE_MANAGER: "homebrew"
  end

  test do
    ENV["HOME"] = testpath
    assert_match version.to_s, shell_output("#{bin}/9router --version")
    assert_match "Usage: 9router", shell_output("#{bin}/9router --help")
    assert_match "tray unavailable in Homebrew", shell_output("#{bin}/9router --help")

    external_runtime = testpath/"external-runtime"
    fake_systray = external_runtime/"runtime/node_modules/systray2"
    fake_systray.mkpath
    marker = testpath/"user-runtime-loaded"
    (fake_systray/"index.js").write <<~JS
      require("node:fs").writeFileSync(#{marker.to_s.dump}, "loaded");
      module.exports = { default: class FakeTray {} };
    JS
    tray_script = libexec/"src/cli/tray/tray.js"
    tray_result = shell_output(
      "DATA_DIR=#{external_runtime} #{Formula["node"].opt_bin}/node -e " \
      "'const tray = require(process.argv[1]); " \
      "console.log(tray.initTray({ port: 1 }) === null);' #{tray_script}"
    )
    assert_equal "true", tray_result.strip
    refute_path_exists marker

    port = free_port
    spawn bin/"9router", "--no-browser", "--host", "127.0.0.1",
                         "--port", port.to_s, "--skip-update"
    shell_output("curl --silent --output /dev/null --retry 5 --retry-connrefused " \
                 "http://127.0.0.1:#{port}/")

    refute_path_exists testpath/".9router/runtime"
  end
end

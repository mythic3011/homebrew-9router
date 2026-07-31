# 9Router Homebrew Tap (Staging)

This is the reviewable staging tap for 9Router. It must be transferred to, or
recreated under, `decolua/homebrew-9router` before public installation commands
are advertised as official.

## Layout

```text
Aliases/9router -> ../Formula/nine-router.rb
Formula/nine-router.rb
.github/workflows/test-formula.yml
.github/workflows/update-formula.yml
scripts/update-formula.mjs
scripts/verify-npm-artifact.mjs
```

Homebrew Formula classes are Ruby constants, so the canonical Formula is
`nine-router`; the committed alias preserves the intended user command:

```bash
brew tap decolua/9router
brew install 9router
```

After the tap is promoted, users manage the installation with:

```bash
brew update
brew upgrade 9router
brew info 9router
brew uninstall 9router
```

The Formula injects `NINEROUTER_PACKAGE_MANAGER=homebrew`. 9Router uses this
mode to avoid runtime npm installation and `~/.9router/runtime` dependency
resolution. The Formula therefore owns the executable dependency graph.

Homebrew mode currently disables the system tray icon because
`systray2@2.1.4` ships an unsigned x86_64-only helper. `--tray` remains a
headless server mode, but it does not load the helper or inspect a user-owned
runtime directory. Tray support can return when signed ARM64 and x86_64
artifacts, or a native universal helper, are available.

## Maintainers

The update workflow reads npm release metadata, downloads the immutable tarball,
computes SHA-256, verifies bundled runtime dependencies, and opens a Formula PR.
Formula CI audits, source-installs, and tests the Formula on Intel and Apple
Silicon macOS runners.

For rollback, submit a Formula PR that uses a previous immutable npm tarball and
its SHA-256. Never overwrite or republish an npm version.

## References

- [Homebrew: How to Create and Maintain a Tap](https://docs.brew.sh/How-to-Create-and-Maintain-a-Tap)
- [Homebrew Formula Cookbook](https://docs.brew.sh/Formula-Cookbook)
- [OpenAI Codex Homebrew Cask](https://github.com/Homebrew/homebrew-cask/blob/HEAD/Casks/c/codex.rb)

class Outskirts < Formula
  desc "Finds unused code in Swift projects (community-maintained fork of Periphery)"
  homepage "https://github.com/tiny-earth-moon/outskirts"
  url "https://github.com/tiny-earth-moon/outskirts/archive/refs/tags/3.35.2.tar.gz"
  sha256 "ee568c10c7409a06a2531e58a183ecb01ef33c45b731f95c50b788584635ac35"
  license "MIT"
  head "https://github.com/tiny-earth-moon/outskirts.git", branch: "master"

  bottle do
    root_url "https://github.com/tiny-earth-moon/outskirts/releases/download/3.35.2"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "3dbc15fd852a91d7a06fe15ba98a096f5843d788c50a62ac5e696e33e2981c1d"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:       "58e379d75157e8c0b4ceee807b6bbbe8c3642fa0d892c69b3b233ce03a92724d"
    sha256 cellar: :any_skip_relocation, arm64_sequoia:     "f0931df93090f84434bb089f0304f12f6e5c27f670e996c3dda3799cd15d088e"
  end

  depends_on :macos
  depends_on xcode: "26.0"

  conflicts_with "periphery", because: "both install a `periphery` binary"
  conflicts_with "periphery-pro/tap/periphery-cli", because: "both install a `periphery` binary"

  def install
    # Swift Build (Xcode 27.3 and later) runs the C compiler with a reset environment, and Homebrew's
    # compiler shims, set in CC and CXX, refuse to run without theirs: the toolchain's clang is used instead.
    ENV.delete "CC"
    ENV.delete "CXX"
    args = %w[--disable-sandbox -c release --product outskirts]
    # outskirts links @rpath/libIndexStore.dylib and the vendored IndexStore target only adds the building
    # Xcode to the rpath, e.g. /Applications/Xcode_27.3.app on a CI runner. A bottle must find
    # the library on the user's machine: the default Xcode location first, then the Command Line
    # Tools, which homebrew-core's periphery formula also relies on.
    if build.bottle?
      args += %w[-Xlinker -rpath -Xlinker
                 /Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/lib
                 -Xlinker -rpath -Xlinker /Library/Developer/CommandLineTools/usr/lib]
    end
    system "swift", "build", *args
    bin.install ".build/release/outskirts"
    bin.install_symlink "outskirts" => "periphery"
    generate_completions_from_executable(bin/"outskirts", "--generate-completion-script")
  end

  def caveats
    <<~EOS
      The bottle loads libIndexStore.dylib from /Applications/Xcode.app, or else from the
      Command Line Tools. If neither is installed there, build from source instead:
        brew reinstall --build-from-source outskirts
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/outskirts version")
    assert_match version.to_s, shell_output("#{bin}/periphery version")
  end
end

class Outskirts < Formula
  desc "Finds unused code in Swift projects (community-maintained fork of Periphery)"
  homepage "https://github.com/tiny-earth-moon/outskirts"
  url "https://github.com/tiny-earth-moon/outskirts/archive/refs/tags/3.34.5.tar.gz"
  sha256 "6f6fb27a256a792613ce63c2fed07afd0e24a8020fcd4b2d6c0a08e6c53d2ec6"
  license "MIT"
  head "https://github.com/tiny-earth-moon/outskirts.git", branch: "master"

  bottle do
    root_url "https://github.com/tiny-earth-moon/outskirts/releases/download/3.34.5"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "7ebb36b86df6916c02e5deb31bfae3fd378fe28c8947acfbf0162656dc0ab442"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:       "21e8b3294d4679ad14e41c329fbd11837bf83914297a4c13714a21a775ef2e90"
    sha256 cellar: :any_skip_relocation, arm64_sequoia:     "ada1660fc1125ce993c86be59233095315fb675550f1e96165d3687e6c976ad7"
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

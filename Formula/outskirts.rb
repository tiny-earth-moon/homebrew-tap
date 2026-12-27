class Outskirts < Formula
  desc "Finds unused code in Swift projects (community-maintained fork of Periphery)"
  homepage "https://github.com/tiny-earth-moon/outskirts"
  url "https://github.com/tiny-earth-moon/outskirts/archive/refs/tags/3.35.1.tar.gz"
  sha256 "dc373ad2ec97ab6c62f1a2a04e4a360d69c9e07e68aaef6a054fc6b605e6db3e"
  license "MIT"
  head "https://github.com/tiny-earth-moon/outskirts.git", branch: "master"

  bottle do
    root_url "https://github.com/tiny-earth-moon/outskirts/releases/download/3.35.1"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "b5f9d0792c04a4c9b060156a1bd8c7805174364320c8d852085410575db62ae3"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:       "afe0d1674f3dbb6703e63a12093ab21e2837bad63427ce1539a31052dad27ee2"
    sha256 cellar: :any_skip_relocation, arm64_sequoia:     "e9e461b90821a812bf0cc00df84714d5f234575dc5ed423d82720f20a577006b"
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

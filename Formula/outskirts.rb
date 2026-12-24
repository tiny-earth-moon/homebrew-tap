class Outskirts < Formula
  desc "Finds unused code in Swift projects (community-maintained fork of Periphery)"
  homepage "https://github.com/tiny-earth-moon/outskirts"
  url "https://github.com/tiny-earth-moon/outskirts/archive/refs/tags/3.35.0.tar.gz"
  sha256 "fee70fd41f0c0cc7e3315d76a1c09f1699a6c151fe421d17bf0e2c180a8a4ebe"
  license "MIT"
  head "https://github.com/tiny-earth-moon/outskirts.git", branch: "master"

  bottle do
    root_url "https://github.com/tiny-earth-moon/outskirts/releases/download/3.35.0"
    sha256 cellar: :any_skip_relocation, arm64_golden_gate: "cbe748f6ee1a7ebc947fa543ef8c0b0f427a210301dcc25dee7a364fa6def3b2"
    sha256 cellar: :any_skip_relocation, arm64_tahoe:       "0810ac3434060cf812805d22afad5531e44d21179d4e49d948d5356807c7e4e5"
    sha256 cellar: :any_skip_relocation, arm64_sequoia:     "b9baa6e418c43c3f77ddb0b19585e6880591ece1a97095081b9c472b5c281395"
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

class PlaneCli < Formula
  desc "AI-agent-friendly CLI for Plane"
  homepage "https://github.com/RenderCoder/plane-cli"
  version "0.1.9"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/RenderCoder/plane-cli/releases/download/plane-cli-v0.1.9/plane-cli-darwin-arm64.tar.gz"
      sha256 "c15e0be1c6d03b7e3098fbf89b748f9b3e1f2c259523953d04eecae0aa185a7c"
    end
    on_intel do
      url "https://github.com/RenderCoder/plane-cli/releases/download/plane-cli-v0.1.9/plane-cli-darwin-x64.tar.gz"
      sha256 "65440fac4168b7337d1d6ae24a7e2c7c6682573991936f395a217c2f2985bfe2"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/RenderCoder/plane-cli/releases/download/plane-cli-v0.1.9/plane-cli-linux-x64.tar.gz"
      sha256 "69e55c41096231fbde0fc6e04d86b984add0a3428ce266eff52569ef63534034"
    end
  end

  def install
    bin.install "plane-cli"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/plane-cli --version")
  end
end

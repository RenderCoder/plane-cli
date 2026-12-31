class PlaneCli < Formula
  desc "AI-agent-friendly CLI for Plane"
  homepage "https://github.com/RenderCoder/plane-cli"
  version "0.1.10"
  license "MIT"

  on_macos do
    on_arm do
      url "https://github.com/RenderCoder/plane-cli/releases/download/plane-cli-v0.1.10/plane-cli-darwin-arm64.tar.gz"
      sha256 "63815426faa17ef9ef658d26815b0c762c2b04027f5964b36cb564e1247ec200"
    end
    on_intel do
      url "https://github.com/RenderCoder/plane-cli/releases/download/plane-cli-v0.1.10/plane-cli-darwin-x64.tar.gz"
      sha256 "4480cea26f2fcc305c4419acfd17ca9c93ec2d697e841aa1af59787243459d00"
    end
  end

  on_linux do
    on_intel do
      url "https://github.com/RenderCoder/plane-cli/releases/download/plane-cli-v0.1.10/plane-cli-linux-x64.tar.gz"
      sha256 "eb5901549587c06441264890d9fab614e5be1e3e3b110a23668c160561f25991"
    end
  end

  def install
    bin.install "plane-cli"
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/plane-cli --version")
  end
end

# Homebrew cask. 릴리스 후 version / sha256 을 scripts/release.sh 출력값으로 바꾸고
# homebrew-cask 에 PR 하거나 개인 tap(github.com/YangSeungWon/homebrew-tap)에 올리세요.
cask "wifinudge" do
  version "0.2.3"
  sha256 "18cbeb0d0f86aa357c4edd03755a13d30d4211301b0118dafa93973c656aec69"

  url "https://github.com/YangSeungWon/wifi-nudge/releases/download/v#{version}/WifiNudge-#{version}.zip"
  name "WifiNudge"
  desc "Prompts you to switch when stuck on a weak Wi-Fi network"
  homepage "https://github.com/YangSeungWon/wifi-nudge"

  depends_on macos: ">= :ventura"

  app "WifiNudge.app"

  uninstall launchctl: "io.github.yangseungwon.wifinudge.agent"

  zap trash: "~/Library/Application Support/WifiNudge"
end

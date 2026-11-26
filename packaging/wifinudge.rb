# Homebrew cask. 릴리스 후 version / sha256 을 scripts/release.sh 출력값으로 바꾸고
# homebrew-cask 에 PR 하거나 개인 tap(github.com/YangSeungWon/homebrew-tap)에 올리세요.
cask "wifinudge" do
  version "0.2.2"
  sha256 "d44cf7d349391e0110563c3b73fa339f38bc79c76004eb767e07883e942cde16"

  url "https://github.com/YangSeungWon/wifi-nudge/releases/download/v#{version}/WifiNudge-#{version}.zip"
  name "WifiNudge"
  desc "Prompts you to switch when stuck on a weak Wi-Fi network"
  homepage "https://github.com/YangSeungWon/wifi-nudge"

  depends_on macos: ">= :ventura"

  app "WifiNudge.app"

  uninstall launchctl: "io.github.yangseungwon.wifinudge.agent"

  zap trash: "~/Library/Application Support/WifiNudge"
end

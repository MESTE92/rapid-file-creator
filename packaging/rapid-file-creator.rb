# Template: scripts/release.sh fills in version, sha256 and the GitHub account.
cask "rapid-file-creator" do
  version "0.0.0"
  sha256 "0000000000000000000000000000000000000000000000000000000000000000"

  url "https://github.com/OWNER/rapid-file-creator/releases/download/v#{version}/rapid-file-creator-#{version}.zip"
  name "Rapid File Creator"
  desc "Create new files from the context menu of Finder"
  homepage "https://github.com/OWNER/rapid-file-creator"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: :sonoma

  app "Rapid File Creator.app"

  # The Finder extension keeps running after the app has quit, so it is named too.
  # Homebrew reopens what it quit: after an upgrade the app's note may open once.
  uninstall quit: [
    "io.github.meste92.rapidfilecreator",
    "io.github.meste92.rapidfilecreator.finder",
  ]

  zap trash: [
    "~/Library/Application Scripts/*io.github.meste92.rapidfilecreator*",
    "~/Library/Containers/io.github.meste92.rapidfilecreator",
    "~/Library/Containers/io.github.meste92.rapidfilecreator.finder",
    "~/Library/Group Containers/*.io.github.meste92.rapidfilecreator",
  ]
end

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
  # Homebrew reopens what it quit: after an upgrade the settings window may open once.
  uninstall quit: [
    "de.mst-labs.rapidfilecreator",
    "de.mst-labs.rapidfilecreator.finder",
  ]

  zap trash: [
    "~/Library/Application Scripts/*de.mst-labs.rapidfilecreator*",
    "~/Library/Containers/de.mst-labs.rapidfilecreator",
    "~/Library/Containers/de.mst-labs.rapidfilecreator.finder",
    "~/Library/Group Containers/*.de.mst-labs.rapidfilecreator",
  ]
end

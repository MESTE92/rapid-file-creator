#!/usr/bin/env bash
# Builds the app for release: ZIP, SHA-256 and cask in build/release/<version>/.
# Nothing is uploaded to GitHub.
#
#   scripts/release.sh <version> [--local]
#
# --local signs with "Apple Development" and skips notarization, to test this script.
# RFC_NOTARY_PROFILE: notarytool keychain profile, default "rapid-file-creator".
# RFC_GITHUB_OWNER: GitHub account for the links in the cask.
set -Eeuo pipefail
# No stop without a reason. Subshells are left to the command that started them.
# shellcheck disable=SC2154 # "failed" is set inside the trap itself
trap 'failed=$BASH_COMMAND; [[ $BASH_SUBSHELL -gt 0 ]] || echo "release: stopped, this command failed: $failed" >&2' ERR

die() {
    echo "release: $*" >&2
    exit 1
}
step() { echo "==> $*"; }

usage="usage: scripts/release.sh <version> [--local]"
[[ $# -ge 1 && $# -le 2 ]] || die "$usage"
version=$1
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must look like 1.2.3, not '$version'"
local_build=false
if [[ $# -eq 2 ]]; then
    [[ $2 == --local ]] || die "$usage"
    local_build=true
fi

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

app_name="Rapid File Creator"
bundle_id=de.mst-labs.rapidfilecreator
profile=${RFC_NOTARY_PROFILE:-rapid-file-creator}
owner=${RFC_GITHUB_OWNER:-}
[[ -z $owner || $owner =~ ^[A-Za-z0-9-]+$ ]] || die "RFC_GITHUB_OWNER is not a GitHub account name"
name=$version
if $local_build; then name=local-$version; fi
out=$root/build/release/$name
work=$root/build/release/.work-$name
log=$root/build/release/$name.log

# Checks before anything is built.
[[ ! -e $out ]] || die "$out already exists, move or delete it first"
for tool in git swift xcodegen xcodebuild xcrun codesign security lipo strings ditto shasum; do
    command -v "$tool" >/dev/null || die "$tool is missing"
done
[[ -f Config/Local.xcconfig ]] || die "Config/Local.xcconfig is missing, see README"
team=$(sed -n 's/^[[:space:]]*DEVELOPMENT_TEAM[[:space:]]*=[[:space:]]*\([A-Z0-9]*\).*/\1/p' Config/Local.xcconfig | tail -1)
[[ -n $team ]] || die "Config/Local.xcconfig has no DEVELOPMENT_TEAM"
# XcodeGen takes every file in these folders, also one git does not show. It leaves
# .DS_Store out by itself.
ignored=$(git status --porcelain --ignored -- App Extension Core/Sources | grep '^!!' | grep -v '/\.DS_Store$' || true)
[[ -z $ignored ]] || die "ignored files would be built in, remove them: ${ignored//!! /}"
identities=$(security find-identity -v -p codesigning)
if $local_build; then
    [[ $identities == *'"Apple Development'* ]] || die "no valid Apple Development identity in the keychain"
    identity="Apple Development"
    timestamp=--timestamp=none
else
    matches=$(grep "\"Developer ID Application: .*($team)\"" <<<"$identities" || true)
    [[ -n $matches ]] || die "no valid Developer ID Application identity of team $team in the keychain"
    [[ $(wc -l <<<"$matches") -eq 1 ]] || die "more than one Developer ID Application identity of team $team"
    [[ -z $(git status --porcelain) ]] || die "the working tree is not clean"
    # The hash names exactly this certificate.
    identity=$(awk '{print $2}' <<<"$matches")
    timestamp=--timestamp
    for tool in notarytool stapler; do
        xcrun --find "$tool" >/dev/null || die "$tool is missing"
    done
    xcrun notarytool history --keychain-profile "$profile" >/dev/null 2>&1 ||
        die "notarytool cannot use the keychain profile '$profile' (xcrun notarytool store-credentials)"
fi

# xcodebuild archive registers the copy it builds, and Finder may run the extension from there.
# Such records keep the installed copy out of Finder's menu, so unregister every app below the
# given folders while its files still exist.
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
unregister_copies() {
    local dir copy
    [[ -x $lsregister ]] || return 0
    for dir; do
        [[ -d $dir ]] || continue
        # An app that was never registered makes lsregister fail: that must not matter.
        while IFS= read -r -d '' copy; do
            "$lsregister" -u "$copy" >/dev/null 2>&1 || true
        done < <(find "$dir" -type d -name '*.app' -print0 || true)
    done
}
cleanup() {
    unregister_copies "$work"
    rm -rf "${work:?}"
}
# A killed run of another version leaves its folder: forget its apps too, but keep its files.
unregister_copies "$root"/build/release/.work-*
cleanup
mkdir -p "$work"
trap cleanup EXIT
: >"$log"

step "Testing the Core package"
swift test --package-path Core >>"$log" 2>&1 || die "tests failed, see $log"

step "Archiving version $version, universal"
xcodegen generate >>"$log" 2>&1 || die "xcodegen failed, see $log"
# It writes the Info.plist and entitlement files anew: the app must match the commit.
if ! $local_build && [[ -n $(git status --porcelain) ]]; then
    die "xcodegen changed tracked files, commit them first"
fi
build_number=$(git rev-list --count HEAD)
archive=$work/RapidFileCreator.xcarchive
xcodebuild -project RapidFileCreator.xcodeproj -scheme RapidFileCreator -configuration Release \
    -destination "generic/platform=macOS" -derivedDataPath "$work/dd" -archivePath "$archive" \
    MARKETING_VERSION="$version" CURRENT_PROJECT_VERSION="$build_number" \
    ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
    CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY="$identity" OTHER_CODE_SIGN_FLAGS="$timestamp" \
    ENABLE_HARDENED_RUNTIME=YES CODE_SIGN_INJECT_BASE_ENTITLEMENTS=NO \
    archive >>"$log" 2>&1 || die "the archive failed, see $log"
# Now, not only at the end: the checks and notarization take minutes. A failed archive has
# ended in cleanup already.
unregister_copies "$work"

app="$archive/Products/Applications/$app_name.app"
extension=$app/Contents/PlugIns/RapidFileCreatorFinder.appex
[[ -d $extension ]] || die "the archive holds no app with its Finder extension"

step "Checking the app"
codesign --verify --deep --strict "$app" || die "the signature is not valid"

plist_value() { /usr/libexec/PlistBuddy -c "Print :$2" "$1" 2>/dev/null; }

for bundle in "$app" "$extension"; do
    what=$(basename "$bundle")
    details=$(codesign -dvv "$bundle" 2>&1)
    [[ $details == *"(runtime)"* ]] || die "$what has no hardened runtime"
    if ! $local_build; then
        [[ $details == *$'\nTimestamp='* ]] || die "$what has no secure timestamp"
    fi

    # Each processor has a signature of its own.
    for arch in arm64 x86_64; do
        codesign -d --architecture "$arch" --entitlements - --xml "$bundle" \
            >"$work/entitlements.plist" 2>/dev/null || die "$what has no signature for $arch"
        [[ $(plist_value "$work/entitlements.plist" com.apple.security.app-sandbox) == true ]] ||
            die "$what is not sandboxed ($arch)"
        [[ $(plist_value "$work/entitlements.plist" com.apple.security.application-groups:0) == "$team.$bundle_id" ]] ||
            die "$what lacks the app group $team.$bundle_id ($arch)"
        if grep -q -e get-task-allow -e com.apple.security.network "$work/entitlements.plist"; then
            die "$what has get-task-allow or a network entitlement ($arch)"
        fi
    done

    executable=$bundle/Contents/MacOS/$(plist_value "$bundle/Contents/Info.plist" CFBundleExecutable)
    archs=" $(lipo -archs "$executable") "
    [[ $archs == *" arm64 "* && $archs == *" x86_64 "* ]] || die "$what is not universal:$archs"
    [[ $(plist_value "$bundle/Contents/Info.plist" CFBundleShortVersionString) == "$version" &&
        $(plist_value "$bundle/Contents/Info.plist" CFBundleVersion) == "$build_number" ]] ||
        die "$what does not have version $version ($build_number)"
    strings -a "$executable" >"$work/strings.txt"
    if grep -q -F -e --show-onboarding "$work/strings.txt"; then
        die "$what contains the Debug start option --show-onboarding"
    fi
done

# Nothing of this Mac may be shipped. A development certificate can name its owner, so a
# local build only reports it.
found=$(grep -r -a -l -i -F -e "$HOME" -e "$root" -e "$(id -un)" "$app" || true)
if [[ -n $found ]]; then
    echo "release: paths or the user name of this Mac are in:" >&2
    echo "${found//"$app"/$app_name.app}" >&2
    $local_build || die "not shipping these files"
fi

zip_name=rapid-file-creator-$version.zip
if ! $local_build; then
    step "Notarizing, this can take some minutes"
    upload=$work/upload.zip
    ditto -c -k --keepParent "$app" "$upload"
    xcrun notarytool submit "$upload" --keychain-profile "$profile" --wait \
        --output-format json >"$work/notary.json" || die "notarytool failed: $(cat "$work/notary.json")"
    status=$(plutil -extract status raw -o - "$work/notary.json")
    id=$(plutil -extract id raw -o - "$work/notary.json")
    [[ $status == Accepted ]] ||
        die "notarization $status, see: xcrun notarytool log $id --keychain-profile $profile"
    xcrun stapler staple "$app" >>"$log" 2>&1 || die "stapling failed, see $log"
    xcrun stapler validate "$app" >>"$log" 2>&1 || die "the stapled ticket is not valid, see $log"
    assessment=$(spctl -a -vv "$app" 2>&1) || die "Gatekeeper rejects the app: $assessment"
    [[ $assessment == *": accepted"* && $assessment == *"source=Notarized Developer ID"* ]] ||
        die "Gatekeeper does not see a notarized app: $assessment"
fi

step "Packing"
mkdir "$work/out"
# After stapling, so that the ticket is inside.
ditto -c -k --keepParent "$app" "$work/out/$zip_name"
sha256=$(shasum -a 256 "$work/out/$zip_name" | awk '{print $1}')
echo "$sha256  $zip_name" >"$work/out/$zip_name.sha256"
ditto "$archive/dSYMs" "$work/out/dSYMs"
cask=$work/out/rapid-file-creator.rb
sed -e "s/^  version \".*\"$/  version \"$version\"/" \
    -e "s/^  sha256 \".*\"$/  sha256 \"$sha256\"/" \
    packaging/rapid-file-creator.rb >"$cask"
if [[ -n $owner ]]; then
    sed -i '' "s|github\.com/OWNER/|github.com/$owner/|g" "$cask"
fi
# sed changes nothing, silently, if the template is written differently one day.
grep -qxF "  version \"$version\"" "$cask" || die "the version is not in the cask, check the template"
grep -qxF "  sha256 \"$sha256\"" "$cask" || die "the checksum is not in the cask, check the template"
if [[ -n $owner ]]; then
    grep -qF "github.com/$owner/rapid-file-creator" "$cask" || die "the account is not in the cask"
    if grep -q "OWNER" "$cask"; then die "the cask still has a placeholder"; fi
fi
mv "$work/out" "$out"

step "Done: $out"
[[ -n $owner ]] || echo "RFC_GITHUB_OWNER is not set: the cask still says OWNER."
if $local_build; then
    echo "NOT for distribution: signed for development and not notarized."
else
    cat <<STEPS
Still to do by hand:
  1. Push, and create the GitHub release v$version with $zip_name.
  2. Copy rapid-file-creator.rb to Casks/ in the homebrew-tap repository and push it.
  3. brew audit --cask --online rapid-file-creator, then test brew install and brew upgrade.
  4. Keep dSYMs/ for reading crash reports.
STEPS
fi

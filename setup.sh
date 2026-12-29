#!/bin/bash
# Turns this template into your app. Run it once, on a clean checkout.
# Usage: ./setup.sh --name "My App" --id com.example.myapp
set -euo pipefail

OLD_TARGET="SyzygyBase"
OLD_ID="com.syzygyhub.base"

usage() {
  echo "Usage: $0 --name \"My App\" --id com.example.myapp" >&2
}

fail() {
  echo "Error: $1" >&2
  exit 1
}

NAME=""
APP_ID=""
while [ $# -gt 0 ]; do
  case "$1" in
    --name) [ $# -ge 2 ] || fail "--name needs a value"; NAME="$2"; shift 2 ;;
    --id) [ $# -ge 2 ] || fail "--id needs a value"; APP_ID="$2"; shift 2 ;;
    -h | --help) usage; exit 0 ;;
    *) usage; fail "unknown argument: $1" ;;
  esac
done
if [ -z "$NAME" ] || [ -z "$APP_ID" ]; then
  usage
  exit 1
fi

cd "$(dirname "${BASH_SOURCE[0]}")"
[ -d "$OLD_TARGET.xcodeproj" ] || fail "$OLD_TARGET.xcodeproj not found. setup.sh has already been run here."

export LC_ALL=C
[[ "$NAME" =~ ^[A-Za-z][A-Za-z0-9\ ]*$ ]] && [ "${#NAME}" -le 40 ] ||
  fail "--name must start with a letter and use only letters, digits and spaces (40 at most)"
[[ "$APP_ID" =~ ^[A-Za-z][A-Za-z0-9]*(\.[A-Za-z][A-Za-z0-9]*)+$ ]] ||
  fail "--id must look like com.example.myapp (letters and digits, separated by dots)"

# The Xcode target and Swift module name: the display name without spaces.
TARGET="${NAME// /}"
lower() { printf '%s' "$1" | tr '[:upper:]' '[:lower:]'; }
case "$(lower "$TARGET")" in
  *syzygybase*) fail "--name must not contain the template's name, $OLD_TARGET" ;;
  syzygyfoundation | syzygyfoundationtesting | syzygycore | syzygyservices | syzygyservicestesting | syzygyai | \
    syzygyui | syzygyfoundationios | syzygycoreios | syzygyservicesios | syzygyuiios | syzygyaiios | \
    syzygyexample | syzygyexampleios)
    fail "--name \"$NAME\" collides with a Syzygy package" ;;
  swift | swiftui | foundation | uikit | combine | observation | testing)
    fail "--name \"$NAME\" clashes with a module this app uses" ;;
esac
case "$(lower "$APP_ID")" in
  "$OLD_ID" | "$OLD_ID".*) fail "--id must differ from the template's $OLD_ID" ;;
esac
case ".$(lower "$APP_ID")." in
  *.syzygy.* | *.syzygyhub.*) fail "--id must not use a Syzygy package" ;;
esac

# Check everything expected is there before changing anything.
expect() {
  [ -f "$1" ] || fail "expected file $1 not found"
  grep -qF -- "$2" "$1" || fail "expected \"$2\" in $1"
}
PBXPROJ="$OLD_TARGET.xcodeproj/project.pbxproj"
expect "$PBXPROJ" "PRODUCT_BUNDLE_IDENTIFIER = $OLD_ID;"
expect "$PBXPROJ" "INFOPLIST_KEY_CFBundleDisplayName = $OLD_TARGET;"
expect "${OLD_TARGET}/${OLD_TARGET}App.swift" "struct ${OLD_TARGET}App"
expect "${OLD_TARGET}Tests/TestSupport.swift" "@testable import $OLD_TARGET"
expect ".github/workflows/ci.yml" "scheme: '$OLD_TARGET'"
expect ".github/workflows/ci.yml" "# >>> setup-script"
expect ".swiftlint.yml" "- $OLD_TARGET"
expect "syzygy.yml" "name: syzygy-base-ios"

# Edits a file in place with both BSD (macOS) and GNU (Linux) sed.
edit() {
  local file="$1"
  shift
  sed -i.setup-backup "$@" "$file"
  rm "$file.setup-backup"
}

# The CI job that tests this script has no use in the new project.
edit ".github/workflows/ci.yml" '/# >>> setup-script/,$d'

# Per-user Xcode state still names the template; Xcode recreates it.
find "$OLD_TARGET.xcodeproj" -type d -name xcuserdata -prune -exec rm -r {} +

find "$OLD_TARGET" "${OLD_TARGET}Tests" "$OLD_TARGET.xcodeproj" .github Config .swiftlint.yml \
  -type f \( -name '*.swift' -o -name '*.pbxproj' -o -name '*.xcworkspacedata' -o -name '*.plist' \
  -o -name '*.yml' \) -print | while IFS= read -r file; do
  edit "$file" \
    -e "s/$(printf '%s' "$OLD_ID" | sed 's/\./\\./g')/$APP_ID/g" \
    -e "s/INFOPLIST_KEY_CFBundleDisplayName = $OLD_TARGET;/INFOPLIST_KEY_CFBundleDisplayName = \"$NAME\";/g" \
    -e "s/$OLD_TARGET/$TARGET/g"
done

mv "$OLD_TARGET/${OLD_TARGET}App.swift" "$OLD_TARGET/${TARGET}App.swift"
mv "$OLD_TARGET" "$TARGET"
mv "${OLD_TARGET}Tests" "${TARGET}Tests"
mv "$OLD_TARGET.xcodeproj" "$TARGET.xcodeproj"

echo "Done: \"$NAME\" ($APP_ID). Open $TARGET.xcodeproj."

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
# Explicit, manually invoked release operation. No credentials are stored in source.
: "${KAMAL_APP_SIGNING_IDENTITY:?Set your Developer ID Application identity}"
: "${KAMAL_INSTALLER_SIGNING_IDENTITY:?Set your Developer ID Installer identity}"
: "${KAMAL_NOTARY_KEYCHAIN_PROFILE:?Set the name of your existing notarytool Keychain profile}"
./build.sh
codesign --force --options runtime --timestamp --sign "$KAMAL_APP_SIGNING_IDENTITY" ../KamalsMacApp.app
codesign --verify --strict --verbose=2 ../KamalsMacApp.app
ditto -c -k --keepParent ../KamalsMacApp.app .build/notarization-app.zip
xcrun notarytool submit .build/notarization-app.zip --keychain-profile "$KAMAL_NOTARY_KEYCHAIN_PROFILE" --wait
xcrun stapler staple ../KamalsMacApp.app
./package.sh
release_arch="$(lipo -archs ../KamalsMacApp.app/Contents/MacOS/KamalsMacApp)"
case "$release_arch" in x86_64) release_label="Intel" ;; arm64) release_label="Apple-Silicon" ;; *) exit 1 ;; esac
unsigned_package="../Kamals-Mac-App-v0.5-${release_label}.pkg"
signed_package="../Kamals-Mac-App-v0.5-${release_label}-signed.pkg"
productsign --sign "$KAMAL_INSTALLER_SIGNING_IDENTITY" "$unsigned_package" "$signed_package"
xcrun notarytool submit "$signed_package" --keychain-profile "$KAMAL_NOTARY_KEYCHAIN_PROFILE" --wait
xcrun stapler staple "$signed_package"
pkgutil --check-signature "$signed_package"
echo "Signed package prepared. Independently test installation before publishing."

#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
# Creates an unsigned, script-free package. Does not install or launch it.
package_arch="$(lipo -archs ../KamalsMacApp.app/Contents/MacOS/KamalsMacApp)"
case "$package_arch" in x86_64) package_label="Intel" ;; arm64) package_label="Apple-Silicon" ;; *) echo "Build a single architecture app first" >&2; exit 1 ;; esac
export KAMAL_PACKAGE_ARCH="$package_arch" KAMAL_PACKAGE_LABEL="$package_label"
python3 - <<'PY'
from pathlib import Path
import plistlib,shutil,os
stage=Path('.build/installer-root');bundle=Path('../KamalsMacApp.app')
if not bundle.is_dir():raise SystemExit('Build the app first with ./build.sh')
if stage.exists():shutil.rmtree(stage)
(stage/'Applications').mkdir(parents=True)
shutil.copytree(bundle,stage/'Applications/KamalsMacApp.app',symlinks=True)
component=[{'RootRelativeBundlePath':'Applications/KamalsMacApp.app','BundleIsRelocatable':False,'BundleIsVersionChecked':True,'BundleHasStrictIdentifier':True,'BundleOverwriteAction':'upgrade'}]
Path('.build/installer-components.plist').write_bytes(plistlib.dumps(component))
Path('.build/installer-requirements.plist').write_bytes(plistlib.dumps({'os':['14.0'],'arch':[os.environ['KAMAL_PACKAGE_ARCH']],'home':False}))
PY
pkgbuild --root .build/installer-root --component-plist .build/installer-components.plist --install-location / --identifier com.kulmedia.kamalsmacapp.pkg --version 0.5 .build/KamalsMacApp-component.pkg
productbuild --synthesize --product .build/installer-requirements.plist --package .build/KamalsMacApp-component.pkg .build/installer-distribution.xml
python3 - <<'PY'
from pathlib import Path
import xml.etree.ElementTree as E
import os
p=Path('.build/installer-distribution.xml');tree=E.parse(p);root=tree.getroot()
E.SubElement(root,'title').text="Kamal's Mac App - "+os.environ['KAMAL_PACKAGE_LABEL']+" Test Installer"
E.SubElement(root,'welcome',{'file':'Welcome.html','mime-type':'text/html'})
E.SubElement(root,'conclusion',{'file':'Conclusion.html','mime-type':'text/html'})
tree.write(p,encoding='utf-8',xml_declaration=True)
PY
productbuild --distribution .build/installer-distribution.xml --resources Installer --package-path .build "../Kamals-Mac-App-v0.5-${package_label}.pkg"

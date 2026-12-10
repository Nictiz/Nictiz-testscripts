#!/bin/bash
# Generates the minimumId fixtures, the components with their asserts and a report for each test
# scenario of the Ambulance to HAP referral. See README.md in this folder.
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$here/../../.." && pwd)"
test_dir="$repo/src/AcuteCare/Test"
components="$repo/src/AcuteCare/_components"

package_name="nictiz.nl.az"
package_version="1.0.0-beta.1"
package_dir="${FHIR_PACKAGE_CACHE:-$HOME/.fhir/packages}/$package_name#$package_version/package"
zib_name="nictiz.fhir.nl.r4.zib2020"
zib_version="0.12.0-beta.4"
zib_dir="${FHIR_PACKAGE_CACHE:-$HOME/.fhir/packages}/$zib_name#$zib_version/package"

saxon="$repo/lib/jar/Saxon-HE-9.9.1-7.jar"
if [ ! -f "$saxon" ]; then
    echo "Saxon not found at $saxon. Run a build first (src/AcuteCare/Test/build.sh), which downloads it." >&2
    exit 1
fi

download() {
    if [ ! -d "$3" ]; then
        echo "Downloading $1#$2"
        mkdir -p "$3/.."
        curl -sSfL "https://packages.fhir.org/$1/$2" | tar xz -C "$3/.."
    fi
}
download "$package_name" "$package_version" "$package_dir"
download "$zib_name" "$zib_version" "$zib_dir"

for scenario in az-ave-tst-1-minimaal az-ave-tst-2-maximaal; do
    echo "Generating $scenario"
    out="$test_dir/_reference/minimum/$scenario"
    rm -rf "$out"
    mkdir -p "$out"
    java -jar "$saxon" \
        -s:"$test_dir/_reference/bundles/bundle-$scenario.xml" \
        -xsl:"$here/make-minimum.xsl" \
        scenario="$scenario" \
        ada="file://$here/ada/$scenario.xml" \
        package="file://${package_dir//#/%23}" \
        conceptmaps="file://${zib_dir//#/%23}" \
        out="file://$out" \
        components="file://$components" \
        reports="file://$here" \
        href.base="minimum/$scenario"
done

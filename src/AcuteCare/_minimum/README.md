# Minimum content checks for the Ambulance to HAP referral

The Sending-system scripts check the content of the referral with `minimumId` asserts. Each assert selects one resource from the transaction Bundle that the system under test sends, and compares it with a minimum fixture. How Conformancelab compares, and the extensions used in the fixtures, are described in the [Conformancelab implementation guide](https://fhir.interoplab.eu/ig/en/authoring.html), section "Minimum content comparison".

The fixtures and asserts are generated. Do not edit them by hand.

## Run

```sh
src/AcuteCare/_minimum/make-minimum.sh
```

Then build `src/AcuteCare/Test` as usual. The script needs Saxon from `lib/`, which a build downloads, and the packages `nictiz.nl.az` 1.0.0-beta.1 and `nictiz.fhir.nl.r4.zib2020` 0.12.0-beta.4, which the script downloads when they are not in the local FHIR package cache.

Run it again when the test data, the Bundles or the profiles change.

## Input

| Input | Location |
| --- | --- |
| Transaction Bundle per scenario | `src/AcuteCare/Test/_reference/bundles/bundle-[scenario].xml` |
| ADA instance per scenario, the functional test data | `ada/[scenario].xml`, copied from [ART-DECOR](https://decor.nictiz.nl/art-decor/ada-data/db/hg-1.0.0/data/) |
| Sender obligations | the profiles `hg-*-AmbulanceHAP` in the package `nictiz.nl.az` |
| Translation of zib codes to FHIR codes | the ConceptMaps in the package `nictiz.fhir.nl.r4.zib2020`, a dependency of `nictiz.nl.az` |

## Output

| Output | Location |
| --- | --- |
| Minimum fixture per resource | `src/AcuteCare/Test/_reference/minimum/[scenario]/` |
| Fixture declarations | `src/AcuteCare/_components/fixtures.minimum.[scenario].xml` |
| One `minimumId` assert per fixture | `src/AcuteCare/_components/assert.minimum.[scenario].xml` |
| What the fixtures do not check | `report-[scenario].md` |

## Rules

Which elements are checked:

- An element is checked when the use case profile gives the sender an obligation on it (`SHALL:populate` or `SHALL:populate-if-known`), or on one of its descendants.
- Within a BackboneElement, only the obligated children and the slicing discriminator are checked.

How strictly a value is checked follows the content assert rules of the NTS tooling where they apply:

| Value | Check |
| --- | --- |
| `Coding.system`, `Coding.code` | exact |
| `Coding.display`, `Coding.version`, `Reference.display` | not checked |
| `Reference.reference` | a value is present |
| `Reference.type` | exact |
| Narrative | present |
| `Identifier.system` | exact when `Identifier.value` is exact |
| Code, identifier or date from the ADA instance | exact |
| FHIR code that a zib ConceptMap gives as equal or equivalent to an ADA code, such as `female` for `F` | exact |
| Free text from the ADA instance | a value is present |
| Other value of an obligated element | a value is present |
| Other value, added in the conversion to FHIR | not checked |

A ConceptMap is matched on the ADA code only, not on its code system.

An obligated element of which no content is checked must still be present. Repeated elements that end up identical are checked once. For example, the 31 treatment sections of the maximal scenario become one required treatment section.

A resource type that occurs more than once in the Bundle, such as Organization, is selected by its first exactly checked identifier.

## What this adds to profile validation

Profile validation accepts both the minimal and the maximal Bundle, so a system that sends only the minimal content in the maximal scenario passes it. The minimum fixtures of the maximal scenario require the elements with `SHALL:populate-if-known` that the test data fills, such as the name, gender and birth date of the patient, `ServiceRequest.patientInstruction` and the optional Composition sections. They also require the identifiers and codes of the test data.

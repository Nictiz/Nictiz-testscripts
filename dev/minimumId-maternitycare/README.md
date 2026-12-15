# Testvoorbereiding minimumId - MaternityCare FullComparison

Deze map bevat één testdataset: [06-alle-vijf-fout.xml](06-alle-vijf-fout.xml). De set bevat MaternityCare casus 1 (Kim en Joris) als FHIR STU3 transaction Bundle met 69 resources. Alle vijf controlevormen bevatten tegelijk een bedoelde fout: exacte waarde, `exists`, `existsWithValue`, `optional` en `choice`.

## Uploaden met Postman

1. Maak een request met methode **POST** naar de FHIR-basis-URL van je STU3-testserver, bijvoorbeeld `https://jouw-testserver/fhir`.
2. Stel de vereiste authenticatie in en voeg de headers `Content-Type: application/fhir+xml` en `Accept: application/fhir+xml` toe.
3. Kies **Body > raw > XML** en plak de volledige inhoud van `06-alle-vijf-fout.xml`.
4. Verstuur de request. Controleer HTTP 2xx en een FHIR Bundle van type `transaction-response` met 69 geslaagde entry-statussen.
5. Voer het bestaande FullComparison-script uit: `output/STU3/BirthCare/4.0/PregnancyCard/MaternityCare/Test/XIS-Server-FullComparison/gbz-fhir3-0-2-izk-xis-2-1-xml.xml` (of de JSON-variant).

De server moet transactions en PUT met opgegeven id ondersteunen. De upload maakt testresources aan of overschrijft resources met dezelfde test-id's. De upload verwijdert geen bestaande resources. Gebruik de patiëntcontext **`testid-KIM-K-XXX-ZHANGANAK-XXX-VISSER`**; het token van de testclient moet toegang tot die patiënt geven. Oudere uploads kunnen extra zoekresultaten veroorzaken als de server de patiëntcontext niet beperkt.

Voor het ophalen is in `Configuration/QualificationTokens.json` het token `135f6d50-6282-4e58-83bf-afc5ff715e9c` gekoppeld aan zowel `testid-KIM-K-XXX-ZHANGANAK-XXX-VISSER` als `testid-JORIS-VISSER`, volgens hetzelfde patroon als de oorspronkelijke casus. Laad de bijgewerkte tokenconfiguratie in de testserver die dit bestand gebruikt. Stel voor de ophaalrequests de header `Authorization: Bearer 135f6d50-6282-4e58-83bf-afc5ff715e9c` in, of kies in Postman Bearer Token en vul alleen de tokenwaarde in. Dit configureert de lokale koppelingen; activering op de server is nog niet uitgevoerd.

De datums in dit bestand zijn vast ingevuld met **T = 15 december 2026**. Gebruik dezelfde referentiedatum in de vergelijkingsomgeving. Bij een andere T moeten de datumafhankelijke waarden eerst worden aangepast aan de relatieve DATE- en DATETIME-expressies uit de bronresources; anders ontstaan extra datumafwijkingen.

Een succesvolle upload bevestigt alleen de opslag. De minimumId-vergelijking gebeurt bij uitvoering van het FullComparison-script. Controleer bij afwijzing of normalisatie door de server eerst de opgeslagen inhoud; een opslagfout is nog geen resultaat van de minimumId-controle.

## Overzicht voor het testvoorbereidingsformulier

**Test-ID:** minimumId-MaternityCare-alle-vijf-fout.

**Doel:** controleren dat FullComparison de aangeboden afwijkingen afkeurt.

**Voorwaarden:** upload geslaagd, juiste patiëntcontext en T, resources worden door de oorspronkelijke zoekvragen geretourneerd.

**Verwacht totaalresultaat:** FAIL bij de Patient- en Coverage-vergelijkingen. Een verwachte FAIL betekent dat de negatieve test slaagt.

| Component | Resource / element | Verwacht volgens fixture | Aangeboden fout | Verwachte vergelijking |
| --- | --- | --- | --- | --- |
| Exacte waarde | Patient van Kim, `birthDate` | `1994-07-18` | `1995-07-18` | `nts-minimum-1`: FAIL |
| exists | Patient van Kim, BSN `identifier.value` | Het value-element bestaat; een primitive waarde is niet vereist | Het volledige value-element ontbreekt; identifier.system blijft | `nts-minimum-1`: FAIL |
| existsWithValue | Patient van Kim, `address.country` | Het element bestaat en heeft een primitive waarde | Alleen extensies, waaronder data-absent-reason `unknown`; geen primitive waarde | `nts-minimum-1`: FAIL |
| optional | Patient van Kim, `gender.extension(code-specification).valueCodeableConcept.coding.code` | Optionele inhoud mag ontbreken; indien aanwezig moet de code `F` zijn | Code `M`, terwijl gender zelf `female` blijft | `nts-minimum-1`: FAIL |
| choice | Coverage, `payor` | reference met waarde OF identifier met system én value met waarde | Alleen display `Veilige Haven Verzekeringen`; reference en identifier ontbreken | `nts-minimum-3`: FAIL |

De Patient-controle heet `1-ServeWoman - Check Patient 1`; de Coverage-controle heet `2-ServePayer - Check Coverage`. De testresources zijn `Patient/testid-KIM-K-XXX-ZHANGANAK-XXX-VISSER` en `Coverage/testid-Payer`.

Bij `exists` moet het hele value-element ontbreken om deze fout te veroorzaken: in de bron bestaat het element al zonder primitive waarde, met data-absent-reason `masked`. Bij `existsWithValue` bestaat het element juist wel, maar ontbreekt de vereiste waarde. Bij `optional` is de aanwezige inhoud verkeerd; alleen weglaten zou geen fout opleveren. Bij `choice` voldoen geen van beide alternatieven. Dit betreft de minimumId-choice-extensie, geen FHIR `value[x]`-keuze.

De vijf afwijkingen zijn verdeeld over twee resources. De engine kan één vergelijkingsresultaat per resource rapporteren of de verschillen na de eerste fout afkappen. Vijf aangeboden fouten leveren dus niet noodzakelijk vijf afzonderlijke foutmeldingen op. Deze gecombineerde set toont in zo'n geval niet afzonderlijk aan dat alle vijf mechanismen zijn afgehandeld. Leg de geretourneerde resourcefragmenten, meldingen, het werkelijke resultaat en eventuele bevindingen vast in je testvoorbereidingsformulier.

## Test-id's en herkomst

Alle resource-id's beginnen met `testid-` en behouden het functionele gedeelte zonder UUID. Bijvoorbeeld `testid-AbilityToTakeCareOfChild129879003`. Bij herhaalde functionele namen staat een volgnummer, zoals `testid-Encounter-01`. Alle id's zijn maximaal 64 tekens. Interne references en PUT-URL's gebruiken dezelfde test-id's. Zakelijke identifiers in de resource-inhoud zijn behouden.

De bronresources staan in `output/STU3/BirthCare/4.0/PregnancyCard/MaternityCare/Test/_reference/gz-izk-kwa-casus1/`. Onderstaande tabel koppelt alle test-id's aan het volledige oorspronkelijke id en bronbestand binnen die map.

| Resourcetype | Test-id | Oorspronkelijk id | Bronbestand |
| --- | --- | --- | --- |
| Observation | `testid-AbilityToTakeCareOfChild129879003` | `ityToTakeCareOfChild-mm-gbz-47c70c56-6b63-11ec-2998-020000000000` | `mm-gbz-bc-AbilityToTakeCareOfChild129879003-ityToTakeCareOfChild-mm-gbz-47c70c56-6b63-11ec-2998-020000000000.xml` |
| Procedure | `testid-Birth3950001` | `16f40803-6ab0-11ec-2123-020000000000` | `mm-gbz-bc-Birth3950001-16f40803-6ab0-11ec-2123-020000000000.xml` |
| Observation | `testid-BirthObservation249163006` | `bc-BirthObs-mm-gbz-c077da50-6b20-11ec-2413-020000000000` | `mm-gbz-bc-BirthObservation249163006-bc-BirthObs-mm-gbz-c077da50-6b20-11ec-2413-020000000000.xml` |
| Observation | `testid-BirthObservation364336006` | `bc-BirthObs-mm-gbz-6c757676-6b00-11ec-2414-020000000000` | `mm-gbz-bc-BirthObservation364336006-bc-BirthObs-mm-gbz-6c757676-6b00-11ec-2414-020000000000.xml` |
| Observation | `testid-BirthObservation366344009` | `bc-BirthObs-mm-gbz-6fe4c9b2-6b0e-11ec-2419-020000000000` | `mm-gbz-bc-BirthObservation366344009-bc-BirthObs-mm-gbz-6fe4c9b2-6b0e-11ec-2419-020000000000.xml` |
| Patient | `testid-JORIS-VISSER` | `JORIS-VISSER` | `mm-gbz-bc-Child-JORIS-VISSER.xml` |
| Observation | `testid-ChildObservation252957005` | `bc-ChildObs-mm-gbz-154614db-6ab6-11ec-1000-020000000000` | `mm-gbz-bc-ChildObservation252957005-bc-ChildObs-mm-gbz-154614db-6ab6-11ec-1000-020000000000.xml` |
| Observation | `testid-ChildObservation28263002` | `bc-ChildObs-mm-gbz-0083b76e-6a9f-11ec-2990-020000000000` | `mm-gbz-bc-ChildObservation28263002-bc-ChildObs-mm-gbz-0083b76e-6a9f-11ec-2990-020000000000.xml` |
| Observation | `testid-ChildObservation364062005` | `bc-ChildObs-mm-gbz-918c5793-6ac7-11ec-2996-020000000000` | `mm-gbz-bc-ChildObservation364062005-bc-ChildObs-mm-gbz-918c5793-6ac7-11ec-2996-020000000000.xml` |
| Observation | `testid-ChildObservation364204002` | `bc-ChildObs-mm-gbz-a66be9bf-6b23-11ec-2304-020000000000` | `mm-gbz-bc-ChildObservation364204002-bc-ChildObs-mm-gbz-a66be9bf-6b23-11ec-2304-020000000000.xml` |
| Observation | `testid-ChildObservation364528001` | `bc-ChildObs-mm-gbz-9319b6f6-6b20-11ec-2296-020000000000` | `mm-gbz-bc-ChildObservation364528001-bc-ChildObs-mm-gbz-9319b6f6-6b20-11ec-2296-020000000000.xml` |
| Observation | `testid-ChildObservation364595007` | `bc-ChildObs-mm-gbz-b048b26b-6b13-11ec-2988-020000000000` | `mm-gbz-bc-ChildObservation364595007-bc-ChildObs-mm-gbz-b048b26b-6b13-11ec-2988-020000000000.xml` |
| Observation | `testid-ChildObservation404950004` | `bc-ChildObs-mm-gbz-4a7fdc6e-6b51-11ec-2989-020000000000` | `mm-gbz-bc-ChildObservation404950004-bc-ChildObs-mm-gbz-4a7fdc6e-6b51-11ec-2989-020000000000.xml` |
| Observation | `testid-ChildObservation77262006` | `bc-ChildObs-mm-gbz-154614db-6ab6-11ec-1001-020000000000` | `mm-gbz-bc-ChildObservation77262006-bc-ChildObs-mm-gbz-154614db-6ab6-11ec-1001-020000000000.xml` |
| Observation | `testid-DeliveryObservation136311000146100` | `bc-DeliveryObs-mm-gbz-28a81d0f-6aba-11ec-2423-020000000000` | `mm-gbz-bc-DeliveryObservation136311000146100-bc-DeliveryObs-mm-gbz-28a81d0f-6aba-11ec-2423-020000000000.xml` |
| Observation | `testid-DeliveryObservation160611000146102` | `bc-DeliveryObs-mm-gbz-52d3ab9a-6b77-11ec-2409-020000000000` | `mm-gbz-bc-DeliveryObservation160611000146102-bc-DeliveryObs-mm-gbz-52d3ab9a-6b77-11ec-2409-020000000000.xml` |
| Observation | `testid-DeliveryObservation160621000146107` | `bc-DeliveryObs-mm-gbz-3fd6453f-6b08-11ec-2408-020000000000` | `mm-gbz-bc-DeliveryObservation160621000146107-bc-DeliveryObs-mm-gbz-3fd6453f-6b08-11ec-2408-020000000000.xml` |
| Observation | `testid-DeliveryObservation168089007` | `bc-DeliveryObs-mm-gbz-e00632ff-6ada-11ec-2412-020000000000` | `mm-gbz-bc-DeliveryObservation168089007-bc-DeliveryObs-mm-gbz-e00632ff-6ada-11ec-2412-020000000000.xml` |
| Observation | `testid-DeliveryObservation236994008` | `bc-DeliveryObs-mm-gbz-8b77d2cd-6b6c-11ec-2421-020000000000` | `mm-gbz-bc-DeliveryObservation236994008-bc-DeliveryObs-mm-gbz-8b77d2cd-6b6c-11ec-2421-020000000000.xml` |
| Observation | `testid-DeliveryObservation289251005` | `bc-DeliveryObs-mm-gbz-a230453f-6b0a-11ec-2410-020000000000` | `mm-gbz-bc-DeliveryObservation289251005-bc-DeliveryObs-mm-gbz-a230453f-6b0a-11ec-2410-020000000000.xml` |
| Observation | `testid-DeliveryObservation364332008` | `bc-DeliveryObs-mm-gbz-93918c8e-6b62-11ec-2396-020000000000` | `mm-gbz-bc-DeliveryObservation364332008-bc-DeliveryObs-mm-gbz-93918c8e-6b62-11ec-2396-020000000000.xml` |
| Observation | `testid-DeliveryObservation364343000` | `bc-DeliveryObs-mm-gbz-0b4c0093-6ac2-11ec-2424-020000000000` | `mm-gbz-bc-DeliveryObservation364343000-bc-DeliveryObs-mm-gbz-0b4c0093-6ac2-11ec-2424-020000000000.xml` |
| Procedure | `testid-DeliveryProcedure236973005` | `e868553f-6b2b-11ec-2123-020000000000` | `mm-gbz-bc-DeliveryProcedure236973005-e868553f-6b2b-11ec-2123-020000000000.xml` |
| Encounter | `testid-Encounter-01` | `36558a34-6b49-11ec-1275-020000000000` | `mm-gbz-bc-Encounter-36558a34-6b49-11ec-1275-020000000000.xml` |
| Encounter | `testid-Encounter-02` | `4c846477-6b78-11ec-1275-020000000000` | `mm-gbz-bc-Encounter-4c846477-6b78-11ec-1275-020000000000.xml` |
| Encounter | `testid-Encounter-03` | `62b4cef7-6b06-11ec-1275-020000000000` | `mm-gbz-bc-Encounter-62b4cef7-6b06-11ec-1275-020000000000.xml` |
| Encounter | `testid-Encounter-04` | `9e707167-6a98-11ec-1275-020000000000` | `mm-gbz-bc-Encounter-9e707167-6a98-11ec-1275-020000000000.xml` |
| Observation | `testid-FamilySituation365470003` | `bc-FamilySituation-mm-gbz-0834cc24-6ac1-11ec-2171-020000000000` | `mm-gbz-bc-FamilySituation365470003-bc-FamilySituation-mm-gbz-0834cc24-6ac1-11ec-2171-020000000000.xml` |
| Observation | `testid-FamilySituationAssessment423340009` | `ySituationAssessment-mm-gbz-9144d61e-6aa1-11ec-2291-020000000000` | `mm-gbz-bc-FamilySituationAssessment423340009-ySituationAssessment-mm-gbz-9144d61e-6aa1-11ec-2291-020000000000.xml` |
| Observation | `testid-FeedingPatternInfant289145007-01` | `FeedingPatternInfant-mm-gbz-20cc6d85-6b71-11ec-2793-020000000000` | `mm-gbz-bc-FeedingPatternInfant289145007-FeedingPatternInfant-mm-gbz-20cc6d85-6b71-11ec-2793-020000000000.xml` |
| Observation | `testid-FeedingPatternInfant289145007-02` | `FeedingPatternInfant-mm-gbz-72c783a6-6aa3-11ec-2793-020000000000` | `mm-gbz-bc-FeedingPatternInfant289145007-FeedingPatternInfant-mm-gbz-72c783a6-6aa3-11ec-2793-020000000000.xml` |
| BodySite | `testid-Fetus83418008` | `63e75b56-6aeb-11ec-1080-020000000000` | `mm-gbz-bc-Fetus83418008-63e75b56-6aeb-11ec-1080-020000000000.xml` |
| Observation | `testid-FetusObservation168089007` | `bc-FetusObs-mm-gbz-55e4c6cf-6b13-11ec-1112-020000000000` | `mm-gbz-bc-FetusObservation168089007-bc-FetusObs-mm-gbz-55e4c6cf-6b13-11ec-1112-020000000000.xml` |
| Observation | `testid-FetusObservation289251005` | `bc-FetusObs-mm-gbz-c72e13ff-6a95-11ec-1111-020000000000` | `mm-gbz-bc-FetusObservation289251005-bc-FetusObs-mm-gbz-c72e13ff-6a95-11ec-1111-020000000000.xml` |
| Observation | `testid-MaternalObservation118791000146100` | `bc-MaternalObs-mm-gbz-398c7da3-6b34-11ec-1023-020000000000` | `mm-gbz-bc-MaternalObservation118791000146100-bc-MaternalObs-mm-gbz-398c7da3-6b34-11ec-1023-020000000000.xml` |
| Observation | `testid-MaternalObservation1263932002` | `bc-MaternalObs-mm-gbz-c1fabb6e-6ad0-11ec-1022-020000000000` | `mm-gbz-bc-MaternalObservation1263932002-bc-MaternalObs-mm-gbz-c1fabb6e-6ad0-11ec-1022-020000000000.xml` |
| Observation | `testid-MaternalObservation142961000146102` | `bc-MaternalObs-mm-gbz-12cc676b-6b4b-11ec-2225-020000000000` | `mm-gbz-bc-MaternalObservation142961000146102-bc-MaternalObs-mm-gbz-12cc676b-6b4b-11ec-2225-020000000000.xml` |
| Observation | `testid-MaternalObservation160631000146109` | `bc-MaternalObs-mm-gbz-1cca22b5-6ac5-11ec-1074-020000000000` | `mm-gbz-bc-MaternalObservation160631000146109-bc-MaternalObs-mm-gbz-1cca22b5-6ac5-11ec-1074-020000000000.xml` |
| Observation | `testid-MaternalObservation268467002` | `bc-MaternalObs-mm-gbz-ea10863b-6ac8-11ec-2227-020000000000` | `mm-gbz-bc-MaternalObservation268467002-bc-MaternalObs-mm-gbz-ea10863b-6ac8-11ec-2227-020000000000.xml` |
| Observation | `testid-MaternalObservation365469004` | `bc-MaternalObs-mm-gbz-271feecf-6b5c-11ec-2291-020000000000` | `mm-gbz-bc-MaternalObservation365469004-bc-MaternalObs-mm-gbz-271feecf-6b5c-11ec-2291-020000000000.xml` |
| EpisodeOfCare | `testid-MaternalRecord` | `8515bbe3-6ae1-11ec-0000-020000000000` | `mm-gbz-bc-MaternalRecord-8515bbe3-6ae1-11ec-0000-020000000000.xml` |
| PractitionerRole | `testid-PractitionerRole-12345600103-00008001234` | `bc-PractitionerRole-mm-gbz-12345600103-00008001234` | `mm-gbz-bc-PractitionerRole-bc-PractitionerRole-mm-gbz-12345600103-00008001234.xml` |
| PractitionerRole | `testid-PractitionerRole-12345678115153100014610833112345` | `bc-PractitionerRole-mm-gbz-12345678115153100014610833112345` | `mm-gbz-bc-PractitionerRole-bc-PractitionerRole-mm-gbz-12345678115153100014610833112345.xml` |
| Observation | `testid-VitaminKAdministration698350008` | `taminKAdministration-mm-gbz-7eeb5ff3-6b3a-11ec-1075-020000000000` | `mm-gbz-bc-VitaminKAdministration698350008-taminKAdministration-mm-gbz-7eeb5ff3-6b3a-11ec-1075-020000000000.xml` |
| Patient | `testid-KIM-K-XXX-ZHANGANAK-XXX-VISSER` | `KIM-K-XXX-ZHANGANAK-XXX-VISSER` | `mm-gbz-bc-Woman-KIM-K-XXX-ZHANGANAK-XXX-VISSER.xml` |
| Organization | `testid-organization-2-16-840-1-113883-2-4-6-1-08001234` | `organization-mm-gbz-2-16-840-1-113883-2-4-6-1-08001234` | `mm-gbz-nl-core-organization-organization-mm-gbz-2-16-840-1-113883-2-4-6-1-08001234.xml` |
| Organization | `testid-organization-2-16-840-1-113883-2-4-6-1-08767234` | `organization-mm-gbz-2-16-840-1-113883-2-4-6-1-08767234` | `mm-gbz-nl-core-organization-organization-mm-gbz-2-16-840-1-113883-2-4-6-1-08767234.xml` |
| Organization | `testid-organization-2-16-840-1-113883-2-4-6-1-33112345` | `organization-mm-gbz-2-16-840-1-113883-2-4-6-1-33112345` | `mm-gbz-nl-core-organization-organization-mm-gbz-2-16-840-1-113883-2-4-6-1-33112345.xml` |
| Organization | `testid-organization-2-16-840-1-113883-2-4-6-4-1000` | `organization-mm-gbz-2-16-840-1-113883-2-4-6-4-1000` | `mm-gbz-nl-core-organization-organization-mm-gbz-2-16-840-1-113883-2-4-6-4-1000.xml` |
| Practitioner | `testid-practitioner-2-16-528-1-1007-3-1-123456001` | `practitioner-mm-gbz-2-16-528-1-1007-3-1-123456001` | `mm-gbz-nl-core-practitioner-practitioner-mm-gbz-2-16-528-1-1007-3-1-123456001.xml` |
| Practitioner | `testid-practitioner-2-16-528-1-1007-3-1-123456781` | `practitioner-mm-gbz-2-16-528-1-1007-3-1-123456781` | `mm-gbz-nl-core-practitioner-practitioner-mm-gbz-2-16-528-1-1007-3-1-123456781.xml` |
| RelatedPerson | `testid-relatedperson-TOONXXX-VISSER` | `relatedperson-mm-gbz-TOONXXX-VISSER` | `mm-gbz-nl-core-relatedperson-relatedperson-mm-gbz-TOONXXX-VISSER.xml` |
| Observation | `testid-AlcoholUse228273003` | `AlcoholUse-mm-gbz-dbe954eb-6aa7-11ec-1212-020000000000` | `mm-gbz-zib-AlcoholUse228273003-AlcoholUse-mm-gbz-dbe954eb-6aa7-11ec-1212-020000000000.xml` |
| Observation | `testid-ApgarScore9271-8` | `ApgarScore-mm-gbz-8a62f52a-6ad7-11ec-2967-020000000000` | `mm-gbz-zib-ApgarScore9271-8-ApgarScore-mm-gbz-8a62f52a-6ad7-11ec-2967-020000000000.xml` |
| Observation | `testid-ApgarScore9272-6` | `ApgarScore-mm-gbz-f8494c8e-6abd-11ec-2140-020000000000` | `mm-gbz-zib-ApgarScore9272-6-ApgarScore-mm-gbz-f8494c8e-6abd-11ec-2140-020000000000.xml` |
| Observation | `testid-ApgarScore9274-2` | `ApgarScore-mm-gbz-61a4252a-6b02-11ec-2966-020000000000` | `mm-gbz-zib-ApgarScore9274-2-ApgarScore-mm-gbz-61a4252a-6b02-11ec-2966-020000000000.xml` |
| Observation | `testid-BodyTemperature8310-5-01` | `BodyTemperature-mm-gbz-30a52462-6b72-11ec-2279-020000000000` | `mm-gbz-zib-BodyTemperature8310-5-BodyTemperature-mm-gbz-30a52462-6b72-11ec-2279-020000000000.xml` |
| Observation | `testid-BodyTemperature8310-5-02` | `BodyTemperature-mm-gbz-b8f6c35e-6b0d-11ec-2279-020000000000` | `mm-gbz-zib-BodyTemperature8310-5-BodyTemperature-mm-gbz-b8f6c35e-6b0d-11ec-2279-020000000000.xml` |
| Observation | `testid-BodyWeight29463-7-01` | `BodyWeight-mm-gbz-ae4034d3-6b4c-11ec-2107-020000000000` | `mm-gbz-zib-BodyWeight29463-7-BodyWeight-mm-gbz-ae4034d3-6b4c-11ec-2107-020000000000.xml` |
| Observation | `testid-BodyWeight29463-7-02` | `BodyWeight-mm-gbz-de2a7353-6a97-11ec-2107-020000000000` | `mm-gbz-zib-BodyWeight29463-7-BodyWeight-mm-gbz-de2a7353-6a97-11ec-2107-020000000000.xml` |
| Observation | `testid-BodyWeight8339-4` | `BodyWeight-mm-gbz-4679e087-6aa8-11ec-2141-020000000000` | `mm-gbz-zib-BodyWeight8339-4-BodyWeight-mm-gbz-4679e087-6aa8-11ec-2141-020000000000.xml` |
| Observation | `testid-LivingSituation365508006` | `LivingSituation-mm-gbz-c382f161-6ac2-11ec-2172-020000000000` | `mm-gbz-zib-LivingSituation365508006-LivingSituation-mm-gbz-c382f161-6ac2-11ec-2172-020000000000.xml` |
| Observation | `testid-ParticipationInSociety314845004` | `rticipationInSociety-mm-gbz-2d6f38a3-6abc-11ec-1269-020000000000` | `mm-gbz-zib-ParticipationInSociety314845004-rticipationInSociety-mm-gbz-2d6f38a3-6abc-11ec-1269-020000000000.xml` |
| Coverage | `testid-Payer` | `Payer-mm-gbz-06923be3-6b2c-11ec-2129-020000000000-1` | `mm-gbz-zib-Payer-Payer-mm-gbz-06923be3-6b2c-11ec-2129-020000000000-1.xml` |
| Observation | `testid-Pregnancy-Gravidity11996-6` | `Pregnancy-Gravidity-mm-gbz-64cb4eb7-6b0d-11ec-2334-020000000000` | `mm-gbz-zib-Pregnancy-Gravidity11996-6-Pregnancy-Gravidity-mm-gbz-64cb4eb7-6b0d-11ec-2334-020000000000.xml` |
| Observation | `testid-Pregnancy-Parity11977-6` | `Pregnancy-Parity-mm-gbz-123688e3-6b11-11ec-2334-020000000000` | `mm-gbz-zib-Pregnancy-Parity11977-6-Pregnancy-Parity-mm-gbz-123688e3-6b11-11ec-2334-020000000000.xml` |
| Condition | `testid-Pregnancy118185001` | `80338356-6b6f-11ec-2334-020000000000` | `mm-gbz-zib-Pregnancy118185001-80338356-6b6f-11ec-2334-020000000000.xml` |
| Condition | `testid-Problem708014007` | `ecc8b67f-6a99-11ec-2259-020000000000` | `mm-gbz-zib-Problem708014007-ecc8b67f-6a99-11ec-2259-020000000000.xml` |
| Observation | `testid-TobaccoUse365980008` | `TobaccoUse-mm-gbz-9346f747-6ae3-11ec-2224-020000000000` | `mm-gbz-zib-TobaccoUse365980008-TobaccoUse-mm-gbz-9346f747-6ae3-11ec-2224-020000000000.xml` |

## Vergelijkingsregels en verificatie

De verwachte inhoud komt uit de bestaande fixtures onder `output/STU3/BirthCare/4.0/PregnancyCard/MaternityCare/Test/_reference/minimum/generated/fullcomparison/gz-izk-kwa-casus1/`:

- Patient: `mm-gbz-bc-Woman-KIM-K-XXX-ZHANGANAK-XXX-VISSER.xml`.
- Coverage: `mm-gbz-zib-Payer-Payer-mm-gbz-06923be3-6b2c-11ec-2129-020000000000-1.xml`.

De minimumId-extensies staan in deze verwachte fixtures. De upload bevat gewone FHIR-data. Narratives zijn weggelaten om oude waarden in beschrijvende tekst te voorkomen. Per controlevorm is één representatief element gekozen; de set test niet ieder element uit de volledige casus negatief.

Achtergrond: [minimum-content comparison](https://fhir.interoplab.eu/ig/en/authoring.html#minimum-content-comparison). Deze pagina was tijdens het maken niet bereikbaar; de concrete keuzes zijn afgeleid uit de ingecheckte FullComparison-fixtures.

Lokaal zijn de XML-structuur, 69 unieke geldige test-id's, interne references, PUT-URL's en vijf bedoelde afwijkingen gecontroleerd. De set is nog niet op een FHIR-server geladen of met Conformance Lab uitgevoerd. De genoemde FAIL-resultaten zijn verwachtingen. Er is geen volledige profielvalidatie uitgevoerd.

<?xml version="1.0" encoding="UTF-8"?>
<!--
    Generates minimumId fixtures and the asserts that use them, for one test scenario of the
    Ambulance to HAP referral (Acute Care).

    Input:
    - the source document: the scenario's transaction Bundle (src/AcuteCare/Test/_reference/bundles)
    - $ada: the scenario's ADA instance (the functional test data). Optional: without it, the
      strictness of a value follows its FHIR datatype only (see below)
    - $package: folder of the nictiz.nl.az FHIR package, for the obligations of the sender
    - $conceptmaps: folder of the zib package, for the ConceptMaps from zib codes to FHIR codes
      (only used with $ada)
    - $core: folder of the hl7.fhir.r4.core package, for the datatype of an element (only used
      without $ada)

    Rules, per resource in the Bundle:
    - Which elements: an element is kept when the profile of the use case puts a sender obligation
      (SHALL:populate or SHALL:populate-if-known) on it or on one of its descendants. Within a
      BackboneElement, only obligated children and the slicing discriminator are kept.
    - How strict, following the content assert rules of the NTS tooling where they apply:
      - Coding.system and Coding.code: exact
      - Coding.display, Coding.version and Reference.display: not checked
      - Reference.reference: a value must be present; Reference.type: exact
      - Narrative: must be present
      - Identifier.system: exact when Identifier.value is exact
      - other primitives: exact when the value comes from the ADA instance as a code, an identifier
        or a date, or is the FHIR code that a ConceptMap of the zib package gives as equal or
        equivalent to an ADA code (matched on the code only). Otherwise a value must be present, if the element carries the obligation itself
        or its value occurs in the ADA instance (free text). Other values, added in the conversion
        to FHIR, are not checked.
      - other primitives without $ada, as the content assert rules of the NTS tooling do per
        datatype: code, boolean, integer and decimal exact; uri in Meta or Quantity exact;
        canonical not checked; anything else a value must be present. Every value in the Bundle
        then counts as test data.
      - an extension is kept when its value is kept
      - an obligated element whose content is not checked must still be present
    - Repeated elements that end up identical are kept once.

    Output:
    - $out: one minimum fixture per resource
    - $components: fixtures.minimum.[scenario].xml with the fixture declarations, and
      assert.minimum.[scenario].xml with one minimumId assert per fixture
    - $reports: report-[scenario].md, with what the fixtures do not check and the obligations the
      Bundle does not meet
-->
<xsl:stylesheet version="3.0"
    xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
    xmlns:xs="http://www.w3.org/2001/XMLSchema"
    xmlns:map="http://www.w3.org/2005/xpath-functions/map"
    xmlns:array="http://www.w3.org/2005/xpath-functions/array"
    xmlns:f="http://hl7.org/fhir"
    xmlns:m="urn:local:minimum"
    xmlns:nts="http://nictiz.nl/xsl/testscript"
    exclude-result-prefixes="#all">

    <xsl:output method="xml" indent="yes"/>

    <!-- Scenario id, e.g. az-ave-tst-1-minimaal -->
    <xsl:param name="scenario" as="xs:string" required="yes"/>
    <!-- URI of the ADA instance -->
    <xsl:param name="ada" as="xs:string" select="''"/>
    <!-- URI of the folder holding the FHIR package files (the 'package' folder) -->
    <xsl:param name="package" as="xs:string" required="yes"/>
    <!-- URI of the folder holding the package with the ConceptMaps from zib codes to FHIR codes -->
    <xsl:param name="conceptmaps" as="xs:string" select="''"/>
    <!-- URI of the folder of the hl7.fhir.r4.core package; needed without $ada -->
    <xsl:param name="core" as="xs:string" select="''"/>
    <!-- URI of the folder for the minimum fixtures -->
    <xsl:param name="out" as="xs:string" required="yes"/>
    <!-- URI of the components folder -->
    <xsl:param name="components" as="xs:string" required="yes"/>
    <!-- URI of the folder for the report -->
    <xsl:param name="reports" as="xs:string" required="yes"/>
    <!-- Path of the output folder relative to the _reference folder, used in nts:fixture/@href -->
    <xsl:param name="href.base" as="xs:string" required="yes"/>

    <xsl:variable name="ext.base" select="'http://fhir.interoplab.eu/fhir/StructureDefinition/Interoplab-CL-ext-minimumId-'"/>
    <xsl:variable name="obligation.url" select="'http://hl7.org/fhir/StructureDefinition/obligation'"/>
    <xsl:variable name="sender.actor" select="'http://ig.nictiz.nl/az/ActorDefinition/hg-ActorSender-AmbulanceHAP'"/>

    <!-- ADA values that are checked exactly: codes, identifiers and dates, and the FHIR codes that
         the ConceptMaps of the zib package give as equal or equivalent to an ADA code -->
    <xsl:variable name="with.ada" select="$ada != ''"/>
    <xsl:variable name="ada.doc" select="if ($with.ada) then doc($ada) else ()"/>
    <xsl:variable name="maps" select="if ($with.ada) then uri-collection($conceptmaps || '?select=ConceptMap-*.json')!json-doc(.) else ()"/>
    <xsl:variable name="ada.exact" as="map(xs:string, xs:string)">
        <xsl:map>
            <xsl:for-each-group select="$ada.doc//*[@value][@root or @datatype = ('datetime', 'date', 'boolean')][not(@code)]/@value | $ada.doc//@code" group-by="string(.)">
                <xsl:map-entry key="current-grouping-key()" select="string-join(distinct-values(current-group()/../local-name()), ', ')"/>
            </xsl:for-each-group>
            <xsl:for-each-group select="$ada.doc//*[@code]" group-by="string(@code)">
                <xsl:variable name="code" select="current-grouping-key()"/>
                <xsl:variable name="targets" select="distinct-values(for $g in $maps!array:flatten(?group), $e in array:flatten($g?element)[?code = $code], $t in array:flatten($e?target)[(?equivalence, ?relationship) = ('equal', 'equivalent')] return string($t?code))[not(. = $code)]"/>
                <xsl:for-each select="$targets[not(. = $ada.doc//@code)]">
                    <xsl:map-entry key="." select="string-join(distinct-values(current-group()/local-name()), ', ') || ' (' || $code || ', via ConceptMap)'"/>
                </xsl:for-each>
            </xsl:for-each-group>
        </xsl:map>
    </xsl:variable>

    <!-- All values in the ADA instance, free text included -->
    <xsl:variable name="ada.values" select="distinct-values($ada.doc//@value)"/>

    <!-- The StructureDefinitions of the use case: one per resource type -->
    <xsl:variable name="profiles" as="map(*)*">
        <xsl:for-each select="uri-collection($package || '?select=StructureDefinition-hg-*-AmbulanceHAP.json')">
            <xsl:variable name="sd" select="json-doc(.)"/>
            <xsl:if test="$sd?kind = 'resource'">
                <xsl:sequence select="$sd"/>
            </xsl:if>
        </xsl:for-each>
    </xsl:variable>

    <xsl:function name="m:profile" as="map(*)?">
        <xsl:param name="type" as="xs:string"/>
        <xsl:sequence select="$profiles[?type = $type][1]"/>
    </xsl:function>

    <!-- Snapshot elements of a profile -->
    <xsl:function name="m:elements" as="map(*)*">
        <xsl:param name="sd" as="map(*)?"/>
        <xsl:sequence select="if (exists($sd)) then array:flatten($sd?snapshot?element) else ()"/>
    </xsl:function>

    <!-- Element paths (slice names removed) with a sender obligation, and the obligation code -->
    <xsl:function name="m:obligations" as="map(xs:string, xs:string)">
        <xsl:param name="sd" as="map(*)?"/>
        <xsl:map>
            <xsl:for-each-group select="m:elements($sd)[exists(array:flatten(?extension)[?url = $obligation.url][array:flatten(?extension)[?url = 'actor']?valueCanonical = $sender.actor][starts-with(array:flatten(?extension)[?url = 'code']?valueCode, 'SHALL:populate')])]" group-by="?path">
                <xsl:map-entry key="current-grouping-key()" select="string-join(distinct-values(for $e in current-group() return array:flatten($e?extension)[?url = $obligation.url][array:flatten(?extension)[?url = 'actor']?valueCanonical = $sender.actor]!array:flatten(?extension)[?url = 'code']?valueCode), ' ')"/>
            </xsl:for-each-group>
        </xsl:map>
    </xsl:function>

    <xsl:function name="m:is-backbone" as="xs:boolean">
        <xsl:param name="sd" as="map(*)?"/>
        <xsl:param name="path" as="xs:string"/>
        <xsl:sequence select="exists(m:elements($sd)[?path = $path][not(contains(?id, ':'))][array:flatten(?type)?code = 'BackboneElement'])"/>
    </xsl:function>

    <!-- Names of the children that discriminate a sliced element -->
    <xsl:function name="m:discriminators" as="xs:string*">
        <xsl:param name="sd" as="map(*)?"/>
        <xsl:param name="path" as="xs:string"/>
        <xsl:sequence select="m:elements($sd)[?path = $path][not(contains(?id, ':'))]!array:flatten(?slicing?discriminator)?path[. != '$this']!tokenize(., '\.')[1]"/>
    </xsl:function>

    <xsl:function name="m:instruction" as="element()">
        <xsl:param name="name" as="xs:string"/>
        <xsl:element name="extension" namespace="http://hl7.org/fhir">
            <xsl:attribute name="url" select="$ext.base || $name"/>
            <xsl:element name="valueBoolean" namespace="http://hl7.org/fhir">
                <xsl:attribute name="value" select="'true'"/>
            </xsl:element>
        </xsl:element>
    </xsl:function>

    <xsl:function name="m:is-exact" as="xs:boolean">
        <xsl:param name="value" as="xs:string?"/>
        <xsl:sequence select="exists($value) and map:contains($ada.exact, $value)"/>
    </xsl:function>

    <!-- How the value of a primitive is checked: 'exact', 'value' (a value must be present) or 'none' -->
    <xsl:function name="m:value-rule" as="xs:string">
        <xsl:param name="e" as="element()"/>
        <xsl:param name="obligated" as="xs:boolean"/>
        <xsl:variable name="name" select="local-name($e)"/>
        <xsl:variable name="parent" select="$e/.."/>
        <xsl:variable name="in.coding" select="local-name($parent) = ('coding', 'valueCoding') or ($parent/f:system and $parent/f:code and not($parent/f:value))"/>
        <xsl:sequence select="
            if ($name = 'display' or ($in.coding and $name = 'version')) then 'none'
            else if ($in.coding and $name = ('system', 'code')) then 'exact'
            else if ($name = 'type' and $parent/f:reference) then 'exact'
            else if ($name = 'reference') then 'value'
            else if ($name = 'system' and $parent/f:value) then (if (m:is-exact($parent/f:value/@value)) then 'exact' else 'value')
            else if (m:is-exact($e/@value)) then 'exact'
            else if (not($with.ada)) then m:type-rule($e)
            else if ($obligated or $e/@value = $ada.values) then 'value'
            else 'none'"/>
    </xsl:function>

    <!-- How the value of a primitive is checked without an ADA instance: by its datatype, as the
         content assert rules of the NTS tooling do -->
    <xsl:function name="m:type-rule" as="xs:string">
        <xsl:param name="e" as="element()"/>
        <xsl:variable name="type" select="m:context($e)?type"/>
        <xsl:variable name="parent.type" select="m:context($e/..)?type"/>
        <xsl:sequence select="
            if ($type = ('code', 'boolean', 'integer', 'decimal')) then 'exact'
            else if ($type = ('uri', 'canonical') and $parent.type = ('Meta', 'Quantity')) then 'exact'
            else if ($type = 'canonical') then 'none'
            else 'value'"/>
    </xsl:function>

    <!-- Snapshot elements of a StructureDefinition in the core package -->
    <xsl:function name="m:core" as="map(*)*">
        <xsl:param name="type" as="xs:string"/>
        <xsl:variable name="href" select="$core || '/StructureDefinition-' || $type || '.json'"/>
        <xsl:sequence select="if ($type != '' and unparsed-text-available($href)) then array:flatten(json-doc($href)?snapshot?element) else ()"/>
    </xsl:function>

    <!-- Datatype of an element, with the core StructureDefinition and path that describe its
         children: map { 'type', 'sd', 'path' } -->
    <xsl:function name="m:context" as="map(*)">
        <xsl:param name="e" as="element()"/>
        <xsl:variable name="name" select="local-name($e)"/>
        <xsl:choose>
            <xsl:when test="empty($e/parent::*) or $e/parent::f:resource">
                <xsl:sequence select="map { 'type': $name, 'sd': $name, 'path': $name }"/>
            </xsl:when>
            <xsl:when test="$name = ('extension', 'modifierExtension')">
                <xsl:sequence select="map { 'type': 'Extension', 'sd': 'Extension', 'path': 'Extension' }"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:variable name="parent" select="m:context($e/..)"/>
                <xsl:variable name="elements" select="m:core($parent?sd)"/>
                <xsl:variable name="id" select="$parent?path || '.' || $name"/>
                <xsl:variable name="def" select="$elements[?id = $id]"/>
                <xsl:variable name="choice" select="if (exists($def)) then () else $elements[ends-with(?id, '[x]')][starts-with($id, substring-before(?id, '[x]'))][1]"/>
                <xsl:choose>
                    <xsl:when test="exists($def?contentReference)">
                        <xsl:sequence select="map { 'type': 'BackboneElement', 'sd': $parent?sd, 'path': substring-after($def?contentReference, '#') }"/>
                    </xsl:when>
                    <xsl:when test="exists($def)">
                        <xsl:variable name="type" select="string(array:flatten($def?type)[1]?code)"/>
                        <xsl:sequence select="if ($type = ('BackboneElement', 'Element')) then map { 'type': $type, 'sd': $parent?sd, 'path': $id } else map { 'type': $type, 'sd': $type, 'path': $type }"/>
                    </xsl:when>
                    <xsl:when test="exists($choice)">
                        <xsl:variable name="suffix" select="lower-case(substring-after($id, substring-before($choice?id, '[x]')))"/>
                        <xsl:variable name="type" select="string(array:flatten($choice?type)?code[lower-case(.) = $suffix][1])"/>
                        <xsl:sequence select="map { 'type': $type, 'sd': $type, 'path': $type }"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:message select="'No datatype found for ' || $id"/>
                        <xsl:sequence select="map { 'type': '', 'sd': '', 'path': '' }"/>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:function>

    <!-- Rules for an element whose whole content is checked. $obligated is true for the element that
         carries the obligation itself, and false for its descendants. -->
    <xsl:function name="m:full" as="element()?">
        <xsl:param name="e" as="element()"/>
        <xsl:param name="obligated" as="xs:boolean"/>
        <xsl:variable name="result" as="element()?">
            <xsl:choose>
                <xsl:when test="local-name($e) = 'text' and $e/*:div">
                    <xsl:element name="text" namespace="http://hl7.org/fhir">
                        <xsl:sequence select="m:instruction('exists')"/>
                    </xsl:element>
                </xsl:when>
                <xsl:when test="$e/@value">
                    <xsl:variable name="rule" select="m:value-rule($e, $obligated)"/>
                    <xsl:variable name="extensions" select="if (local-name($e) = 'display') then () else m:dedupe($e/f:extension!m:full(., false()))"/>
                    <xsl:if test="$rule != 'none' or exists($extensions)">
                        <xsl:element name="{local-name($e)}" namespace="http://hl7.org/fhir">
                            <xsl:if test="$rule = 'exact'">
                                <xsl:copy-of select="$e/@value"/>
                            </xsl:if>
                            <xsl:if test="$rule = 'value'">
                                <xsl:sequence select="m:instruction('existsWithValue')"/>
                            </xsl:if>
                            <xsl:sequence select="$extensions"/>
                        </xsl:element>
                    </xsl:if>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:variable name="children" select="m:dedupe($e/*!m:full(., false()))"/>
                    <xsl:if test="exists($children)">
                        <xsl:element name="{local-name($e)}" namespace="http://hl7.org/fhir">
                            <xsl:copy-of select="$e/@url"/>
                            <xsl:sequence select="$children"/>
                        </xsl:element>
                    </xsl:if>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <!-- An obligated element keeps at least a presence check -->
        <xsl:choose>
            <xsl:when test="exists($result) or not($obligated)">
                <xsl:sequence select="$result"/>
            </xsl:when>
            <xsl:otherwise>
                <xsl:element name="{local-name($e)}" namespace="http://hl7.org/fhir">
                    <xsl:copy-of select="$e/@url"/>
                    <xsl:sequence select="m:instruction('exists')"/>
                </xsl:element>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:function>

    <!-- Rules for an element of which only obligated parts are checked -->
    <xsl:function name="m:partial" as="element()?">
        <xsl:param name="e" as="element()"/>
        <xsl:param name="path" as="xs:string"/>
        <xsl:param name="sd" as="map(*)?"/>
        <xsl:param name="obligations" as="map(xs:string, xs:string)"/>
        <xsl:variable name="discriminators" select="m:discriminators($sd, $path)"/>
        <xsl:variable name="children" as="element()*">
            <xsl:for-each select="$e/*">
                <xsl:variable name="child.path" select="$path || '.' || local-name(.)"/>
                <xsl:sequence select="if (local-name(.) = $discriminators) then m:full(., false()) else m:select(., $child.path, $sd, $obligations)"/>
            </xsl:for-each>
        </xsl:variable>
        <xsl:if test="exists($children)">
            <xsl:element name="{name($e)}" namespace="http://hl7.org/fhir">
                <xsl:copy-of select="$e/@url"/>
                <xsl:sequence select="m:dedupe($children)"/>
            </xsl:element>
        </xsl:if>
    </xsl:function>

    <xsl:function name="m:select" as="element()?">
        <xsl:param name="e" as="element()"/>
        <xsl:param name="path" as="xs:string"/>
        <xsl:param name="sd" as="map(*)?"/>
        <xsl:param name="obligations" as="map(xs:string, xs:string)"/>
        <xsl:choose>
            <xsl:when test="map:contains($obligations, $path) and not(m:is-backbone($sd, $path))">
                <xsl:sequence select="m:full($e, true())"/>
            </xsl:when>
            <xsl:when test="map:contains($obligations, $path) or (some $p in map:keys($obligations) satisfies starts-with($p, $path || '.'))">
                <xsl:sequence select="m:partial($e, $path, $sd, $obligations)"/>
            </xsl:when>
        </xsl:choose>
    </xsl:function>

    <!-- Keep the first of identical siblings -->
    <xsl:function name="m:dedupe" as="element()*">
        <xsl:param name="elements" as="element()*"/>
        <xsl:for-each-group select="$elements" group-by="serialize(.)">
            <xsl:sequence select="current-group()[1]"/>
        </xsl:for-each-group>
    </xsl:function>

    <xsl:template match="/f:Bundle">
        <xsl:variable name="resources" select="f:entry/f:resource/*"/>
        <xsl:variable name="results" as="map(*)*">
            <xsl:for-each select="$resources">
                <xsl:variable name="type" select="local-name(.)"/>
                <xsl:variable name="sd" select="m:profile($type)"/>
                <xsl:variable name="obligations" select="m:obligations($sd)"/>
                <xsl:variable name="same" select="$resources[local-name() = $type]"/>
                <xsl:variable name="n" select="count(preceding::f:resource/*[local-name() = $type]) + 1"/>
                <xsl:variable name="children" select="m:dedupe(*!m:select(., $type || '.' || local-name(.), $sd, $obligations))"/>
                <xsl:variable name="name" select="$type || (if (count($same) gt 1) then '-' || $n else '')"/>
                <xsl:sequence select="map {
                    'resource': .,
                    'type': $type,
                    'name': $name,
                    'id': 'minimum-' || $scenario || '-' || lower-case($name),
                    'profile': string($sd?url),
                    'obligations': $obligations,
                    'children': $children,
                    'unique': count($same) = 1
                    }"/>
            </xsl:for-each>
        </xsl:variable>
        <xsl:variable name="fixtures" select="$results[exists(?children)]"/>

        <xsl:for-each select="$fixtures">
            <xsl:variable name="r" select="."/>
            <xsl:result-document href="{$out}/{$r?name}.xml">
                <xsl:comment select="' Generated by make-minimum.xsl from bundle-' || $scenario || '.xml, ' || (if ($with.ada) then 'ADA instance ' || $scenario || '.xml' else 'without ADA instance') || ' and the obligations in ' || $r?profile || '. Do not edit; run make-minimum.sh. '"/>
                <xsl:element name="{$r?type}" namespace="http://hl7.org/fhir">
                    <xsl:sequence select="$r?children"/>
                </xsl:element>
            </xsl:result-document>
        </xsl:for-each>

        <xsl:result-document href="{$components}/assert.minimum.{$scenario}.xml">
            <xsl:comment select="' Generated by make-minimum.xsl for ' || $scenario || '. Do not edit; run make-minimum.sh. '"/>
            <nts:component xmlns="http://hl7.org/fhir">
                <xsl:for-each select="$fixtures">
                    <xsl:variable name="r" select="."/>
                    <xsl:variable name="selector" select="m:selector($r)"/>
                    <!-- All comparisons share one test, so a failed selection does not stop it:
                         the comparisons of the other resources still run -->
                    <action>
                        <assert>
                            <description value="Confirm that the Bundle sent contains exactly one {$r?type}{if ($r?unique) then '' else ' ' || m:selector-text($r)}."/>
                            <direction value="request"/>
                            <expression value="{$selector}.count() = 1"/>
                        </assert>
                    </action>
                    <action>
                        <assert>
                            <description value="Confirm that the {$r?type}{if ($r?unique) then '' else ' ' || m:selector-text($r)} sent contains the minimum content of scenario {$scenario}."/>
                            <direction value="request"/>
                            <expression value="{$selector}"/>
                            <minimumId value="{$r?id}"/>
                        </assert>
                    </action>
                </xsl:for-each>
            </nts:component>
        </xsl:result-document>

        <xsl:result-document href="{$components}/fixtures.minimum.{$scenario}.xml">
            <xsl:comment select="' Generated by make-minimum.xsl for ' || $scenario || '. Do not edit; run make-minimum.sh. '"/>
            <nts:component>
                <xsl:for-each select="$fixtures">
                    <nts:fixture id="{?id}" href="{$href.base}/{?name}.xml"/>
                </xsl:for-each>
            </nts:component>
        </xsl:result-document>

        <xsl:result-document href="{$reports}/report-{$scenario}.md" method="text">
            <xsl:value-of select="m:report($results)"/>
        </xsl:result-document>
    </xsl:template>

    <!-- FHIRPath that selects exactly one resource of the fixture's type from the Bundle, by the
         first identifier of the resource when the type occurs more than once -->
    <xsl:function name="m:selector" as="xs:string">
        <xsl:param name="r" as="map(*)"/>
        <xsl:variable name="base" select="'Bundle.entry.resource.where($this is ' || $r?type || ')'"/>
        <xsl:variable name="id" select="($r?resource/f:identifier[f:system/@value][f:value/@value])[1]"/>
        <xsl:sequence select="if ($r?unique or empty($id)) then $base else $base || '.where(identifier.where(system = ''' || $id/f:system/@value || ''' and value = ''' || $id/f:value/@value || ''').exists())'"/>
    </xsl:function>

    <xsl:function name="m:selector-text" as="xs:string">
        <xsl:param name="r" as="map(*)"/>
        <xsl:variable name="id" select="($r?resource/f:identifier[f:system/@value][f:value/@value])[1]"/>
        <xsl:sequence select="'with identifier ' || $id/f:value/@value"/>
    </xsl:function>

    <xsl:function name="m:report" as="xs:string">
        <xsl:param name="results" as="map(*)*"/>
        <xsl:variable name="exact.used" select="distinct-values($results?children/descendant-or-self::*/@value)"/>
        <xsl:variable name="lines" as="xs:string*">
            <xsl:sequence select="'# Minimum fixtures for ' || $scenario, '', 'Generated by make-minimum.xsl. Do not edit; run make-minimum.sh.', ''"/>
            <xsl:sequence select="'## Per resource', '', '| Resource | Fixture | Not checked (no sender obligation) | Obligation without content in the Bundle |', '| --- | --- | --- | --- |'"/>
            <xsl:for-each select="$results">
                <xsl:variable name="r" select="."/>
                <xsl:variable name="present" select="distinct-values($r?resource/*/local-name())[not(. = ('id', 'meta', 'text'))]"/>
                <xsl:variable name="unchecked" select="$present[not(. = $r?children/local-name())]"/>
                <xsl:variable name="missing" select="map:keys($r?obligations)[contains($r?obligations(.), 'SHALL:populate') and not(contains($r?obligations(.), 'if-known'))][not(m:present($r?resource, .))]"/>
                <xsl:sequence select="'| ' || $r?name || ' | ' || (if (exists($r?children)) then $r?name || '.xml' else 'none') || ' | ' || string-join($unchecked, ', ') || ' | ' || string-join(sort($missing), ', ') || ' |'"/>
            </xsl:for-each>
            <xsl:if test="$with.ada">
            <xsl:sequence select="'', '## Test data that no fixture checks exactly', '', 'Codes, identifiers and dates from the ADA instance that do not occur as an exact value in any fixture.', '', '| Value | ADA element |', '| --- | --- |'"/>
            <xsl:variable name="translated" select="$exact.used[map:contains($ada.exact, .)]!$ada.exact(.)[contains(., 'via ConceptMap')]!replace(., '^.*\((.*), via ConceptMap\)$', '$1')"/>
            <xsl:for-each select="sort(map:keys($ada.exact))[not(. = ($exact.used, $translated))][. != 'T']">
                <xsl:sequence select="'| ' || . || ' | ' || $ada.exact(.) || ' |'"/>
            </xsl:for-each>
            </xsl:if>
        </xsl:variable>
        <xsl:sequence select="string-join($lines, '&#10;') || '&#10;'"/>
    </xsl:function>

    <!-- Whether a resource has content at an element path (slice names removed) -->
    <xsl:function name="m:present" as="xs:boolean">
        <xsl:param name="resource" as="element()"/>
        <xsl:param name="path" as="xs:string"/>
        <xsl:sequence select="exists(m:descend($resource, tail(tokenize($path, '\.'))))"/>
    </xsl:function>

    <xsl:function name="m:descend" as="element()*">
        <xsl:param name="nodes" as="element()*"/>
        <xsl:param name="steps" as="xs:string*"/>
        <xsl:sequence select="if (empty($steps)) then $nodes else m:descend($nodes/*[local-name() = head($steps)], tail($steps))"/>
    </xsl:function>

</xsl:stylesheet>

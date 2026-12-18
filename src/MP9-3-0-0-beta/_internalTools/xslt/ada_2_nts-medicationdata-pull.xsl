<?xml version="1.0" encoding="UTF-8"?>
<xsl:stylesheet exclude-result-prefixes="#all" xmlns:nf="http://www.nictiz.nl/functions" xmlns:f="http://hl7.org/fhir" xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:util="urn:hl7:utilities" version="2.0" xmlns="" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xmlns:xs="http://www.w3.org/2001/XMLSchema">
    <xsl:import href="ada_2_nts.xsl"/>
    <xsl:import href="../../../../../YATC-internal/ada-2-fhir-r4/env/fhir/2_fhir_fixtures.xsl"/>
    
    <xsl:output indent="yes" omit-xml-declaration="yes"/>
    
    <xsl:strip-space elements="*"/>
    
    <xsl:param name="transactionType"/>
    <xsl:param name="inputDir"/>
    <xsl:param name="outputDir"/>
    <xsl:param name="refDir"/>
    <xsl:param name="testGoal" as="xs:string?">
        <xsl:choose>
            <xsl:when test="contains(upper-case($outputDir), 'CERT')">Cert</xsl:when>
            <xsl:otherwise>Test</xsl:otherwise>
        </xsl:choose>
    </xsl:param>
    
    <xsl:variable name="transactionTypeNormalized" select="normalize-space(lower-case($transactionType))"/>
    <xsl:variable name="inputDirNormalized" select="resolve-uri(nf:normalize-path($inputDir), static-base-uri())"/>
    <xsl:variable name="outputDirNormalized" select="resolve-uri(nf:normalize-path($outputDir), static-base-uri())"/>
    <xsl:variable name="refDirNormalized" select="resolve-uri(nf:normalize-path($refDir), static-base-uri())"/>
    
    <xsl:template match="/">
        <!-- Start template. Handles some ada transactions, converts them to nts. Very specific for each transaction. -->
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">huidige dir <xsl:value-of select="static-base-uri()"/></xsl:with-param>
        </xsl:call-template>
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">refDir '<xsl:value-of select="$refDir"/>' and refDirNormalized <xsl:value-of select="$refDirNormalized"/></xsl:with-param>
        </xsl:call-template>

        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">transactionTypeNormalized: <xsl:value-of select="$transactionTypeNormalized"/> - inputDir: <xsl:value-of select="$inputDirNormalized"/> - outputDir: <xsl:value-of select="$outputDirNormalized"/></xsl:with-param>
        </xsl:call-template>
        
        <xsl:variable name="fileNamePart" as="xs:string">
            <xsl:choose>
                <xsl:when test="$testGoal = 'Cert'">kwal</xsl:when>
                <xsl:otherwise>tst</xsl:otherwise>
            </xsl:choose>
        </xsl:variable>        
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">resolved inputdir to absolute path <xsl:value-of select="$inputDirNormalized"/></xsl:with-param>
        </xsl:call-template>
        
        <xsl:variable name="uri-collection" select="concat($inputDirNormalized, '?select=mg-mp-mg-', $fileNamePart, '-*.xml')"/>
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">uri-collection <xsl:value-of select="$uri-collection"/></xsl:with-param>
        </xsl:call-template>
        
        
        <xsl:for-each select="collection($uri-collection)">
    
            <xsl:variable name="adaTransId" select="./adaxml/data/beschikbaarstellen_medicatiegegevens/@id"/>
            <xsl:call-template name="util:logMessage">
                <xsl:with-param name="level" select="$logINFO"/>
                <xsl:with-param name="msg">1. handling <xsl:value-of select="$adaTransId"/></xsl:with-param>
            </xsl:call-template>
            
            <xsl:variable name="scenarioString" as="element(scenarioString)">
                <xsl:call-template name="getScenarioString"/>
            </xsl:variable>
            
            <xsl:variable name="buildingBlockShort" select="substring-before(substring-after($adaTransId, concat('mg-mp-mg-', $fileNamePart, '-')), '-')[1]" as="xs:string*"/>
            <xsl:call-template name="util:logMessage">
                <xsl:with-param name="level" select="$logINFO"/>
                <xsl:with-param name="msg">2. buildingBlockShort:  <xsl:value-of select="$buildingBlockShort"/> and scenarioset: <xsl:value-of select="$scenarioString/@scenarioset"/> 
                    and identifier: <xsl:value-of select="(./adaxml/data/beschikbaarstellen_medicatiegegevens/medicamenteuze_behandeling/*/identificatie/@value) | (./adaxml/data/beschikbaarstellen_medicatiegegevens/*/identificatie/@value)"/>
                </xsl:with-param>
            </xsl:call-template>
            
            <xsl:variable name="testScriptTitle">
                <xsl:call-template name="getTestScriptTitle">
                    <xsl:with-param name="theScenarioX" select="$scenarioString/@theScenarioX"/>
                </xsl:call-template>
            </xsl:variable>
            
            <xsl:variable name="testScriptString" as="element(testscriptstring)">
                <testscriptstring short="meddata" long="MedicationData" full="Medication data" wiki="medicatiegegevens"/>
            </xsl:variable>
            
            <xsl:variable name="idString">
                <xsl:call-template name="getIdString">
                    <xsl:with-param name="testGoal" select="$testGoal"/>
                    <xsl:with-param name="short" select="$testScriptString/@short"/>
                    <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                    <xsl:with-param name="transactionType" select="$transactionType"/>
                    <xsl:with-param name="theScenario0XHyphen" select="$scenarioString/@theScenario0XHyphen"/>
                </xsl:call-template>
            </xsl:variable>
            
            <xsl:variable name="adaInstance" select="adaxml/data/beschikbaarstellen_medicatiegegevens"/>
            <xsl:variable name="patient" select="$adaInstance/patient"/>
            <xsl:variable name="patientBsn" select="$patient/identificatienummer/@value"/>
            <xsl:variable name="patientName">
                <xsl:choose>
                    <xsl:when test="$patient/naamgegevens[*[not(name() = 'naamgebruik')]]">
                        <xsl:value-of select="translate(normalize-space(string-join($patient/naamgegevens[1]//*[not(name() = 'naamgebruik')]/@value, ' ')), '_. ', '--')"/>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:call-template name="util:logMessage">
                            <xsl:with-param name="level" select="$logFATAL"/>
                            <xsl:with-param name="msg">Cannot determine patient name: <xsl:value-of select="$patientBsn"/></xsl:with-param>
                            <xsl:with-param name="terminate" select="true()"/>
                        </xsl:call-template>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:variable>
            
            <xsl:variable name="testScriptDescription" as="xs:string*">
                <xsl:call-template name="getTestScriptDescription">
                    <xsl:with-param name="transactionType" select="$transactionType"/>
                    <xsl:with-param name="full" select="$testScriptString/@full"/>
                    <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                    <xsl:with-param name="patient" select="$patientName"/>
                    <xsl:with-param name="adaDescription" select="$adaInstance/@desc"/>
                    <xsl:with-param name="adaTitle" select="$adaInstance/@title"/>
                    <xsl:with-param name="testGoal" select="$testGoal"/>
                    <xsl:with-param name="wiki" select="$testScriptString/@wiki"/>
                </xsl:call-template>
            </xsl:variable>
            <xsl:variable name="testDescription">
                <xsl:call-template name="getTestDescription">
                    <xsl:with-param name="transactionType" select="$transactionType"/>
                    <xsl:with-param name="full" select="$testScriptString/@full"/>
                    <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                </xsl:call-template>
            </xsl:variable>
            
            <xsl:choose>
                <!-- Special handling for scenarioset 0 and scenarioset 10 (Cert)-->
                <xsl:when test="($scenarioString/@scenarioset = '10' and $testGoal = 'Cert') or ($scenarioString/@scenarioset = '0')">
                    <xsl:choose>
                        <xsl:when test="($scenarioString//@theScenario = '10' and $testGoal = 'Cert') or ($scenarioString/@theScenario = '0')">
                            <xsl:call-template name="util:logMessage">
                                <xsl:with-param name="level" select="$logINFO"/>
                                <xsl:with-param name="msg">theScenario '<xsl:value-of select="$scenarioString/@theScenario"/>' and scenarioSet <xsl:value-of select="$scenarioString/@scenarioset"/> and testGoal <xsl:value-of select="$testGoal"/></xsl:with-param>
                            </xsl:call-template>
                            <!-- do nothing, filter scenario's are handled using ada_instance_filter folder, those are 0.x format-->                            
                        </xsl:when>
                        <xsl:otherwise>
                            <xsl:call-template name="util:logMessage">
                                <xsl:with-param name="level" select="$logINFO"/>
                                <xsl:with-param name="msg">scenarioString '<xsl:value-of select="$scenarioString"/>' theScenario '<xsl:value-of select="$scenarioString/@theScenario"/>' and scenarioSet <xsl:value-of select="$scenarioString/@scenarioset"/> and testGoal <xsl:value-of select="$testGoal"/></xsl:with-param>
                            </xsl:call-template>
                            <xsl:call-template name="handleFilterScenario">
                                <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                                <xsl:with-param name="scenarioString" select="$scenarioString"/>
                                <xsl:with-param name="testScriptTitle" select="$testScriptTitle"/>
                                <xsl:with-param name="idString" select="$idString"/>
                                <xsl:with-param name="testScriptDescription" select="$testScriptDescription"/>
                                <xsl:with-param name="testDescription" select="$testDescription"/>
                            </xsl:call-template>
                        </xsl:otherwise>
                    </xsl:choose>                   
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="createNts">
                        <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                        <xsl:with-param name="scenarioString" select="$scenarioString"/>
                        <xsl:with-param name="testScriptTitle" select="$testScriptTitle"/>
                        <xsl:with-param name="idString" select="$idString"/>
                        <xsl:with-param name="testScriptDescription" select="$testScriptDescription"/>
                        <xsl:with-param name="testDescription" select="$testDescription"/>
                        <xsl:with-param name="fileNamePart" select="$fileNamePart"/>
                    </xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:for-each>
        
        <!-- consolidation -->
        <xsl:variable name="uri-collection-cons" select="concat($inputDirNormalized, '?select=mg-mp-mg-CONS-*.xml')"/>
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">uri-collection for CONS <xsl:value-of select="$uri-collection-cons"/></xsl:with-param>
        </xsl:call-template>
        
        <xsl:for-each select="collection($uri-collection-cons)">
            <xsl:call-template name="util:logMessage">
                <xsl:with-param name="level" select="$logINFO"/>
                <xsl:with-param name="msg">handling <xsl:value-of select="./adaxml/data/beschikbaarstellen_medicatiegegevens/@id"/></xsl:with-param>
            </xsl:call-template>
            <xsl:variable name="scenarioString" as="element(scenarioString)">
                <xsl:call-template name="getScenarioString"/>
            </xsl:variable>
            <xsl:choose>
                <!-- Do nothing for scenarioset 0 and 10 cert, handled by manually maintaining nts due to complexities in generating this -->
                <xsl:when test="($scenarioString/@scenarioset = '10' and $testGoal = 'Cert') or ($scenarioString/@scenarioset = '0')"/>
                <xsl:otherwise>
                    <xsl:variable name="buildingBlockShort" select="substring-before(substring-after(./adaxml/data/beschikbaarstellen_medicatiegegevens/@id, 'mg-mp-mg-'), '-Scenarioset')"/>
                    <xsl:variable name="testScriptTitle">
                        <xsl:call-template name="getTestScriptTitle">
                            <xsl:with-param name="theScenarioX" select="$scenarioString/@theScenarioX"/>
                        </xsl:call-template>
                    </xsl:variable>
                    <xsl:variable name="testScriptString" as="element(testscriptstring)">
                        <testscriptstring short="meddata" long="MedicationData" full="Medication data" wiki="medicatiegegevens"/>
                    </xsl:variable>
                    <xsl:variable name="idString">
                        <xsl:call-template name="getIdString">
                            <xsl:with-param name="testGoal" select="$testGoal"/>
                            <xsl:with-param name="short" select="$testScriptString/@short"/>
                            <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                            <xsl:with-param name="transactionType" select="$transactionType"/>
                            <xsl:with-param name="theScenario0XHyphen" select="$scenarioString/@theScenario0XHyphen"/>
                        </xsl:call-template>
                    </xsl:variable>
                    <xsl:variable name="adaInstance" select="adaxml/data/beschikbaarstellen_medicatiegegevens"/>
                    <xsl:variable name="patient" select="$adaInstance/patient"/>
                    <xsl:variable name="patientBsn" select="$patient/identificatienummer/@value"/>
                    <xsl:variable name="patientName">
                        <xsl:choose>
                            <xsl:when test="$patient/naamgegevens[*[not(name() = 'naamgebruik')]]">
                                <xsl:value-of select="translate(normalize-space(string-join($patient/naamgegevens[1]//*[not(name() = 'naamgebruik')]/@value, ' ')), '_. ', '--')"/>
                            </xsl:when>
                            <xsl:otherwise>
                                <xsl:call-template name="util:logMessage">
                                    <xsl:with-param name="level" select="$logFATAL"/>
                                    <xsl:with-param name="msg">Cannot determine patient name: <xsl:value-of select="$patientBsn"/></xsl:with-param>
                                    <xsl:with-param name="terminate" select="true()"/>
                                </xsl:call-template>
                            </xsl:otherwise>
                        </xsl:choose>
                    </xsl:variable>
                    <xsl:variable name="testScriptDescription" as="xs:string*">
                        <xsl:call-template name="getTestScriptDescription">
                            <xsl:with-param name="transactionType" select="$transactionType"/>
                            <xsl:with-param name="full" select="$testScriptString/@full"/>
                            <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                            <xsl:with-param name="patient" select="$patientName"/>
                            <xsl:with-param name="adaDescription" select="$adaInstance/@desc"/>
                            <xsl:with-param name="adaTitle" select="$adaInstance/@title"/>
                            <xsl:with-param name="testGoal" select="$testGoal"/>
                            <xsl:with-param name="wiki" select="$testScriptString/@wiki"/>
                        </xsl:call-template>
                    </xsl:variable>
                    <xsl:variable name="testDescription">
                        <xsl:call-template name="getTestDescription">
                            <xsl:with-param name="transactionType" select="$transactionType"/>
                            <xsl:with-param name="full" select="$testScriptString/@full"/>
                            <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                        </xsl:call-template>
                    </xsl:variable>
                    
                    <xsl:call-template name="createNts">
                        <xsl:with-param name="buildingBlockShort" select="$buildingBlockShort"/>
                        <xsl:with-param name="scenarioString" select="$scenarioString"/>
                        <xsl:with-param name="testScriptTitle" select="$testScriptTitle"/>
                        <xsl:with-param name="idString" select="$idString"/>
                        <xsl:with-param name="testScriptDescription" select="$testScriptDescription"/>
                        <xsl:with-param name="testDescription" select="$testDescription"/>
                        <xsl:with-param name="fileNamePart" select="$fileNamePart"/>
                    </xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:for-each>
    </xsl:template>
    
    
    <xsl:template name="findContentAssertFixture">
        <!-- Finds the fixtures to base the content assert on -->
        <xsl:param name="identifier">
            <!-- the identifier of the resource --></xsl:param>
        <xsl:for-each select="collection(concat($refDirNormalized, '?select=mp-*-*.xml'))">
            <xsl:variable name="logicalId" select="./*/f:id/@value"/>
            <xsl:variable name="resIdentifier" select="./*/f:identifier/f:value/@value"/>
            <xsl:choose>
                <xsl:when test="$resIdentifier = $identifier">
                    <xsl:value-of select="$logicalId"/>
                </xsl:when>
            </xsl:choose>
        </xsl:for-each>
    </xsl:template>        
    
    <xsl:template name="createNts">
        <!-- Creates NTS -->
        
        <xsl:param name="buildingBlockShort">
            <!-- The building block abbreviation, such as MA, MGB and the like --></xsl:param>
        <xsl:param name="scenarioString">
            <!-- The scenarioset to be converted into nts format --></xsl:param>
        <xsl:param name="idString"/>
        <xsl:param name="testScriptTitle"/>
        <xsl:param name="testScriptDescription"/>
        <xsl:param name="testDescription"/>
    
        <xsl:param name="fileNamePart"/>
        
        <xsl:variable name="adaInstance" select="adaxml/data/beschikbaarstellen_medicatiegegevens"/>
        
        <xsl:variable name="buildingBlockLong" select="nf:makeBuildingBlockLong($buildingBlockShort)"/>
        
        <xsl:variable name="newFilename" select="concat($idString, '.xml')"/>
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">processing <xsl:value-of select="$newFilename"/></xsl:with-param>
        </xsl:call-template>
        
        <xsl:variable name="ntsScenario" as="xs:string?">
            <xsl:choose>
                <xsl:when test="$transactionTypeNormalized = ('retrieve', 'send')">client</xsl:when>
                <xsl:when test="$transactionTypeNormalized = ('serve', 'receive')">server</xsl:when>
                <xsl:otherwise>
                    <xsl:message terminate="yes">Unknown transactionType</xsl:message>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="matchCategoryCode" select="nf:matchCategoryCode($buildingBlockShort)"/>
        <xsl:variable name="matchResource" select="nf:matchResource($buildingBlockShort)"/>
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg"> <xsl:value-of select="$newFilename"/> has matchCategoryCode <xsl:value-of select="$matchCategoryCode"/> and mResource<xsl:value-of select="$matchResource"/> 
                and the buildingBlockshort: <xsl:value-of select="$buildingBlockShort"/> and long: <xsl:value-of select="$buildingBlockLong"/> </xsl:with-param>
        </xsl:call-template>
        
        <xsl:variable name="patient" select="$adaInstance[1]/patient[1]"/>
        <xsl:variable name="patientBsn" select="$patient/identificatienummer/@value"/>
        <xsl:variable name="patientName">
            <xsl:choose>
                <xsl:when test="$patient/naamgegevens[*[not(name() = 'naamgebruik')]]">
                    <xsl:value-of select="translate(normalize-space(string-join($patient/naamgegevens[1]//*[not(name() = 'naamgebruik')]/@value, ' ')), '_. ', '--')"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="util:logMessage">
                        <xsl:with-param name="level" select="$logFATAL"/>
                        <xsl:with-param name="msg">Cannot determine patient name: <xsl:value-of select="$patientBsn"/></xsl:with-param>
                        <xsl:with-param name="terminate" select="true()"/>
                    </xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        
        <xsl:variable name="theParamParts">
            <xsl:value-of select="concat('category=http://snomed.info/sct|', $matchCategoryCode, '&amp;_include=', $matchResource, ':medication','&amp;_include=', $matchResource, ':subject')"/>
        </xsl:variable>
        <xsl:variable name="practitionerParamParts" select="'&amp;_include:iterate=PractitionerRole:organization&amp;_include:iterate=PractitionerRole:practitioner&amp;_include:iterate=PractitionerRole:location'"/>
        <xsl:variable name="theAdditionalParamParts">
            <!-- MP-1555: added additional includes-->
            <xsl:choose>
                <!-- MA -->
                <xsl:when test="$buildingBlockShort = 'MA'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':reason', '&amp;_include=', $matchResource, ':next-practitioner', '&amp;_include=', $matchResource, ':requester', $practitionerParamParts)"/>
                </xsl:when>
                <!-- MGB -->
                <xsl:when test="$buildingBlockShort = 'MGB'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':author', '&amp;_include=', $matchResource, ':prescriber', '&amp;_include=', $matchResource, ':source', $practitionerParamParts)"/>
                </xsl:when>
                <!-- MTD -->
                <xsl:when test="$buildingBlockShort = 'MTD'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':performer', $practitionerParamParts)"/>
                </xsl:when>
                <!-- MVE -->
                <xsl:when test="$buildingBlockShort = 'MVE'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':performer', '&amp;_include=', $matchResource, ':destination', $practitionerParamParts)"/>
                </xsl:when>
                <!-- TA -->
                <xsl:when test="$buildingBlockShort = 'TA'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':performer', $practitionerParamParts)"/>   
                </xsl:when>
                <!-- VV -->
                <xsl:when test="$buildingBlockShort = 'VV'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':requester', '&amp;_include=', $matchResource, ':dispense-location', $practitionerParamParts)"/>   
                </xsl:when>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="theScenarioParams" select="concat('?patient.identifier=', $bsnSystem, '|', $patientBsn, '&amp;', $theParamParts, $theAdditionalParamParts)"/>
        <xsl:variable name="theScenarioParamsLatestStop" select="concat('?patient=', $bsnSystem, '|', $patientBsn, '&amp;', $theParamParts, $theAdditionalParamParts)"/>
        <xsl:variable name="theScenarioParamsMedMij" select="concat('?', $theParamParts, $theAdditionalParamParts)"/>
        
        <xsl:variable name="returnCount" select="(count($adaInstance/medicamenteuze_behandeling/*[not(self::identificatie)] | $adaInstance//medicamenteuze_behandeling_id/parent::node()))"/>
        <!-- Select ADA Medication entries -->
        <xsl:variable name="medicationValues" as="xs:string*" select="$adaInstance/medicamenteuze_behandeling//farmaceutisch_product/@value | $adaInstance//medicamenteuze_behandeling_id/..//farmaceutisch_product/@value"/>
        <xsl:variable name="medicationValuesDistinct" as="xs:string*" select="distinct-values($medicationValues)"/>  
        <xsl:variable name="expectedMedCount" select="count($medicationValuesDistinct)"/>
        <xsl:variable name="returnEntryCount" select="$returnCount + $expectedMedCount"/>
        <xsl:variable name="returnEntryBreakdown">
            <xsl:choose>
                <xsl:when test="$returnEntryCount gt 0">
                    <xsl:value-of select="concat('(Consists of ', $returnCount, ' ', $matchResource, ' and ', $expectedMedCount, ' Medication resources.)')"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:text>(Consists of no resources.)</xsl:text>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">outputting <xsl:value-of select="$newFilename"/></xsl:with-param>
        </xsl:call-template>
        <xsl:choose>
            <xsl:when test="$transactionTypeNormalized = ('retrieve', 'serve')">
                <xsl:choose>
                    <!--Only the individual Consolidation ada instances (i.e. CONS-MA, CONS-MGB and CONS-TA) need to be converted to a retrieve test script-->
                    <!--For Consolidation there is no serve use case-->
                    <xsl:when test="($transactionTypeNormalized = 'retrieve' and $buildingBlockShort != 'CONS') or ($transactionTypeNormalized = 'serve' and not(contains($buildingBlockShort, 'CONS')))">
                        <xsl:result-document href="{concat($outputDirNormalized, nf:makeCLCategoryFolder($buildingBlockShort), '/', nf:makeCLSubcategoryFolder($buildingBlockShort), '/', nf:makeCLRoleFolder($transactionTypeNormalized, $buildingBlockShort), '/', $newFilename)}">
                            <TestScript xmlns="http://hl7.org/fhir" xmlns:nts="http://nictiz.nl/xsl/testscript" nts:scenario="{$ntsScenario}">
                                <id value="{$idString}"/>
                                <version value="r4-mp9-3.0.0"/>
                                <name value="{$idString}"/>
                                <title value="{$testScriptTitle}"/>
                                
                                <description value="{$testScriptDescription}"/>
                                <!-- NICTIZ-34243 "nl-core-Patient-mp9-" niet verwijderen, wordt later gebruikt om Bearer token op te halen middels QualificationTokens.json -->
                                <nts:authToken patientResourceId="nl-core-Patient-mp9-{$patientName}" nts:in-targets="MedMij"/>
                                <nts:includeDateT value="no"/>
                                
                                <test id="{$idString}-01">
                                    <name value="Scenario {$scenarioString/@theScenarioX}"/>
                                    <description value="{$testDescription}"/>
                                    <xsl:choose>
                                        <xsl:when test="$transactionTypeNormalized = 'retrieve'">
                                            <nts:include value="test.client.search" scope="common" nts:in-targets="#default">
                                                <nts:with-parameter name="description" value="Test client to retrieve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                                <nts:with-parameter name="params" value="{$theScenarioParams}"/>
                                            </nts:include>
                                            <nts:include value="medmij/test.phr.search" useToken="true" scope="common" nts:in-targets="MedMij">
                                                <nts:with-parameter name="description" value="Test PHR client to retrieve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                                <nts:with-parameter name="params" value="{$theScenarioParamsMedMij}"/>
                                            </nts:include>
                                            <nts:include value="canary-assert.response.successfulSearch" scope="common"/>
                                            <nts:include value="assert-returnCount" scope="project">
                                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                                <nts:with-parameter name="count" value="{$returnCount}"/>
                                            </nts:include>
                                            <!-- Assert Medication count -->
                                            <nts:include value="assert-returnCount" scope="project">
                                                <nts:with-parameter name="resource" value="Medication"/>
                                                <nts:with-parameter name="count" value="{$expectedMedCount}"/>
                                            </nts:include> 
                                        </xsl:when>
                                        <xsl:when test="$transactionTypeNormalized = 'serve'">     
                                            <!--NICTIZ-29763 removed CheckContent from target so no content asserts scripts will be generated
                                                 <nts:include value="test.server.search" scope="common" nts:in-targets="#default CheckContent">-->
                                            <nts:include value="test.server.search" scope="common" nts:in-targets="#default">
                                                <nts:with-parameter name="description" value="Test server to serve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                                <nts:with-parameter name="params" value="{$theScenarioParams}"/>
                                            </nts:include>
                                            <nts:include value="medmij/test.xis.search" useToken="true" scope="common" nts:in-targets="MedMij">
                                                <nts:with-parameter name="description" value="Test XIS server to serve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                                <nts:with-parameter name="params" value="{$theScenarioParamsMedMij}"/>
                                            </nts:include>
                                            <nts:include value="assert.response.successfulSearch" scope="common"/>
                                            <nts:include value="assert-responseBundleContent-noMM"/>
                                            <nts:include value="assert-returnCountAtLeast" scope="project">
                                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                                <nts:with-parameter name="count" value="{$returnCount}"/>
                                            </nts:include>                                                                                     
                                            <!-- Assert Medication count -->
                                            <nts:include value="assert-returnCount" scope="project">
                                                <nts:with-parameter name="resource" value="Medication"/>
                                                <nts:with-parameter name="count" value="{$expectedMedCount}"/>
                                            </nts:include> 
                                        </xsl:when>
                                    </xsl:choose>
                                </test>
                            </TestScript>
                        </xsl:result-document>
                    </xsl:when>
                    <xsl:otherwise>
                        <xsl:call-template name="util:logMessage">
                            <xsl:with-param name="level" select="$logINFO"/>
                            <xsl:with-param name="msg">No test script is generated for transactionTypeNormalized: <xsl:value-of select="$transactionTypeNormalized"/> and buildingBlock <xsl:value-of select="$buildingBlockShort"/></xsl:with-param>
                            <xsl:with-param name="terminate" select="false()"/>
                        </xsl:call-template>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="util:logMessage">
                    <xsl:with-param name="level" select="$logFATAL"/>
                    <xsl:with-param name="msg">Different xslt should be called for transactionTypeNormalized: <xsl:value-of select="$transactionTypeNormalized"/></xsl:with-param>
                    <xsl:with-param name="terminate" select="true()"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:template>
    
    <xsl:template name="handleFilterScenario">
        <!-- Handle filter scenario -->
        
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:param name="scenarioString"/>
        <xsl:param name="testScriptTitle"/>
        <xsl:param name="idString"/>
        <xsl:param name="testScriptDescription"/>
        <xsl:param name="testDescription"/>
        
        <xsl:variable name="adaInstance" select="adaxml/data/beschikbaarstellen_medicatiegegevens"/>
        
        <xsl:variable name="patient" select="$adaInstance/patient"/>
        <xsl:variable name="patientBsn" select="$patient/identificatienummer/@value"/>
        <xsl:variable name="patientName">
            <xsl:choose>
                <xsl:when test="$patient/naamgegevens[*[not(name() = 'naamgebruik')]]">
                    <xsl:value-of select="translate(normalize-space(string-join($patient/naamgegevens[1]//*[not(name() = 'naamgebruik')]/@value, ' ')), '_. ', '--')"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:call-template name="util:logMessage">
                        <xsl:with-param name="level" select="$logFATAL"/>
                        <xsl:with-param name="msg">Cannot determine patient name: <xsl:value-of select="$patientBsn"/></xsl:with-param>
                        <xsl:with-param name="terminate" select="true()"/>
                    </xsl:call-template>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>
        
        <xsl:variable name="buildingBlockLong" select="nf:makeBuildingBlockLong($buildingBlockShort)"/>
        <xsl:variable name="matchCategoryCode" select="nf:matchCategoryCode($buildingBlockShort)"/>
        <xsl:variable name="matchResource" select="nf:matchResource($buildingBlockShort)"/>        
        
        <xsl:variable name="newFilename" select="concat($idString, '.xml')"/>
        
        <xsl:call-template name="util:logMessage">
            <xsl:with-param name="level" select="$logINFO"/>
            <xsl:with-param name="msg">Processing <xsl:value-of select="$newFilename"/></xsl:with-param>
        </xsl:call-template>
        
        <xsl:variable name="set0config" select="document('set0-config-generated.xml')"/>
        <xsl:variable name="configCurrentScenario" select="$set0config//*[local-name() = $testGoal]/*[local-name() = nf:first-cap($transactionTypeNormalized)]/*[local-name() = $buildingBlockLong]/TestScript[scenarioFullNumber/@value = $scenarioString/@theScenario]"/>
        
        <xsl:variable name="additionalScenarioParams" select="$configCurrentScenario/params/@value" as="xs:string?"/>
        <xsl:variable name="theParamParts">
            <xsl:variable name="additionalScenarioParamsNormalized">
                <xsl:choose>
                    <xsl:when test="starts-with($additionalScenarioParams, '&amp;amp;') or string-length($additionalScenarioParams) = 0">
                        <xsl:value-of select="$additionalScenarioParams"/>
                    </xsl:when>
                    <xsl:when test="starts-with($additionalScenarioParams, '&amp;')">
                        <xsl:value-of select="concat('&amp;',substring-after($additionalScenarioParams, '&amp;'))"/>
                    </xsl:when>
                    <xsl:when test="starts-with($additionalScenarioParams, '?')">
                        <xsl:value-of select="concat('&amp;',substring-after($additionalScenarioParams, '?'))"/>
                    </xsl:when>
                </xsl:choose>
            </xsl:variable>
            <xsl:value-of select="concat('category=http://snomed.info/sct|', $matchCategoryCode, replace($additionalScenarioParams, '&amp;', '&amp;'), '&amp;_include=', $matchResource, ':medication')"/>
        </xsl:variable>
        
        <xsl:variable name="theParamPartsLatestStop">
            <xsl:choose>
                <xsl:when test="contains($additionalScenarioParams, 'latest-stop')">
                    <xsl:value-of select="concat('category=http://snomed.info/sct|', $matchCategoryCode, '&amp;_include=', $matchResource, ':medication')"/>
                </xsl:when>
            </xsl:choose>
        </xsl:variable>
            
        
        <xsl:variable name="practitionerParamParts" select="'&amp;_include:iterate=PractitionerRole:organization&amp;_include:iterate=PractitionerRole:practitioner&amp;_include:iterate=PractitionerRole:location'"/>    
        <xsl:variable name="theAdditionalParamParts">
            <!-- MP-1555: added additional includes-->
            <xsl:choose>
                <!-- MA -->
                <xsl:when test="$buildingBlockShort = 'MA'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':reason', '&amp;_include=', $matchResource, ':next-practitioner', '&amp;_include=', $matchResource, ':requester', $practitionerParamParts)"/>
                </xsl:when>
                <!-- MGB -->
                <xsl:when test="$buildingBlockShort = 'MGB'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':author', '&amp;_include=', $matchResource, ':prescriber', '&amp;_include=', $matchResource, ':source', $practitionerParamParts)"/>
                </xsl:when>
                <!-- MTD -->
                <xsl:when test="$buildingBlockShort = 'MTD'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':performer', $practitionerParamParts)"/>
                </xsl:when>
                <!-- MVE -->
                <xsl:when test="$buildingBlockShort = 'MVE'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':performer', '&amp;_include=', $matchResource, ':destination', $practitionerParamParts)"/>
                </xsl:when>
                <!-- TA -->
                <xsl:when test="$buildingBlockShort = 'TA'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':performer', $practitionerParamParts)"/>   
                </xsl:when>
                <!-- VV -->
                <xsl:when test="$buildingBlockShort = 'VV'">
                    <xsl:value-of select="concat('&amp;_include=', $matchResource, ':requester', '&amp;_include=', $matchResource, ':dispense-location', $practitionerParamParts)"/>   
                </xsl:when>
            </xsl:choose>
        </xsl:variable>
        <xsl:variable name="theScenarioParams" select="concat('?patient.identifier=', $bsnSystem, '|', $patientBsn, '&amp;', $theParamParts, $theAdditionalParamParts)"/>
        <xsl:variable name="theScenarioParamsMedMij" select="concat('?', $theParamParts , $theAdditionalParamParts)"/>
        <xsl:variable name="theScenarioParamsLatestStop" select="concat('/$latest-stop?patient=', $bsnSystem, '|', $patientBsn, '&amp;', $theParamPartsLatestStop, $theAdditionalParamParts)"/>
        
        
        <xsl:variable name="returnCount" select="count($adaInstance/medicamenteuze_behandeling/*[not(self::identificatie)] | $adaInstance//medicamenteuze_behandeling_id/parent::node())"/>
        <xsl:variable name="returnCountLatestStop" select="count($adaInstance/medicamenteuze_behandeling/*[not(self::identificatie)] | $adaInstance//medicamenteuze_behandeling_id/parent::node())"/>
        
        <!-- Select ADA Medication entries -->
        <xsl:variable name="medicationValues" as="xs:string*" select="($adaInstance/medicamenteuze_behandeling//farmaceutisch_product/@value | $adaInstance//medicamenteuze_behandeling_id/..//farmaceutisch_product/@value)"/>
        <xsl:variable name="medicationValuesDistinct" as="xs:string*" select="distinct-values($medicationValues)"/>  
        <xsl:variable name="expectedMedCount" select="count($medicationValuesDistinct)"/>
        <xsl:variable name="returnEntryCount" select="$returnCount + $expectedMedCount"/>
        <xsl:variable name="returnEntryBreakdown">
            <xsl:choose>
                <xsl:when test="$returnEntryCount gt 0">
                    <xsl:value-of select="concat('(Consists of ', $returnCount, ' ', $matchResource, ' and ', $expectedMedCount, ' Medication resources.)')"/>
                </xsl:when>
                <xsl:otherwise>
                    <xsl:text>(Consists of no resources.)</xsl:text>
                </xsl:otherwise>
            </xsl:choose>
        </xsl:variable>

        <xsl:result-document href="{concat($outputDirNormalized, nf:makeCLCategoryFolder($buildingBlockShort), '/', nf:makeCLSubcategoryFolder($buildingBlockShort), '/', nf:makeCLRoleFolder($transactionTypeNormalized, $buildingBlockShort), '/', $newFilename)}">
            <xsl:variable name="ntsScenario" as="xs:string?">
                <xsl:choose>
                    <xsl:when test="$transactionTypeNormalized = ('retrieve')">client</xsl:when>
                    <xsl:when test="$transactionTypeNormalized = ('serve')">server</xsl:when>
                    <xsl:otherwise>
                        <xsl:call-template name="util:logMessage">
                            <xsl:with-param name="level" select="$logFATAL"/>
                            <xsl:with-param name="msg">Unknown $transactionTypeNormalized: <xsl:value-of select="$transactionTypeNormalized"/></xsl:with-param>
                            <xsl:with-param name="terminate" select="true()"/>
                        </xsl:call-template>
                    </xsl:otherwise>
                </xsl:choose>
            </xsl:variable>            
            
            <TestScript xmlns="http://hl7.org/fhir" xmlns:nts="http://nictiz.nl/xsl/testscript" nts:scenario="{$ntsScenario}">
                <!-- Currently 'include' is used to inject filter-identifier variable. We just copy, NTS handles correct positioning -->
                <xsl:if test="$configCurrentScenario/include/*">
                    <xsl:apply-templates select="$configCurrentScenario/include/*" mode="copy"/>
                </xsl:if>
                
                <id value="{$idString}"/>
                <version value="r4-mp9-3.0.0"/>
                <name value="{$idString}"/>
                <title value="{$testScriptTitle}"/>
                <description value="{$testScriptDescription}"/>
                <!-- NICTIZ-34243 "nl-core-Patient-mp9-" niet verwijderen, wordt later gebruikt om Bearer token op te halen middels QualificationTokens.json -->
                <nts:authToken patientResourceId="nl-core-Patient-mp9-{$patientName}" nts:in-targets="MedMij"/>
                <xsl:if test="contains($additionalScenarioParams, '${DATE, T,')">
                    <nts:includeDateT value="yes"/>
                </xsl:if>
                
                <test id="{$idString}-01">
                    <name value="Scenario {$scenarioString/@theScenarioX}"/>
                    <description value="{$testDescription}"/>
                    <xsl:choose>
                        <xsl:when test="$transactionTypeNormalized = 'retrieve'">
                            <!-- retrieve request -->
                            <xsl:choose>
                                <xsl:when test="string-length($theParamPartsLatestStop) > 0">
                                    <nts:include value="test.client.operation" scope="common" nts:in-targets="#default">
                                        <nts:with-parameter name="description" value="Test client to retrieve the latest stop of the {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                        <nts:with-parameter name="resource" value="{$matchResource}"/>
                                        <nts:with-parameter name="params" value="{$theScenarioParamsLatestStop}"/>
                                    </nts:include>
                                </xsl:when>
                                <xsl:when test="$theScenarioParams">
                                    <nts:include value="test.client.search" scope="common" nts:in-targets="#default">
                                        <nts:with-parameter name="description" value="Test client to retrieve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                        <nts:with-parameter name="resource" value="{$matchResource}"/>
                                        <nts:with-parameter name="params" value="{$theScenarioParams}"/>
                                    </nts:include>
                                    <nts:include value="medmij/test.phr.search" useToken="true" scope="common" nts:in-targets="MedMij">
                                        <nts:with-parameter name="description" value="Test PHR client to retrieve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                        <nts:with-parameter name="resource" value="{$matchResource}"/>
                                        <nts:with-parameter name="params" value="{$theScenarioParamsMedMij}"/>
                                    </nts:include>
                                </xsl:when>
                            </xsl:choose>
                            
                            <nts:include value="canary-assert.response.successfulSearch" scope="common"/>
                            <nts:include value="assert-returnCount" scope="project">
                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                <nts:with-parameter name="count" value="{$returnCount}"/>
                            </nts:include>
                            <!-- Assert Medication count -->
                            <nts:include value="assert-returnCount" scope="project">
                                <nts:with-parameter name="resource" value="Medication"/>
                                <nts:with-parameter name="count" value="{$expectedMedCount}"/>
                            </nts:include> 
                        </xsl:when>
                        <xsl:when test="$transactionTypeNormalized = 'serve'">                           
                            <!--NICTIZ-29763 removed CheckContent from target so no content asserts scripts will be generated
                                 <nts:include value="test.server.search" scope="common" nts:in-targets="#default CheckContent">-->
                            
                            <xsl:choose>
                                <xsl:when test="string-length($theParamPartsLatestStop) > 0">
                                    <nts:include value="test.server.operation" scope="common" nts:in-targets="#default">
                                        <nts:with-parameter name="description" value="Test server to serve the latest stop of the {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                        <nts:with-parameter name="resource" value="{$matchResource}"/>
                                        <nts:with-parameter name="params" value="{$theScenarioParamsLatestStop}"/>
                                    </nts:include>
                                </xsl:when>
                                <xsl:when test="$theScenarioParams">
                                    <nts:include value="test.server.search" scope="common" nts:in-targets="#default">
                                        <nts:with-parameter name="description" value="Test server to serve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                        <nts:with-parameter name="resource" value="{$matchResource}"/>
                                        <nts:with-parameter name="params" value="{$theScenarioParams}"/>
                                    </nts:include>
                                    <nts:include value="medmij/test.xis.search" useToken="true" scope="common" nts:in-targets="MedMij">
                                        <nts:with-parameter name="description" value="Test XIS server to serve {$matchResource} resource(s) representing MP9 building block {$buildingBlockLong}"/>
                                        <nts:with-parameter name="resource" value="{$matchResource}"/>
                                        <nts:with-parameter name="params" value="{$theScenarioParamsMedMij}"/>
                                    </nts:include>
                                </xsl:when>
                            </xsl:choose>
                            
                            <nts:include value="assert.response.successfulSearch" scope="common"/>
                            <nts:include value="assert-responseBundleContent-noMM"/>
                            <nts:include value="assert-returnCount" scope="project">
                                <nts:with-parameter name="resource" value="{$matchResource}"/>
                                <nts:with-parameter name="count" value="{$returnCount}"/>
                            </nts:include>                            
                            <!-- Assert Medication count -->
                            <nts:include value="assert-returnCount" scope="project">
                                <nts:with-parameter name="resource" value="Medication"/>
                                <nts:with-parameter name="count" value="{$expectedMedCount}"/>
                            </nts:include> 
                        </xsl:when>
                        <xsl:otherwise>
                            <xsl:call-template name="util:logMessage">
                                <xsl:with-param name="level" select="$logFATAL"/>
                                <xsl:with-param name="msg">Different xslt should be called for $transactionTypeNormalized: <xsl:value-of select="$transactionTypeNormalized"/></xsl:with-param>
                                <xsl:with-param name="terminate" select="true()"/>
                            </xsl:call-template>
                        </xsl:otherwise>
                    </xsl:choose>
                </test>
            </TestScript>
        </xsl:result-document>
        
    </xsl:template>
    
    <xsl:function name="nf:makeCLRoleFolder" as="xs:string">
        <!-- Change the folder names to contain "-System" and include the role code  -->
        <xsl:param name="transactionType" as="xs:string?">
            <!-- The transactionType to be transformed  --></xsl:param>
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:variable name="transactionTypeNormalized" select="normalize-space(lower-case($transactionType))"/>
        <xsl:choose>
            <xsl:when test="$transactionTypeNormalized = 'retrieve'"><xsl:value-of select="concat('Retrieving-MGR-',$buildingBlockShort)"/></xsl:when>
            <xsl:when test="$transactionTypeNormalized = 'serve'"><xsl:value-of select="concat('Serving-MGB-',$buildingBlockShort)"/></xsl:when>
            <xsl:when test="$transactionTypeNormalized = 'receive'"><xsl:value-of select="concat('Receiving-MGO-',$buildingBlockShort)"/></xsl:when>
            <xsl:when test="$transactionTypeNormalized = 'send'"><xsl:value-of select="concat('Sending-MGS-',$buildingBlockShort)"/></xsl:when>
            <!-- fallback: Keep current behaviour -->
            <xsl:otherwise>
                <xsl:value-of select="nf:first-cap($transactionType)"/>
            </xsl:otherwise>
        </xsl:choose>
    </xsl:function>
    
    <xsl:function name="nf:makeBuildingBlockLong" as="xs:string?">
        <!-- Make long building block string based on short building block string -->
        
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:choose>
            <!-- consolidation buildingBlockShort is a string like "CONS-MA" -->
            <xsl:when test="contains($buildingBlockShort, 'MA')">MedicationAgreement</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MGB')">MedicationUse</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'TA')">AdministrationAgreement</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MTD')">MedicationAdministration</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'WDS')">VariableDosingRegimen</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'VV')">DispenseRequest</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MVE')">MedicationDispense</xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="util:logMessage">
                    <xsl:with-param name="level" select="$logFATAL"/>
                    <xsl:with-param name="msg">Could not determine building block: <xsl:value-of select="$buildingBlockShort"/></xsl:with-param>
                    <xsl:with-param name="terminate" select="true()"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
        
    </xsl:function>

    <xsl:function name="nf:makeCLCategoryFolder" as="xs:string?">
        <!-- Make Conformancelab category folder name string based on short building block string -->
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:choose>
            <!-- consolidation buildingBlockShort is a string like "CONS-MA" -->
            <xsl:when test="contains($buildingBlockShort, 'CONS')">Cons</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MA')">Step-3</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MGB')">Step-4</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'TA')">Step-5</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MTD')">Step-6</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'WDS')">Step-3</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'VV')">Step-3</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MVE')">Step-5</xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="util:logMessage">
                    <xsl:with-param name="level" select="$logFATAL"/>
                    <xsl:with-param name="msg">Could not determine building block: <xsl:value-of select="$buildingBlockShort"/></xsl:with-param>
                    <xsl:with-param name="terminate" select="true()"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
        
    </xsl:function>

    <xsl:function name="nf:makeCLSubcategoryFolder" as="xs:string?">
        <!-- Make Conformancelab subcategory folder name string based on short building block string -->
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:choose>
            <!-- consolidation buildingBlockShort is a string like "CONS-MA" -->
            <xsl:when test="contains($buildingBlockShort, 'MA')">MA</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MGB')">MGB</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'TA')">TA</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MTD')">MTD</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'WDS')">WDS</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'VV')">VV</xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MVE')">MVE</xsl:when>
            <xsl:otherwise>
                <xsl:call-template name="util:logMessage">
                    <xsl:with-param name="level" select="$logFATAL"/>
                    <xsl:with-param name="msg">Could not determine building block: <xsl:value-of select="$buildingBlockShort"/></xsl:with-param>
                    <xsl:with-param name="terminate" select="true()"/>
                </xsl:call-template>
            </xsl:otherwise>
        </xsl:choose>
        
    </xsl:function>
    
    <xsl:function name="nf:matchCategoryCode" as="xs:string?">
        <!-- Match FHIR Category code based on short building block string -->
        
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:choose>
            <xsl:when test="contains($buildingBlockShort, 'TA')">
                <xsl:value-of select="$taCode"/>
            </xsl:when>
            <xsl:when test="$buildingBlockShort = 'VV'">
                <xsl:value-of select="$vvCode"/>
            </xsl:when>
            <xsl:when test="$buildingBlockShort = 'MTD'">
                <xsl:value-of select="$mtdCode"/>
            </xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MA')">
                <xsl:value-of select="$maCodeMP920"/>
            </xsl:when>
            <xsl:when test="$buildingBlockShort = 'MVE'">
                <xsl:value-of select="$mveCode"/>
            </xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MGB')">
                <xsl:value-of select="$mgbCode"/>
            </xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'WDS')">
                <xsl:value-of select="$wdsCode"/>
            </xsl:when>
        </xsl:choose>
        
    </xsl:function>
    
    <xsl:function name="nf:matchResource" as="xs:string?">
        <!-- Match FHIR Resource based on short building block string -->
        <xsl:param name="buildingBlockShort" as="xs:string?">
            <!-- short building block string: MA/WDS/VV/TA/MVE/MGB/MTD --></xsl:param>
        
        <xsl:choose>
            <xsl:when test="contains($buildingBlockShort, 'TA') or $buildingBlockShort = 'MVE'">
                <xsl:value-of select="'MedicationDispense'"/>
            </xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MA') or contains($buildingBlockShort, 'WDS')  or $buildingBlockShort = ('VV')">
                <xsl:value-of select="'MedicationRequest'"/>
            </xsl:when>
            <xsl:when test="contains($buildingBlockShort, 'MGB')">
                <xsl:value-of select="'MedicationStatement'"/>
            </xsl:when>
            <xsl:when test="$buildingBlockShort = 'MTD'">
                <xsl:value-of select="'MedicationAdministration'"/>
            </xsl:when>
        </xsl:choose>
        
    </xsl:function>
    
</xsl:stylesheet>
<?xml version="1.0" encoding="UTF-8"?>
<!--
  Retire standOff
  https://github.com/dracor-org/dracor-schema/issues/133
-->
<xsl:stylesheet
  xmlns:xsl="http://www.w3.org/1999/XSL/Transform"
  xmlns:xs="http://www.w3.org/2001/XMLSchema"
  xmlns:tei="http://www.tei-c.org/ns/1.0"
  xmlns:f="urn:dracor:migration:functions"
  xmlns="http://www.tei-c.org/ns/1.0"
  exclude-result-prefixes="tei xs f"
  version="3.0">

  <xsl:output method="xml" />

  <xsl:mode name="reindent" on-no-match="shallow-copy"/>

  <!-- indentation of a node, i.e. the whitespace after the last line break
    in the preceding whitespace-only text node -->
  <xsl:function name="f:indent" as="xs:string">
    <xsl:param name="node" as="node()?"/>
    <xsl:variable
      name="ws"
      select="string($node/preceding-sibling::node()[1][self::text()][normalize-space() = ''])"/>
    <xsl:sequence select="if (contains($ws, '&#10;')) then replace($ws, '^.*&#10;', '', 's') else ''"/>
  </xsl:function>

  <xsl:variable
    name="relation"
    select="//tei:standOff/tei:listRelation/tei:relation[
      @name='wikidata' and starts-with(@passive, 'http://www.wikidata.org/entity/Q')
    ]"/>

  <xsl:variable name="events" select="//tei:standOff/tei:listEvent[tei:event[@type = ('print', 'written', 'premiere')]]"/>

  <xsl:variable name="wikidata-bibl" as="element()?">
    <xsl:if test="exists($relation)">
      <bibl type="wikidata">
        <idno>
          <xsl:value-of select="substring-after($relation[1]/@passive, 'http://www.wikidata.org/entity/')"/>
        </idno>
      </bibl>
    </xsl:if>
  </xsl:variable>

  <xsl:template match="tei:TEI/tei:teiHeader/tei:fileDesc/tei:sourceDesc">
    <xsl:call-template name="append">
      <xsl:with-param name="new" select="
        (if (tei:bibl[@type='wikidata']) then () else $wikidata-bibl),
        (if (tei:listEvent) then () else $events)"/>
    </xsl:call-template>
  </xsl:template>

  <!-- if sourceDesc already has a listEvent, merge in the events from
    standOff whose type is not yet present -->
  <xsl:template match="tei:TEI/tei:teiHeader/tei:fileDesc/tei:sourceDesc/tei:listEvent[1]">
    <xsl:call-template name="append">
      <xsl:with-param name="new" select="$events/tei:event[not(@type = current()/tei:event/@type)]"/>
    </xsl:call-template>
  </xsl:template>

  <!-- copy the context element, appending $new after its last child so that
    the new children line up with the existing ones -->
  <xsl:template name="append">
    <xsl:param name="new" as="element()*"/>
    <!-- whitespace before the first child element, used to separate the new
      children -->
    <xsl:variable
      name="sep"
      select="string(*[1]/preceding-sibling::node()[1][self::text()][normalize-space() = ''])"/>
    <xsl:variable name="indent" select="f:indent(*[1])"/>
    <!-- whitespace before the closing tag, to be output after the new children -->
    <xsl:variable name="trailing" select="node()[last()][self::text()][normalize-space() = '']"/>
    <xsl:copy>
      <xsl:apply-templates select="@* | node() except $trailing"/>
      <xsl:for-each select="$new">
        <xsl:value-of select="$sep"/>
        <xsl:apply-templates select="." mode="reindent">
          <xsl:with-param name="old" select="f:indent(.)" tunnel="yes"/>
          <xsl:with-param name="new" select="$indent" tunnel="yes"/>
        </xsl:apply-templates>
      </xsl:for-each>
      <xsl:copy-of select="$trailing"/>
    </xsl:copy>
  </xsl:template>

  <!-- shift the indentation of nodes moved from standOff to sourceDesc -->
  <xsl:template match="text()[normalize-space() = ''][contains(., '&#10;')]" mode="reindent">
    <xsl:param name="old" as="xs:string" tunnel="yes"/>
    <xsl:param name="new" as="xs:string" tunnel="yes"/>
    <xsl:variable name="indent" select="replace(., '^.*&#10;', '', 's')"/>
    <xsl:value-of select="substring(., 1, string-length(.) - string-length($indent))"/>
    <xsl:value-of select="if (starts-with($indent, $old))
      then concat($new, substring($indent, string-length($old) + 1))
      else $indent"/>
  </xsl:template>

  <xsl:template match="tei:standOff">
  </xsl:template>

  <!-- drop the indentation before the removed standOff to avoid an empty line -->
  <xsl:template match="text()[normalize-space() = ''][following-sibling::node()[1][self::tei:standOff]]">
  </xsl:template>

  <xsl:template match="@*|*|processing-instruction()|comment()|node()">
    <xsl:copy>
      <xsl:apply-templates select="@*|*|processing-instruction()|comment()|node()"/>
    </xsl:copy>
  </xsl:template>
</xsl:stylesheet>

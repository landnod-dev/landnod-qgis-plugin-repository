# Current distribution status

## Projekt 1.1.8 a pluginy — 22. 12. 2026

Projekt bez vloženého Pythonu vrátane histórie štýlov, s inštalátormi pre Linux a Windows.
Focus 1.1.4 zabezpečuje výber projektu vo formulári. Plugin Share Layer Styles 1.1.3 pri ukladaní
neopakuje upozornenie na už preskočené nezmenené rozdiely počas práce s projektom.
Analyze Terrain 1.1.3 a experimentálny Pricing and Planning 1.1.2 dopĺňajú kontrolu závislostí.
Plotline 1.0.2 a Polygonizer 1.0.1 zostávajú v katalógu bez zmeny.

## Projekt 1.1.7 — inštalácia a obnova — 11. 12. 2026

Explicitné zadanie používateľa: samostatné Linux/Windows skripty publikované vedľa QGZ.
Vydanie `qgis-project-v1.1.7` pridáva oba inštalátory; QGZ je bitovo rovnaký ako 1.1.6.
Detekcia stavu/cesty, služba PostgreSQL s vlastnými údajmi, TLS verify-full, premenné,
samostatný profil a spúšťač, latest stabilný projekt so SHA-256, záloha pracovného projektu/DB konfigurácie a rollback.
Heslo sa predvolene neukladá. [Návod, testy a obmedzenia](docs/project-installers.md).

## Návod pre pripojenie kolegov — 11. 12. 2026

README obsahuje postup od údajov správcu cez súbor služby, CA `root.crt`, `PGSERVICEFILE`, reštart,
SSL `verify-full`, test/autentifikáciu a otvorenie projektu až po miestny koreň Focusu. Dopĺňa rozlíšenie
DB/hlavného hesla QGIS, neplatných šablónových hodnôt, diagnostiku BOM/sekcie a tabuľku konkrétnych chýb.
Rovnaký návod je verejne dostupný v README distribučného katalógu. Kontrolovaná syntax ukážok a odkazy;
CA balík bol samostatne overený s reálnym cieľom cez TLS `verify-full` iba na čítanie. Celý Windows GUI
postup sa tu nespúšťal. Dokumentačné publikovanie bez zmien projektu, ZIPov, katalógu/XML alebo DB.

## Verified coordinated release — 2026-12-10

Public Focus, Terrain, Share Layer Styles and Pricing **1.1.1** are uploaded and verified:
exact published source, isolated source tests, extracted-ZIP lifecycle and anonymous SHA256,
followed by complete live Pages XML verification. Plotline/Polygonizer stay at 1.0.1.
Pricing is `experimental=True`, its GitHub Release is a prerelease, and its runtime,
installer description, release notes and landing page explicitly warn that it is still in development,
very experimental and incomplete. Replacing previously numbered Pricing 2.0.1 requires manual install.
Coordinated project and full acceptance record: private `landnod-qgis/docs/release-1.1.1-20261210.md`.

## Verified public updates — 2026-12-09

Focus Filter, Analyze Terrain, Plotline, Share Layer Styles and Polygonizer are now **1.0.1**.
Each exact source and extracted ZIP passed isolated QGIS 4.4.0 checks; published downloads and
SHA256 values were verified before XML publication, followed by complete live-entry verification.
The catalogue now includes descriptions, icons and correct installer identities for those entries.
Pricing and Planning is now **2.0.1**, verified after the approved T2/T3 data repairs. Bloxcavator is not listed;
its experimental candidate still needs manual dev-game acceptance.
Release source SHAs and checksums are recorded in `catalog/plugins.json`. Earlier notes below are historical.


## Plotline source rename — 2026-12-09

The Plotline source repository is now `landnod-qgis-plotline` (GitHub rename; old URLs redirect).
`catalog/plugins.json` records the new name. The live XML is unchanged until the next explicit publication,
which will also add descriptions/icons from metadata and link this public repository instead of private sources.
Published entries: Analyze Terrain, Focus Filter, Plotline, Polygonizer, Share Layer Styles 1.0.0; Pricing and Planning 2.0.0.

## Installer catalogue correction — 2026-12-09

All six XML entries now use the import package name plus `.zip` for `file_name`.
QGIS derives its destination directory from this field before the first dot; versioned asset names
previously produced incorrect directories such as `landnod_focus-1`.
Release URLs, immutable assets, versions and SHA256 values are unchanged. Each public ZIP was downloaded,
checksum-verified and extracted/copied using the directory identity derived by QGIS in disposable storage.
The shared generator and regression test are corrected in landnod-automation.

Updated 2026-11-24. Initial public publication is complete and verified.

Public QGIS repository: https://landnod-dev.github.io/landnod-qgis-plugin-repository/plugins.xml

All six independent Landnod packages are released as 1.0.0. Each passed isolated QGIS 4.4 / Qt 6 checks,
extracted-ZIP initialization, anonymous download, SHA256 verification and verification in the live Pages XML.
Source repository/commit and checksums are recorded in catalog/plugins.json. Source repositories remain private.

- Landnod Analyze Terrain 1.0.0
- Landnod Focus Filter 1.0.0
- Landnod Plotline 1.0.0
- Landnod Polygonizer 1.0.0
- Landnod Pricing and Planning 1.0.0 (superseded by the 2.0.0 release)
- Landnod Share Layer Styles 1.0.0

Releases remain manual and selected per plugin. No automatic public release is triggered by source commits.
Catalogue history was audited before changing visibility. ZIPs exclude profiles, dumps, caches, tests and SQL.
The verified repository is registered in the local QGIS 4 default profile.

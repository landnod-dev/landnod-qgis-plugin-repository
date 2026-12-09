# Current distribution status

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

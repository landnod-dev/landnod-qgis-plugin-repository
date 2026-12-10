# Landnod QGIS plugin repository

Public distribution catalogue for independent Landnod plugins for QGIS 4.
Plugin sources remain in separate repositories. This repository contains release metadata and immutable ZIP assets.

In QGIS open **Plugins → Manage and Install Plugins → Settings → Plugin Repositories → Add**:

```text
Name: Landnod
URL: https://landnod-dev.github.io/landnod-qgis-plugin-repository/plugins.xml
```

Plugin identities: Landnod Analyze Terrain, Landnod Share Layer Styles, Landnod Focus Filter,
Landnod Plotline, Landnod Polygonizer and Landnod Pricing and Planning.
All use the Landnod menu and toolbar. The interface is Slovak and prepared for Qt localization;
plugin and menu identities are English.

Releases contain no passwords, tokens, database dumps, working projects or user settings.
Configure your own connection through QGIS Authentication Manager and protect its encrypted local database with a master password.
Some functions require the corresponding Landnod PostgreSQL tables and permissions; installation never provisions database access.

Only uploaded, checksum-verified packages are listed. Releases are manual and versioned per plugin.
See [structure](docs/structure.md) and [current status](CURRENT.md). Updates are offered through QGIS, not installed unattended.

## Zostava 1.1.1 — 10. 12. 2026

Focus Filter, Analyze Terrain a Share Layer Styles sú vydané ako **1.1.1**.
Plotline a Polygonizer zostávajú **1.0.1**. Zostava je overovaná s QGIS 4.4 a projektom po GIS migráciách 047/048.
[QGIS projekt a návod pre kolegov](https://github.com/landnod-dev/landnod-qgis#spoločné-vydanie-111--qgis-4)
sú v súkromnom repozitári; potrebujete prístup od správcu organizácie.

**Pricing and Planning 1.1.1 je stále vo vývoji, veľmi experimentálny a nedokončený.**
V QGIS povoľte experimentálne pluginy. Ak máte staršie vydanie označené 2.0.1,
nové používateľom zvolené číslo 1.1.1 vyžaduje manuálnu inštaláciu z
[ZIPu vydania 1.1.1](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/tag/landnod_pricing_planning-v1.1.1).
QGIS ho neponúkne ako automatickú aktualizáciu 2.0.1. Databázové údaje zostávajú zachované.

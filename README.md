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

## QGIS projekt a kompatibilné pluginy

Focus Filter, Analyze Terrain a Share Layer Styles sú vydané ako **1.1.2**.
Plotline a Polygonizer zostávajú **1.0.1**. Zostava je overovaná s QGIS 4.4 a projektom po GIS migráciách 047/048.
Stiahnite [QGIS projekt landnod.qgz 1.1.3](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/download/qgis-project-v1.1.3/landnod.qgz).
Pred otvorením nastavte [pripojenie `landnod`](#nastavenie-pripojenia-landnod) podľa verejného návodu nižšie.
Zdrojový [repozitár projektu](https://github.com/landnod-dev/landnod-qgis) je súkromný; na tento návod a stiahnutie vydania ho nepotrebujete.

**Pricing and Planning 1.1.1 je stále vo vývoji, veľmi experimentálny a nedokončený.**
V QGIS povoľte experimentálne pluginy. Ak máte staršie vydanie označené 2.0.1,
nové používateľom zvolené číslo 1.1.1 vyžaduje manuálnu inštaláciu z
[ZIPu vydania 1.1.1](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/tag/landnod_pricing_planning-v1.1.1).
QGIS ho neponúkne ako automatickú aktualizáciu 2.0.1. Databázové údaje zostávajú zachované.

## Nastavenie pripojenia `landnod`

**Pripojenie pomenované `landnod` v Prehliadači QGIS a PostgreSQL služba `[landnod]` sú dve rôzne nastavenia.**
Samotné pomenovanie a úspešný test pripojenia s ručne vyplneným hostom službu nevytvorí.
Projekt používa `service='landnod'`; QGIS musí nájsť súbor služieb s touto presnou sekciou:

```ini
[landnod]
host=<server od správcu>
port=5432
dbname=landnod
user=<vlastné prihlasovacie meno>
sslmode=verify-full
```

Nahraďte ukážkové hodnoty údajmi od správcu; použite rovnaký host, port a používateľa ako vo funkčnom pripojení.
Heslo nie je súčasťou projektu ani tohto návodu. Pri `verify-full` treba aj dôveryhodný koreňový certifikát;
ak ho poskytne správca, nastavte `sslrootcert=` na jeho úplnú miestnu cestu. SSL overovanie nevypínajte.

### Windows: nastavenie `PGSERVICEFILE`

1. Stlačte **Win + R**, zadajte `%APPDATA%` a potvrďte Enter. Otvorí sa približne
   `C:\Users\Peter\AppData\Roaming` (meno používateľa bude vaše).
2. Vytvorte v ňom priečinok `postgresql` a doň uložte vyššie uvedený obsah ako `pg_service.conf`.
   V Poznámkovom bloku vyberte typ **Všetky súbory**, aby nevznikol `pg_service.conf.txt`.
   Použite obyčajný text UTF-8 bez BOM, ideálne s koncami riadkov LF (Unix).
   Ak už máte súbor `.pg_service.conf` s úvodnou bodkou, môžete ho ponechať; v ďalšom kroku zadajte jeho skutočný názov.
3. V QGIS otvorte **Nastavenia → Možnosti → Systém → Prostredie** a zapnite **Používať vlastné premenné prostredia**.
   Pridajte riadok:

   | Nastavenie | Hodnota |
   | --- | --- |
   | Spôsob použitia | Prepísať / Overwrite |
   | Premenná | `PGSERVICEFILE` |
   | Hodnota | `C:\Users\Peter\AppData\Roaming\postgresql\pg_service.conf` |

   Zadajte **skutočnú úplnú cestu k súboru**, nie k priečinku, bez úvodzoviek a bez zástupného `%APPDATA%`.
   Ak sa súbor volá `.pg_service.conf`, úvodná bodka musí byť aj v tejto ceste.
4. Potvrďte nastavenia, **úplne zatvorte všetky okná QGIS a znovu ho spustite**.
   Pri ceste obsahujúcej diakritiku, ktorá v QGIS nefunguje, nastavte tú istú používateľskú premennú
   `PGSERVICEFILE` priamo vo Windows: vyhľadajte **Upraviť premenné prostredia pre vaše konto**, pridajte názov
   a úplnú cestu, potom QGIS znova spustite. Záznam pre túto premennú vo vlastnom prostredí QGIS vtedy vypnite,
   aby neprepisoval systémovú hodnotu.
5. Vytvorte alebo upravte pripojenie PostgreSQL v QGIS. Do poľa **Služba / Service** napíšte `landnod`
   bez hranatých zátvoriek; host, port a databázu nechajte nevyplnené. Spustite **Test pripojenia**.
   Takto overíte práve službu používanú projektom. Potom otvorte `landnod.qgz`.

Projekt sa na každom počítači nemusí prepisovať ani ručne prepájať po vrstvách. Miestny súbor určuje pripojenie všetkých jeho vrstiev.

### Linux a macOS

Použite `~/.pg_service.conf` so sekciou `[landnod]` (vrátane prístupu k súboru z prípadného Flatpaku).
Ak súbor QGIS nenájde alebo ho máte inde, nastavte `PGSERVICEFILE` na jeho úplnú cestu rovnakým spôsobom
v prostredí QGIS a aplikáciu reštartujte. V pripojení testujte pole **Služba: `landnod`**.

### Ak stále vidíte „definition of service 'landnod' not found“

Táto chyba sa týka nájdenia definície služby. Skontrolujte presné `[landnod]`, skutočný názov súboru
bez prípony `.txt`, úplnú cestu v `PGSERVICEFILE`, textové kódovanie a reštart QGIS.
V QGIS otvorte **Pluginy → Konzola Pythonu** a postupne spustite:

```python
import os
print(os.environ.get("PGSERVICEFILE"))
print(os.path.isfile(os.environ.get("PGSERVICEFILE", "")))
```

Prvý výpis musí byť nastavená úplná cesta a druhý `True`. Pri `None` alebo `False` ešte nie je cesta dostupná
spustenému QGIS. Kód nevypisuje obsah súboru ani heslá. Ak je výsledok `True`, overte obsah sekcie a uloženie bez BOM.
Ak sa hlásenie zmení na chybu hesla, certifikátu alebo spojenia so serverom, služba sa už našla a treba riešiť túto novú chybu.

Podklady: [QGIS — PostgreSQL Service connection file](https://docs.qgis.org/4.4/en/docs/user_manual/managing_data_source/opening_data.html),
[PostgreSQL — Connection service file](https://www.postgresql.org/docs/18/libpq-pgservice.html).

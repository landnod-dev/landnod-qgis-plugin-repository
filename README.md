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

## Automatická inštalácia a obnova — Linux / Windows

Stiahnite jeden skript: [Linux](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/download/qgis-project-v1.1.8/install-landnod-linux.sh) · [Windows](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/download/qgis-project-v1.1.8/install-landnod-windows.ps1).
Potrebujete nainštalovaný QGIS 4 a Python 3.9+ (Windows skript nájde aj Python z QGIS).

Linux: `sh ./install-landnod-linux.sh`

Windows PowerShell: `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\install-landnod-windows.ps1`

Skript skontroluje existujúcu inštaláciu, pri potrebe ponúkne výber cesty a vyžiada vlastné DB údaje.
Pripraví PostgreSQL službu `landnod`, TLS, používateľské premenné a samostatný QGIS profil,
stiahne najnovší stabilný projekt a vytvorí spúšťač **Landnod QGIS**. Heslo sa predvolene neukladá.
Opätovné spustenie aktualizuje/obnoví projekt; predchádzajúci pracovný projekt a DB konfiguráciu zálohuje.
Pred obnovou zatvorte QGIS. `--check` iba skontroluje stav, `--configure` znovu vyžiada DB údaje.
Pluginy sa inštalujú samostatne cez pripravený katalóg. Podrobný [postup a umiestnenie súborov](docs/project-installers.md).
Projekt 1.1.8 používa na rozšírený výber zákazky Focus 1.1.4 bez vloženého Pythonu.

## QGIS projekt a kompatibilné pluginy

Focus Filter má verziu **1.1.4**, Analyze Terrain a Share Layer Styles majú verziu **1.1.3**.
Plotline je **1.0.2**, Polygonizer **1.0.1**. Zostava je overovaná s QGIS 4.4 a projektom po GIS migráciách 047/048.
Stiahnite [QGIS projekt landnod.qgz 1.1.8](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/download/qgis-project-v1.1.8/landnod.qgz).
Písmo popisov je v premennej projektu `landnod_font` (Projekt > Vlastnosti > Premenné), predvolene `Libre Franklin`.
Nainštalujte toto písmo, alebo premennú zmeňte na písmo, ktoré máte (napr. `Franklin Gothic Book`).
Pred otvorením nastavte [pripojenie `landnod`](#nastavenie-pripojenia-landnod) podľa verejného návodu nižšie.
Zdrojový [repozitár projektu](https://github.com/landnod-dev/landnod-qgis) je súkromný; na tento návod a stiahnutie vydania ho nepotrebujete.

**Pricing and Planning 1.1.2 je stále vo vývoji, veľmi experimentálny a nedokončený.**
V QGIS povoľte experimentálne pluginy. Ak máte staršie vydanie označené 2.0.1,
nové používateľom zvolené číslo 1.1.2 vyžaduje manuálnu inštaláciu z
[ZIPu vydania 1.1.2](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/tag/landnod_pricing_planning-v1.1.2).
QGIS ho neponúkne ako automatickú aktualizáciu 2.0.1. Databázové údaje zostávajú zachované.

## Nastavenie pripojenia `landnod`

Projekt používa PostgreSQL službu `landnod`. **Názov pripojenia v Prehliadači QGIS a služba `[landnod]` sú dve rôzne veci.**
Samotné pomenovanie pripojenia `landnod` službu nevytvorí. Na novom počítači postupujte v poradí:
**údaje od správcu → súbor služby → certifikáty → nastavenie QGIS → test a autentifikácia → otvorenie projektu**.

### 1. Pripravte si údaje od správcu

Potrebujete skutočnú adresu databázového servera, port, názov databázy a svoje databázové meno a heslo.
Môžete použiť údaje z vlastného funkčného PostgreSQL pripojenia. Prihlasovacie údaje vám pridelí správca;
inštalácia pluginov sama databázový prístup nevytvorí.

### 2. Windows: vytvorte súbor služby

Stlačte **Win + R**, zadajte `%APPDATA%` a potvrďte Enter. Otvorí sa približne
`C:\Users\Peter\AppData\Roaming` (meno používateľa bude vaše). Vytvorte v ňom priečinok `postgresql`
a doň uložte súbor **`pg_service.conf`** s touto šablónou:

```ini
[landnod]
host=SERVER_OD_SPRAVCU
port=5432
dbname=landnod
user=VLASTNE_DB_MENO
sslmode=verify-full
```

**Pred uložením nahraďte `SERVER_OD_SPRAVCU` a `VLASTNE_DB_MENO` skutočnými údajmi.**
Zástupné texty ani znaky `< >` nie sú adresou servera alebo prihlasovacím menom. Port a databázu upravte,
ak vám správca pridelil iné. Sekcia musí zostať presne `[landnod]`. **Heslo do tohto súboru nevkladajte**;
QGIS si ho vypýta pri pripojení.

V Poznámkovom bloku pri ukladaní vyberte **Všetky súbory**, aby nevznikol `pg_service.conf.txt`.
Použite obyčajný text UTF-8 bez BOM, ideálne s koncami riadkov LF (Unix).
Ak už máte `.pg_service.conf` s úvodnou bodkou, môžete ho ponechať; v kroku 4 použite jeho presný skutočný názov.

### 3. Windows: doplňte certifikáty pre SSL

Pre `verify-full` musí klient dôverovať certifikátu servera. Stiahnite verejný
[balík certifikátov Mozilla — cacert.pem](https://curl.se/ca/cacert.pem)
a uložte ho do toho istého priečinka `%APPDATA%\postgresql` s presným názvom **`root.crt`**.
Obsah stiahnutého súboru neupravujte. Nejde o osobný klientsky certifikát ani privátny kľúč.

Výsledok vo Windows má vyzerať takto:

```text
C:\Users\Peter\AppData\Roaming\postgresql\
    pg_service.conf
    root.crt
```

Názvy overte so zobrazenými príponami súborov; nesmú končiť napríklad `.txt` alebo `root.crt.pem`.
`root.crt` je predvolené umiestnenie CA súboru pre PostgreSQL vo Windows, preto pri tejto ceste netreba
pridávať `sslrootcert=`. Ak už máte `sslrootcert=` v súbore služby alebo `PGSSLROOTCERT` v prostredí,
musí odkazovať na skutočný súbor s certifikátmi. Pri inom umiestnení použite úplnú cestu k stiahnutému súboru.
Ponechajte **`sslmode=verify-full`**. Ak správca pre inú databázu určí vlastnú certifikačnú autoritu,
použite ním dodaný CA súbor.

### 4. Windows: nastavte cestu k službe v QGIS a reštartujte ho

V QGIS otvorte **Nastavenia → Možnosti → Systém → Prostredie**, zapnite
**Používať vlastné premenné prostredia** a pridajte:

| Nastavenie | Hodnota |
| --- | --- |
| Spôsob použitia | Prepísať / Overwrite |
| Premenná | `PGSERVICEFILE` |
| Hodnota | `C:\Users\Peter\AppData\Roaming\postgresql\pg_service.conf` |

Zadajte **skutočnú úplnú cestu k súboru**, s vlastným menom používateľa, nie cestu k priečinku.
Nepoužívajte úvodzovky ani zástupné `%APPDATA%`. Ak sa súbor volá `.pg_service.conf`, úvodná bodka musí byť aj v ceste.
Potvrďte nastavenia, **úplne zatvorte všetky okná QGIS a znovu ho spustite**.

Ak cesta obsahuje diakritiku a vlastné prostredie QGIS ju nespracuje správne, nastavte používateľskú
premennú `PGSERVICEFILE` priamo vo Windows: vyhľadajte **Upraviť premenné prostredia pre vaše konto**,
pridajte premennú s úplnou cestou a QGIS znova spustite. Záznam pre túto premennú vo vlastnom prostredí QGIS
vtedy vypnite, aby neprepisoval systémovú hodnotu.

### 5. Otestujte službu a prihláste sa

V QGIS vytvorte alebo upravte pripojenie PostgreSQL:

| Pole | Nastavenie |
| --- | --- |
| Názov / Name | Ľubovoľný, napríklad `Landnod` |
| Služba / Service | `landnod` bez hranatých zátvoriek |
| Host | Nevyplnený; použije sa súbor služby |
| Databáza / Database | Nevyplnená; použije sa súbor služby |
| Port | Podľa súboru služby; obvykle `5432` |
| SSL mode | **`verify-full`**, aby nastavenie dialógu neprepísalo službu slabším režimom |

Kliknite na **Test pripojenia**. Ak QGIS žiada meno a heslo k PostgreSQL, zadajte svoje **databázové** prístupy.
Heslo nie je v projekte ani v tomto návode. Bez jeho uloženia ho QGIS môže žiadať opakovane, aj po reštarte.
Pre šifrované uloženie slúži **QGIS Authentication Manager**; jeho **hlavné heslo QGIS** odomyká miestne úložisko
prístupov a je odlišné od databázového hesla. Samotné uloženie poverení do pomenovaného pripojenia nezmení
prenosný projekt, ktorý používa iba službu; overte preto aj otvorenie projektu po reštarte.

**Samotné okno „Enter Credentials“ ešte nepotvrdzuje úspešné spojenie.** Prečítajte aj chybu zobrazenú pod
poľami mena a hesla. Pri chybe servera alebo certifikátu prihlasovacie údaje nevyriešia príčinu;
použite príslušný riadok diagnostiky nižšie. Pokračujte, až keď test oznámi úspech.

### 6. Otvorte projekt a nastavte miestne priečinky

Otvorte stiahnutý [projekt landnod.qgz](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/download/qgis-project-v1.1.8/landnod.qgz).
Ak si QGIS vypýta databázové heslo aj pri otváraní projektu, použite rovnaké vlastné prístupy.
Projekt už obsahuje `service='landnod'`; nemusíte ho ručne prepájať po jednotlivých vrstvách.
V nastaveniach **Focus → Nastavenia** vyberte vlastný miestny koreň priečinkov zákaziek.
Externé rastre a ostatné zákazkové súbory musia byť dostupné aj na tomto počítači; samotný projekt ich nesťahuje.

### Linux a macOS

Rovnakú sekciu `[landnod]` uložte do **`~/.pg_service.conf`**. CA balík môžete uložiť do
**`~/.postgresql/root.crt`** (priečinok `.postgresql` podľa potreby vytvorte), prípadne nastavte `sslrootcert=`
na jeho úplnú miestnu cestu. Súbor služby a CA súbor majú teda odlišné umiestnenie.
Pri Flatpaku musia byť oba súbory dostupné zo sandboxu QGIS. Ak sa služba nenájde alebo súbor máte inde,
nastavte `PGSERVICEFILE` na jeho úplnú cestu a QGIS reštartujte. Potom vykonajte kroky 5 a 6.

### Diagnostika podľa presného hlásenia

| Hlásenie / stav | Čo overiť |
| --- | --- |
| `definition of service 'landnod' not found` | Cesta `PGSERVICEFILE`, presný názov súboru, sekcia `[landnod]`, kódovanie bez BOM a reštart QGIS. Samotný názov pripojenia v Prehliadači nestačí. |
| `could not translate host name` | V `host=` musí byť skutočná adresa servera od správcu. Nesmie tam zostať `<server>` ani `SERVER_OD_SPRAVCU`; pri skutočnej adrese overte DNS a sieť. |
| `root certificate file ... does not exist` | Uložte stiahnutý CA balík ako `%APPDATA%\postgresql\root.crt` alebo opravte explicitnú cestu `sslrootcert` / `PGSSLROOTCERT`. Heslo tento problém nevyrieši. |
| `certificate verify failed` / nezhoda mena certifikátu | Skontrolujte CA súbor a presnú adresu servera od správcu. Pre `verify-full` používajte správne DNS meno servera; TLS overovanie nevypínajte. |
| `password authentication failed` | Overte vlastné databázové meno a heslo, prípadne pridelený prístup u správcu. Hlavné heslo QGIS nie je databázové heslo. |
| `connection refused` / časový limit | Overte host, port, sieť a dostupnosť servera. |
| Test služby uspeje, ale projekt zlyhá | Po reštarte otvorte aktuálny `landnod.qgz` v rovnakom QGIS profile a pošlite celé hlásenie projektu. Úspech pripojenia s ručne vyplneným hostom ešte neoveruje službu projektu. |

Ak treba overiť cestu, sekciu a kódovanie, v QGIS otvorte **Pluginy → Konzola Pythonu** a postupne spustite:

```python
import os
from pathlib import Path
p = os.environ.get("PGSERVICEFILE", "")
path = Path(p)
exists = bool(p) and path.is_file()
print("Cesta:", repr(p))
print("Súbor existuje:", exists)
data = path.read_bytes() if exists else b""
print("Sekcia landnod:", any(line.strip() == b"[landnod]" for line in data.splitlines()))
print("Obsahuje BOM:", data.startswith((b"\xef\xbb\xbf", b"\xff\xfe", b"\xfe\xff")))
```

Po explicitnom nastavení `PGSERVICEFILE` je očakávaný výstup: úplná cesta, **`Súbor existuje: True`**,
**`Sekcia landnod: True`**, **`Obsahuje BOM: False`**. Na Linuxe/macOS môže predvolený súbor fungovať aj bez
tejto premennej. Kód vypisuje iba cestu a kontrolné výsledky, **nie obsah súboru alebo heslo**.
Aj pri správnych výsledkoch pošlite **celé aktuálne chybové hlásenie**; samotné `True` neoveruje DNS, TLS ani autentifikáciu.

Podklady: [QGIS — PostgreSQL Service connection file](https://docs.qgis.org/4.4/en/docs/user_manual/managing_data_source/opening_data.html),
[PostgreSQL — Connection service file](https://www.postgresql.org/docs/18/libpq-pgservice.html),
[PostgreSQL — SSL support](https://www.postgresql.org/docs/18/libpq-ssl.html),
[Mozilla CA balík od curl](https://curl.se/docs/caextract.html).

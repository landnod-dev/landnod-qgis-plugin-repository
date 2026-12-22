# Inštalácia a obnova projektu Landnod

Pre Linux a Windows sú vo [verejnom vydaní 1.1.8](https://github.com/landnod-dev/landnod-qgis-plugin-repository/releases/tag/qgis-project-v1.1.8)
vedľa `landnod.qgz` dva samostatné inštalátory. Každý obsahuje celý potrebný kód.
Opätovné spustenie toho istého skriptu obnoví nastavenie a stiahne najnovší stabilný projekt.
Projekt 1.1.8 neobsahuje vložený Python. Na rozšírený výber zákazky použite Focus 1.1.4 alebo novší.

## Spustenie

Najprv nainštalujte QGIS 4. Linux potrebuje Python 3.9+ a systémový QGIS alebo Flatpak `org.qgis.qgis`.
Windows potrebuje PowerShell 5.1+ a Python 3.9+; skript nájde aj Python dodávaný s QGIS/OSGeo4W.
Skripty nevyžadujú správcu a neinštalujú samotnú aplikáciu QGIS ani server PostgreSQL.

Stiahnite príslušný skript z vydania a spustite ho v termináli v priečinku so stiahnutým súborom:

Linux:

```sh
sh ./install-landnod-linux.sh
```

Windows (PowerShell):

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\install-landnod-windows.ps1
```

`Bypass` platí len pre tento proces. Pri neštandardnom Pythone pridajte `-PythonPath 'C:\cesta\python.exe'`.
Pri neštandardnom QGIS pridajte `--qgis 'C:\cesta\bin\qgis.bat'` alebo linuxovú cestu k `qgis`.
Podniková politika môže spustenie skriptov blokovať; nemeníme ju.

## Čo sa stane

1. Kontrola existujúceho projektu, PostgreSQL služby/TLS, premenných a spúšťača.
   Inštaláciu nájde podľa používateľského záznamu alebo `LANDNOD_QGIS_HOME`.
2. Pri chýbajúcej/neúplnej inštalácii vyžiada cieľový priečinok. Cestu možno zadať aj cez `--directory`.
3. Pri chýbajúcom pripojení vyžiada server, port, databázu, používateľa a skryto heslo.
   Použije TLS `verify-full` a Mozilla CA balík, prípadne zadaný vlastný CA súbor.
   Heslo sa predvolene neukladá: QGIS si ho neskôr vypýta. Voliteľné uloženie je obyčajný text
   v súkromnom `pgpass.conf`, chránený právami 0600 na Linuxe a používateľským ACL na Windows.
4. Ak je dostupné `psql` a zadáte heslo, otestuje spojenie transakciou iba na čítanie.
   Inak jasne uvedie, že spojenie je nastavené, ale sieťovo neoverené.
5. Nájde najvyššiu stabilnú verziu `qgis-project-vX.Y.Z` vo verejnom repozitári, nezávisle od vydaní pluginov.
   Skontroluje veľkosť, GitHub SHA-256, archív a prenosné zdroje `service=landnod` pred prepísaním projektu.
6. Uloží `landnod.qgz`, PostgreSQL službu a samostatný profil `landnod`, pripraví katalóg pluginov
   a vytvorí spúšťač aj položku aplikácie/ponuky Štart **Landnod QGIS**.
   Existujúce QGIS profily zostávajú zachované. Pluginy nainštalujte cez správcu pluginov.

Pri obnove najprv zatvorte QGIS. Funkčné pripojenie sa použije znovu bez opätovného vypĺňania údajov;
`--configure` vynúti nové zadanie. Nový projekt prepíše cieľový `landnod.qgz`, vrátane miestnych zmien.
Predchádzajúci pracovný projekt a konfigurácia PostgreSQL zostanú v súkromnej `.local/backups/<čas>/`;
`manifest.json` mapuje pôvodné cesty na záložné súbory. Kód a QGIS profil sa historicky nezálohujú.
Pri chybe zápisu alebo následnej kontroly sa pôvodné súbory a Windows premenné vrátia späť.

## Umiestnenie a premenné

Pod vybraným koreňom:

```text
landnod.qgz
start-landnod.sh                 # Linux
Start-Landnod.ps1                # Windows
.local/postgresql/pg_service.conf
.local/postgresql/root.crt
.local/postgresql/pgpass.conf
.local/qgis/profiles/landnod/QGIS/QGIS4.ini
.local/configure-qgis.py
.local/installation.json
.local/backups/
```

Nastaví `LANDNOD_QGIS_HOME`, `PGSERVICEFILE`, `PGSSLROOTCERT` a `PGPASSFILE`.
Linux má spravovaný blok v `~/.profile`, Windows používateľské hodnoty `HKCU\Environment`.
Globálne prostredie môže vyžadovať nové prihlásenie; vytvorený spúšťač má správne prostredie ihneď
(vrátane Flatpaku) a otvára profil `landnod`. Používajte tento spúšťač/položku ponuky.
Pôvodné iné služby a pgpass záznamy sa zachovajú. Neukladajte tento priečinok do verejného Gitu ani nezdieľajte `.local`.

Používateľský záznam cesty je v `$XDG_STATE_HOME/landnod-qgis/installation.json`
(predvolene `~/.local/state/landnod-qgis/`) alebo `%LOCALAPPDATA%\Landnod\QGIS\installation.json`.
`--check` vykoná iba miestnu kontrolu bez siete a zmien; návratový kód 0 znamená kompletné nastavenie, 1 neúplné.
Kontrola neoveruje dostupnosť DB ani vzdialenú verziu.

Externé zákazkové geodáta, písma a miestny koreň Focusu nie sú súčasťou QGZ ani inštalátorov.
Pozrite hlavný README pre následné nastavenie.

## Údržba a overenie

Spoločná implementácia je `scripts/install_landnod.py`. Po zmene spustite
`python3 scripts/build_installers.py`; generované shell/PowerShell súbory musia zodpovedať zdroju.

Overené 11. 12. 2026: 10 izolovaných testov (inštalácia/obnova, poškodený download, ochrana hesla,
zlúčenie služieb/pgpass, rollback súborov/Windows registry, najnovšie vydanie a reprodukovateľné spúšťače),
shell syntax, PowerShell parser a spustenie jeho `--check` na Linuxe.
Nastavenia PostgreSQL/TLS a startup sa overujú tiež v skutočnom QGIS 4.4 s izolovaným syntetickým profilom,
bez načítania projektu a bez DB. Celá inštalácia na skutočnom Windows sa tu nespúšťala.

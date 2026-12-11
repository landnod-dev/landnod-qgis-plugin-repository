# Landnod QGIS: installation/update/repair. Windows PowerShell 5.1+; QGIS 4.
# Python can be a regular Python 3.9+ installation or QGIS's bundled Python.
[CmdletBinding(PositionalBinding=$false)]
param([string]$PythonPath, [Parameter(ValueFromRemainingArguments=$true)][string[]]$InstallerArguments)
$ErrorActionPreference = 'Stop'
$forwardedArguments = @($InstallerArguments)
$python = $null
$prefix = @()
$candidates = @()
if ($PythonPath) { $candidates += ,@($PythonPath) }
foreach ($name in @('python.exe', 'python3.exe', 'py.exe')) {
    $found = Get-Command $name -ErrorAction SilentlyContinue
    if ($found -and $found.Source -notlike '*\WindowsApps\*') {
        if ($name -eq 'py.exe') { $candidates += ,@($found.Source, '-3') }
        else { $candidates += ,@($found.Source) }
    }
}
$roots = @($env:OSGEO4W_ROOT, 'C:\OSGeo4W', 'C:\OSGeo4W64')
foreach ($base in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
    if ($base -and (Test-Path -LiteralPath $base)) {
        $roots += @(Get-ChildItem -LiteralPath $base -Directory -Filter 'QGIS*' | Sort-Object Name -Descending | ForEach-Object { $_.FullName })
    }
}
foreach ($root in $roots) {
    if (-not $root -or -not [IO.Directory]::Exists($root)) { continue }
    foreach ($name in @('python-qgis.bat', 'python-qgis-ltr.bat')) {
        $path = Join-Path $root ('bin\' + $name)
        if (Test-Path -LiteralPath $path) { $candidates += ,@($path) }
    }
}
# On Unix this explicit PythonPath route also allows isolated bootstrap tests.
foreach ($candidate in $candidates) {
    $candidatePrefix = @($candidate | Select-Object -Skip 1)
    try {
        & $candidate[0] @candidatePrefix -c 'import sys; sys.exit(0 if sys.version_info >= (3,9) else 1)' *> $null
        if ($LASTEXITCODE -eq 0) {
            $python = $candidate[0]
            $prefix = $candidatePrefix
            break
        }
    } catch { continue }
}
if (-not $python) {
    Write-Error 'Python 3.9+ sa nenasiel. Nainstalujte QGIS 4 alebo Python; pripadne pouzite -PythonPath.'
    exit 1
}
$temporary = Join-Path ([IO.Path]::GetTempPath()) ('landnod-installer-' + [Guid]::NewGuid().ToString('N'))
[IO.Directory]::CreateDirectory($temporary) > $null
if ($env:OS -eq 'Windows_NT') {
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $acl = New-Object Security.AccessControl.DirectorySecurity
    $acl.SetAccessRuleProtection($true, $false)
    $rule = New-Object Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
    $acl.AddAccessRule($rule)
    Set-Acl -LiteralPath $temporary -AclObject $acl
}
$payload = @'
#!/usr/bin/env python3
"""Interactive per-user QGIS project installer; embedded in both public launchers.

No QGIS/Python package installation, database writes, plugins or existing QGIS
profiles are performed. Network tests use a read-only psql transaction only.
"""
from __future__ import annotations

import argparse
import configparser
from contextlib import contextmanager
import csv
from datetime import datetime, timezone
import getpass
import hashlib
import io
import json
import os
from pathlib import Path
import re
import shlex
import shutil
import ssl
import stat
import subprocess
import sys
import tempfile
import urllib.error
import urllib.parse
import urllib.request
import zipfile
import xml.etree.ElementTree as ET

REPOSITORY = 'landnod-dev/landnod-qgis-plugin-repository'
CATALOGUE = 'https://landnod-dev.github.io/landnod-qgis-plugin-repository/plugins.xml'
CA_URL = 'https://curl.se/ca/cacert.pem'
LIMIT = 50 * 1024 * 1024
WINDOWS = os.name == 'nt'
ENV_BEGIN = '# BEGIN LANDNOD QGIS INSTALLER'
ENV_END = '# END LANDNOD QGIS INSTALLER'


class InstallError(Exception):
    pass


def clean(value):
    value = str(value).strip()
    if any(ord(char) < 32 for char in value):
        raise InstallError('Hodnota obsahuje nepovolený riadiaci znak.')
    return value


def location(value):
    return Path(os.path.abspath(os.path.expanduser(clean(value))))


def state_directory():
    if WINDOWS:
        return Path(os.environ.get('LOCALAPPDATA', str(Path.home() / 'AppData/Local'))) / 'Landnod/QGIS'
    return Path(os.environ.get('XDG_STATE_HOME', str(Path.home() / '.local/state'))) / 'landnod-qgis'


def secure_directory(path):
    path = Path(path)
    if path.is_symlink():
        raise InstallError('Súkromný priečinok nesmie byť symbolický odkaz.')
    path.mkdir(parents=True, exist_ok=True, mode=0o700)
    if WINDOWS:
        # A fresh protected DACL, not merely an extra allow rule on a public directory.
        command = "$p=$env:LANDNOD_ACL_PATH;$s=[Security.Principal.WindowsIdentity]::GetCurrent().User;" \
            "$a=New-Object Security.AccessControl.DirectorySecurity;" \
            "$a.SetAccessRuleProtection($true,$false);" \
            "$r=New-Object Security.AccessControl.FileSystemAccessRule($s,'FullControl','ContainerInherit,ObjectInherit','None','Allow');" \
            "$a.AddAccessRule($r);Set-Acl -LiteralPath $p -AclObject $a"
        subprocess.run(['powershell.exe', '-NoProfile', '-NonInteractive', '-Command', command],
                       env={**os.environ, 'LANDNOD_ACL_PATH': str(path)}, check=True, capture_output=True)
    else:
        path.chmod(0o700)


def atomic_write(path, data, mode=0o600):
    path = Path(path)
    if path.is_symlink():
        raise InstallError('Cieľový súbor nesmie byť symbolický odkaz.')
    path.parent.mkdir(parents=True, exist_ok=True)
    descriptor, temporary = tempfile.mkstemp(prefix='.landnod-', dir=path.parent)
    try:
        with os.fdopen(descriptor, 'wb') as stream:
            stream.write(data)
            stream.flush()
            os.fsync(stream.fileno())
        if not WINDOWS:
            os.chmod(temporary, mode)
        os.replace(temporary, path)
    finally:
        Path(temporary).unlink(missing_ok=True)


@contextmanager
def installation_lock(folder):
    secure_directory(folder)
    with (folder / 'install.lock').open('a+b') as stream:
        if WINDOWS:
            import msvcrt
            stream.write(b'0')
            stream.flush()
            stream.seek(0)
            try:
                msvcrt.locking(stream.fileno(), msvcrt.LK_NBLCK, 1)
            except OSError:
                raise InstallError('Iný inštalátor Landnod práve beží.') from None
        else:
            import fcntl
            try:
                fcntl.flock(stream, fcntl.LOCK_EX | fcntl.LOCK_NB)
            except OSError:
                raise InstallError('Iný inštalátor Landnod práve beží.') from None
        yield


def fetch(url, limit=LIMIT):
    request = urllib.request.Request(url, headers={'User-Agent': 'Landnod-QGIS-Installer/1.0',
                                                  'Accept': 'application/vnd.github+json'})
    with urllib.request.urlopen(request, timeout=40) as response:
        data = response.read(limit + 1)
    if len(data) > limit:
        raise InstallError('Stiahnutý súbor prekračuje povolenú veľkosť.')
    return data


def latest_project(download=fetch):
    candidates = []
    for page in range(1, 21):
        rows = json.loads(download(f'https://api.github.com/repos/{REPOSITORY}/releases?per_page=100&page={page}'))
        if not isinstance(rows, list):
            raise InstallError('GitHub nevrátil platný zoznam vydaní.')
        for row in rows:
            match = re.fullmatch(r'qgis-project-v(\d+)\.(\d+)\.(\d+)', row.get('tag_name', ''))
            if not match or row.get('draft') or row.get('prerelease'):
                continue
            for asset in row.get('assets', []):
                if asset.get('name') == 'landnod.qgz':
                    candidates.append((tuple(map(int, match.groups())), row['tag_name'], asset))
        if len(rows) < 100:
            break
    else:
        raise InstallError('Zoznam vydaní je príliš dlhý; inštalátor treba aktualizovať.')
    if not candidates:
        raise InstallError('Na GitHube nie je stabilné vydanie projektu landnod.qgz.')
    _, tag, asset = max(candidates, key=lambda item: item[0])
    digest = asset.get('digest', '')
    if not isinstance(digest, str) or not re.fullmatch(r'sha256:[a-f0-9]{64}', digest):
        raise InstallError('GitHub neposkytol SHA-256 projektu. Inštalácia sa nezmenila.')
    url = f'https://github.com/{REPOSITORY}/releases/download/{tag}/landnod.qgz'
    data = download(url)
    if len(data) != asset.get('size') or hashlib.sha256(data).hexdigest() != digest[7:]:
        raise InstallError('Veľkosť alebo SHA-256 projektu nesúhlasí. Inštalácia sa nezmenila.')
    validate_project(data)
    return {'tag': tag, 'sha256': digest[7:], 'url': url}, data


def validate_project(data):
    try:
        with zipfile.ZipFile(io.BytesIO(data)) as archive:
            names = archive.infolist()
            if len(names) > 1024 or sum(item.file_size for item in names) > LIMIT:
                raise InstallError('Rozbalený projekt je príliš veľký.')
            if any(item.filename.startswith(('/', '\\')) or '..' in item.filename.replace('\\', '/').split('/')
                   or stat.S_ISLNK(item.external_attr >> 16) for item in names):
                raise InstallError('Archív projektu obsahuje nebezpečnú cestu.')
            projects = [item for item in names if item.filename.lower().endswith('.qgs')]
            if len(projects) != 1 or archive.testzip() is not None:
                raise InstallError('QGZ musí obsahovať presne jeden platný projekt.')
            xml = archive.read(projects[0])
            if b'<!ENTITY' in xml.upper():
                raise InstallError('Projekt obsahuje nepovolenú XML entitu.')
            root = ET.fromstring(xml)
            if root.tag != 'qgis':
                raise InstallError('Archív neobsahuje QGIS projekt.')
            sources = [layer.findtext('datasource', '') for layer in root.findall('.//projectlayers/maplayer')
                       if layer.findtext('provider') == 'postgres']
            if not sources or any(not re.search(r"\bservice\s*=\s*['\"]?landnod(?:['\"]|\s|$)", value)
                                  or re.search(r'\b(?:password|authcfg|host|dbname)\s*=', value) for value in sources):
                raise InstallError('Projekt nepoužíva očakávané prenosné pripojenie service=landnod.')
    except (zipfile.BadZipFile, ET.ParseError, RuntimeError) as error:
        raise InstallError('Stiahnutý QGZ je poškodený alebo nečitateľný.') from error


def ini_section(text, name, values, prefix=None):
    """Change only the owned section/keys, preserving all other services/settings."""
    lines = text.splitlines()
    headers = [(index, match.group(1)) for index, line in enumerate(lines)
               if (match := re.fullmatch(r'\s*\[([^]]+)\]\s*', line))]
    sections = [(start, headers[i + 1][0] if i + 1 < len(headers) else len(lines), section)
                for i, (start, section) in enumerate(headers)]
    own = [entry for entry in sections if entry[2] == name]
    if len(own) > 1:
        raise InstallError('Konfigurácia má duplicitnú spravovanú sekciu.')
    start, end = own[0][:2] if own else (len(lines), len(lines))
    previous = lines[start + 1:end] if own else []
    kept = [line for line in previous if prefix and not line.partition('=')[0].strip().startswith(prefix)]
    block = [f'[{name}]', *kept, *(f'{key}={value}' for key, value in values.items()), '']
    return '\n'.join([*lines[:start], *block, *lines[end:]]).rstrip() + '\n'


def connection(path):
    parser = configparser.ConfigParser(interpolation=None)
    parser.read(path, encoding='utf-8-sig')
    return dict(parser['landnod']) if parser.has_section('landnod') else {}


def read_text(path):
    return Path(path).read_text(encoding='utf-8-sig') if Path(path).is_file() else ''


def pgpass_entry(host, port, database, user, password):
    fields = [str(value).replace('\\', '\\\\').replace(':', '\\:') for value in [host, port, database, user, password]]
    return ':'.join(fields)


def merge_pgpass(text, fields, password=None):
    # Match the first four fields without splitting escaped colons or backslashes.
    prefix = pgpass_entry(fields['host'], fields['port'], fields['dbname'], fields['user'], '')
    kept = [line for line in text.splitlines() if not line.startswith(prefix)]
    if password is not None:
        kept.insert(0, prefix + password.replace('\\', '\\\\').replace(':', '\\:'))
    return '\n'.join(kept).rstrip() + ('\n' if kept else '')


def paths(root):
    private = root / '.local'
    return {'project': root / 'landnod.qgz', 'service': private / 'postgresql/pg_service.conf',
            'ca': private / 'postgresql/root.crt', 'password': private / 'postgresql/pgpass.conf',
            'profile': private / 'qgis/profiles/landnod/QGIS/QGIS4.ini',
            'startup': private / 'configure-qgis.py', 'manifest': private / 'installation.json'}


def environment(root):
    files = paths(root)
    return {'LANDNOD_QGIS_HOME': str(root), 'PGSERVICEFILE': str(files['service']),
            'PGSSLROOTCERT': str(files['ca']), 'PGPASSFILE': str(files['password'])}


def environment_block(values):
    return ENV_BEGIN + '\n' + '\n'.join(f'export {key}={shlex.quote(value)}' for key, value in values.items()) + '\n' + ENV_END


def update_environment(text, values):
    if text.count(ENV_BEGIN) != text.count(ENV_END) or text.count(ENV_BEGIN) > 1:
        raise InstallError('Poškodený spravovaný blok v ~/.profile.')
    block = environment_block(values)
    if ENV_BEGIN in text:
        return re.sub(re.escape(ENV_BEGIN) + r'.*?' + re.escape(ENV_END), lambda _: block, text, flags=re.S)
    return text.rstrip() + '\n\n' + block + '\n'


def user_environment():
    if not WINDOWS:
        return dict(os.environ)
    import winreg
    result = {}
    try:
        registry = winreg.OpenKey(winreg.HKEY_CURRENT_USER, 'Environment', 0, winreg.KEY_READ)
    except FileNotFoundError:
        return result
    with registry as key:
        for name in environment(Path.home()):
            try:
                result[name] = winreg.QueryValueEx(key, name)[0]
            except FileNotFoundError:
                pass
    return result


def write_windows_environment(values):
    import winreg
    with winreg.CreateKey(winreg.HKEY_CURRENT_USER, 'Environment') as key:
        for name, value in values.items():
            if value is None:
                try:
                    winreg.DeleteValue(key, name)
                except FileNotFoundError:
                    pass
            else:
                winreg.SetValueEx(key, name, 0, winreg.REG_SZ, value)
    import ctypes
    from ctypes import wintypes
    broadcast = ctypes.windll.user32.SendMessageTimeoutW
    broadcast.argtypes = [wintypes.HWND, wintypes.UINT, wintypes.WPARAM, wintypes.LPCWSTR,
                          wintypes.UINT, wintypes.UINT, ctypes.POINTER(ctypes.c_size_t)]
    broadcast.restype = wintypes.LPARAM
    broadcast(0xffff, 0x001A, 0, 'Environment', 2, 3000, None)


def inspect(root):
    if root is None:
        return {'project': False, 'connection': False, 'environment': False, 'launcher': False}
    files = paths(root)
    checks = {}
    try:
        validate_project(files['project'].read_bytes())
        checks['project'] = True
    except (OSError, InstallError):
        checks['project'] = False
    try:
        config = connection(files['service'])
        ssl.create_default_context(cafile=str(files['ca']))
        checks['connection'] = all(config.get(key) for key in ['host', 'port', 'dbname', 'user']) \
            and config.get('sslmode') == 'verify-full' and config.get('sslrootcert') == str(files['ca']) \
            and 'password' not in config and files['password'].is_file() and files['profile'].is_file()
        if not WINDOWS:
            checks['connection'] = checks['connection'] and not (files['password'].stat().st_mode & 0o077)
    except (OSError, ValueError, ssl.SSLError, configparser.Error):
        checks['connection'] = False
    values = environment(root)
    checks['environment'] = all(user_environment().get(key) == value for key, value in values.items()) if WINDOWS \
        else environment_block(values) in read_text(Path.home() / '.profile')
    if checks['connection']:
        ini = read_text(files['profile'])
        checks['connection'] = 'connections\\Landnod\\service=landnod' in ini and 'connections\\Landnod\\sslmode=5' in ini
    checks['launcher'] = (root / ('Start-Landnod.ps1' if WINDOWS else 'start-landnod.sh')).is_file() \
        and files['startup'].is_file()
    return checks


def find_qgis(explicit=None):
    candidate = explicit or os.environ.get('LANDNOD_INSTALLER_QGIS')
    candidates = [candidate] if candidate else []
    if WINDOWS:
        for folder in [os.environ.get('OSGEO4W_ROOT'), r'C:\OSGeo4W', r'C:\OSGeo4W64']:
            if folder:
                candidates.extend(str(Path(folder) / 'bin' / name) for name in ['qgis.bat', 'qgis-ltr.bat'])
        for base in [os.environ.get('ProgramFiles', ''), os.environ.get('ProgramFiles(x86)', '')]:
            if base:
                candidates.extend(str(path) for path in sorted(Path(base).glob('QGIS*/bin/qgis*.bat'), reverse=True))
    elif shutil.which('qgis'):
        candidates.append(shutil.which('qgis'))
    for executable in candidates:
        if not executable or not Path(executable).is_file():
            continue
        if WINDOWS:
            # OSGeo4W batch launchers use START and do not reliably return --version.
            # Read the binary version without starting a GUI or touching any QGIS profile.
            binary = Path(executable)
            if binary.suffix.lower() == '.bat':
                binary = binary.with_name(binary.stem + '-bin.exe')
            if not binary.is_file():
                continue
            code = '(Get-Item -LiteralPath $env:LANDNOD_QGIS_BINARY).VersionInfo.ProductVersion'
            result = subprocess.run(['powershell.exe', '-NoProfile', '-NonInteractive', '-Command', code],
                                    env={**os.environ, 'LANDNOD_QGIS_BINARY': str(binary)},
                                    capture_output=True, timeout=25, text=True)
            valid = result.returncode == 0 and re.match(r'^4[.,]', result.stdout.strip())
        else:
            result = subprocess.run([executable, '--version'], capture_output=True, timeout=25,
                                    env={**os.environ, 'QT_QPA_PLATFORM': 'offscreen'}, text=True)
            valid = result.returncode == 0 and re.search(r'QGIS\s+4\.', result.stdout + result.stderr)
        if valid:
            return [str(Path(executable).absolute())]
    if not WINDOWS and shutil.which('flatpak'):
        result = subprocess.run(['flatpak', 'info', '--show-version', 'org.qgis.qgis'], capture_output=True, text=True)
        if result.returncode == 0 and result.stdout.strip().startswith('4.'):
            return ['flatpak', 'run', 'org.qgis.qgis']
    raise InstallError('QGIS 4 sa nenašiel. Nainštalujte QGIS 4 alebo použite --qgis cestu-k-qgis.')


def launcher_command(qgis, root, extra=None):
    extra = extra or []
    if qgis[:2] == ['flatpak', 'run']:
        if ':' in str(root):
            raise InstallError('Cesta inštalácie Flatpak QGIS nesmie obsahovať dvojbodku.')
        values = {**environment(root), 'PYQGIS_STARTUP': str(paths(root)['startup'])}
        return ['flatpak', 'run', '--filesystem=' + str(root),
                *('--env=' + name + '=' + value for name, value in values.items()), 'org.qgis.qgis', *extra]
    return [*qgis, *extra]


def test_database(qgis, stage, files, password):
    secret = stage / 'test.pgpass'
    secret.write_text(pgpass_entry(files['host'], files['port'], files['dbname'], files['user'], password) + '\n', encoding='utf-8')
    secret.chmod(0o600)
    service = stage / 'test.service'
    service.write_text(ini_section('', 'landnod', {**files, 'sslrootcert': str(stage / 'root.crt')}), encoding='utf-8')
    service.chmod(0o600)
    variables = {'PGSERVICEFILE': str(service), 'PGPASSFILE': str(secret), 'PGSSLROOTCERT': str(stage / 'root.crt'),
                 'PGOPTIONS': '-c default_transaction_read_only=on -c statement_timeout=5000', 'PGCONNECT_TIMEOUT': '8'}
    command = [shutil.which('psql')] if shutil.which('psql') else []
    if not command and WINDOWS:
        candidate = Path(qgis[0]).parent / 'psql.exe'
        if candidate.is_file():
            command = [str(candidate)]
    if not command and qgis[:2] == ['flatpak', 'run']:
        command = ['flatpak', 'run', '--filesystem=' + str(stage), '--command=psql',
                   *('--env=' + key + '=' + value for key, value in variables.items()), 'org.qgis.qgis']
    try:
        if not command or not password:
            print('DB autentifikácia sa overí pri otvorení QGIS (chýba psql alebo heslo nebolo zadané).')
            return False
        result = subprocess.run([*command, '-X', '--no-password', '--dbname=service=landnod', '-v', 'ON_ERROR_STOP=1',
                                 '-Atc', 'BEGIN READ ONLY; SELECT 1; ROLLBACK;'],
                                env={**{key: value for key, value in os.environ.items() if not key.startswith('PG')}, **variables},
                                capture_output=True, timeout=25, text=True)
        if result.returncode:
            raise InstallError('Test DB spojenia zlyhal. Overte server, CA, port a prihlasovacie údaje. Existujúca inštalácia sa nemení.')
        return True
    finally:
        secret.unlink(missing_ok=True)


def assert_qgis_closed():
    if WINDOWS:
        command = "@(Get-Process -Name 'qgis*' -ErrorAction SilentlyContinue).Count"
        result = subprocess.run(['powershell.exe', '-NoProfile', '-NonInteractive', '-Command', command],
                                capture_output=True, text=True, check=True)
        running = int(result.stdout.strip() or '0') > 0
    else:
        result = subprocess.run(['ps', '-u', str(os.getuid()), '-o', 'comm='], capture_output=True, text=True, check=True)
        running = any(re.fullmatch(r'qgis(?:-bin|-ltr)?', line.strip()) for line in result.stdout.splitlines())
    if running:
        raise InstallError('Pred obnovou projektu zatvorte QGIS, aby otvorená relácia neprepísala nový projekt.')


def powershell_literal(value):
    return "'" + str(value).replace("'", "''") + "'"


def windows_shortcut(root):
    with tempfile.TemporaryDirectory(prefix='landnod-shortcut-') as temporary:
        shortcut = Path(temporary) / 'Landnod QGIS.lnk'
        code = "$w=New-Object -ComObject WScript.Shell;" \
            "$s=$w.CreateShortcut($env:LANDNOD_SHORTCUT);" \
            "$s.TargetPath=Join-Path $env:SystemRoot 'System32\\WindowsPowerShell\\v1.0\\powershell.exe';" \
            "$s.Arguments='-NoProfile -ExecutionPolicy Bypass -File '+[char]34+" \
            "(Join-Path $env:LANDNOD_ROOT 'Start-Landnod.ps1')+[char]34;" \
            "$s.WorkingDirectory=$env:LANDNOD_ROOT;$s.Description='Landnod QGIS';$s.Save()"
        subprocess.run(['powershell.exe','-NoProfile','-NonInteractive','-Command',code],
                       env={**os.environ,'LANDNOD_SHORTCUT':str(shortcut),'LANDNOD_ROOT':str(root)},
                       capture_output=True,check=True)
        return shortcut.read_bytes()


def installation_files(root, qgis, release, project, config, ca, pass_text):
    files = paths(root)
    settings = {'connections\\Landnod\\' + key: value for key, value in {
        'service': 'landnod', 'host': '', 'database': '', 'username': '', 'password': '', 'authcfg': '',
        'saveUsername': 'false', 'savePassword': 'false', 'sslmode': '5'}.items()}
    profile = ini_section(read_text(files['profile']), 'PostgreSQL', settings, 'connections\\Landnod\\')
    variables = environment(root)
    startup = '# Landnod managed connection setup; contains no database password.\nimport os\n' \
        'from qgis.core import QgsSettings, QgsDataSourceUri\n' \
        + 'os.environ.update(' + repr(variables) + ')\n' \
        + 's = QgsSettings()\n' \
        + '\n'.join('s.setValue(' + repr('/PostgreSQL/' + key.replace('\\', '/')) + ', ' + repr(value) + ')'
                    for key, value in {**settings, 'connections\\Landnod\\sslmode': 5}.items()) + '\n' \
        + 's.setValue("plugin-repos/Landnod/url", ' + repr(CATALOGUE) + ')\n' \
        + 's.setValue("plugin-repos/Landnod/enabled", True)\ns.sync()\n'
    command = launcher_command(qgis, root, ['--profiles-path', str(root / '.local/qgis'), '--profile', 'landnod',
                                          '--project', str(files['project'])])
    result = {files['project']: (project, 0o644), files['service']: (ini_section('', 'landnod', config).encode(), 0o600),
              files['ca']: (ca, 0o600), files['password']: (pass_text.encode(), 0o600),
              files['profile']: (profile.encode(), 0o600), files['startup']: (startup.encode(), 0o600)}
    if WINDOWS:
        script = '$ErrorActionPreference="Stop"\n' + '\n'.join('$env:' + name + '=' + powershell_literal(value)
            for name, value in {**variables, 'PYQGIS_STARTUP': str(files['startup'])}.items())
        script += '\n& ' + ' '.join(map(powershell_literal, command)) + '\n'
        result[root / 'Start-Landnod.ps1'] = (b'\xef\xbb\xbf' + script.encode(), 0o600)
        shortcut = Path(os.environ['APPDATA']) / 'Microsoft/Windows/Start Menu/Programs/Landnod QGIS.lnk'
        result[shortcut] = (windows_shortcut(root), 0o600)
    else:
        script = '#!/bin/sh\nset -eu\n' + '\n'.join('export ' + name + '=' + shlex.quote(value)
            for name, value in {**variables, 'PYQGIS_STARTUP': str(files['startup'])}.items())
        script += '\nexec ' + shlex.join(command) + '\n'
        launcher = root / 'start-landnod.sh'
        result[launcher] = (script.encode(), 0o700)
        desktop_path = str(launcher).replace('\\', '\\\\').replace('"', '\\"').replace('`', '\\`').replace('$', '\\$').replace('%', '%%')
        desktop = '[Desktop Entry]\nType=Application\nName=Landnod QGIS\nExec="' + desktop_path \
            + '"\nIcon=qgis\nTerminal=false\nCategories=Education;Geography;\n'
        result[Path.home() / '.local/share/applications/landnod-qgis.desktop'] = (desktop.encode(), 0o644)
        profile_path = Path.home() / '.profile'
        result[profile_path] = (update_environment(read_text(profile_path), variables).encode(),
                                stat.S_IMODE(profile_path.stat().st_mode) if profile_path.exists() else 0o600)
    manifest = {'format': 1, 'root': str(root), 'release': release, 'qgis': qgis, 'environment': variables}
    result[files['manifest']] = (json.dumps(manifest, ensure_ascii=False, indent=2).encode(), 0o600)
    result[state_directory() / 'installation.json'] = (json.dumps({'format': 1, 'root': str(root)}).encode(), 0o600)
    return result


def commit_installation(root, contents, verify=None):
    stamp = datetime.now(timezone.utc).strftime('%Y%m%dT%H%M%S%fZ')
    backup = root / '.local/backups' / stamp
    secure_directory(backup)
    original = {}
    retained = {}
    for index, path in enumerate(contents):
        if path.is_symlink():
            raise InstallError('Inštalátor neprepíše symbolický odkaz: ' + str(path))
        if path.exists():
            original[path] = (path.read_bytes(), stat.S_IMODE(path.stat().st_mode))
            if path == paths(root)['project'] or path.parent == paths(root)['service'].parent:
                retained[path] = str(index) + '-' + path.name
                atomic_write(backup / retained[path], original[path][0])
        else:
            original[path] = None
    atomic_write(backup / 'manifest.json', json.dumps({str(path): {
        'backup': retained.get(path),
        'mode': original[path][1] if original[path] else None}
        for path in retained}, indent=2).encode())
    registry_before = user_environment() if WINDOWS else None
    written = []
    try:
        for path, (data, mode) in contents.items():
            atomic_write(path, data, mode)
            written.append(path)
        if WINDOWS:
            write_windows_environment(environment(root))
        if verify is not None and not verify():
            raise InstallError('Kontrola nastavenej inštalácie zlyhala; obnovujem predchádzajúce súbory.')
    except Exception:
        failed = False
        if registry_before is not None:
            try:
                write_windows_environment({name: registry_before.get(name) for name in environment(root)})
            except Exception:
                failed = True
        for path in reversed(written):
            try:
                before = original[path]
                if before is None:
                    path.unlink(missing_ok=True)
                else:
                    atomic_write(path, *before)
            except Exception:
                failed = True
        if failed:
            raise InstallError('Obnova súborov nebola úplná. Použite zálohu: ' + str(backup)) from None
        raise
    return backup


def prompt(label, default=''):
    value = input(label + (f' [{default}]' if default else '') + ': ').strip()
    return clean(value or default)


def main(argv=None):
    parser = argparse.ArgumentParser(description='Inštalácia alebo oprava najnovšieho projektu Landnod pre QGIS 4.')
    parser.add_argument('--directory', type=location)
    parser.add_argument('--qgis', help='Úplná cesta ku QGIS 4, ak ho automatické vyhľadávanie nenájde.')
    parser.add_argument('--configure', action='store_true', help='Znovu vyžiadať údaje DB pripojenia.')
    parser.add_argument('--check', action='store_true', help='Iba skontrolovať miestnu inštaláciu, bez siete a zmien.')
    args = parser.parse_args(argv)
    folder = state_directory()
    pointer = folder / 'installation.json'
    root = args.directory
    if root is None and pointer.is_file():
        try:
            saved = json.loads(pointer.read_text(encoding='utf-8'))
            if saved.get('format') == 1 and isinstance(saved.get('root'), str):
                root = location(saved['root'])
        except (ValueError, OSError):
            pass
    if root is None and user_environment().get('LANDNOD_QGIS_HOME'):
        root = location(user_environment()['LANDNOD_QGIS_HOME'])
    checks = inspect(root)
    for name, ready in checks.items():
        print({'project': 'Projekt', 'connection': 'Pripojenie a TLS', 'environment': 'Premenné prostredia',
               'launcher': 'Spúšťač'}[name] + ': ' + ('pripravené' if ready else 'chýba alebo potrebuje opravu'))
    if args.check:
        return 0 if all(checks.values()) else 1
    if not all(checks.values()) and args.directory is None:
        root = location(prompt('Kam nainštalovať/obnoviť projekt', str(root or Path.home() / 'Landnod-QGIS')))
    if root is None:
        raise InstallError('Vyberte cestu inštalácie.')
    if root.is_symlink() or root == Path(root.anchor) or root == Path.home():
        raise InstallError('Zvoľte samostatný nesymbolický priečinok projektu.')
    qgis = find_qgis(args.qgis)
    if paths(root)['project'].is_file():
        assert_qgis_closed()
    print('Vyhľadávam najnovšie stabilné vydanie QGIS projektu (nie pluginu)…')
    release, project = latest_project()
    print('Overený projekt: ' + release['tag'] + ' · SHA-256 ' + release['sha256'])
    with installation_lock(folder):
        secure_directory(root / '.local')
        secure_directory(root / '.local/postgresql')
        previous = paths(root)
        configure = args.configure or not inspect(root)['connection']
        with tempfile.TemporaryDirectory(prefix='staging-', dir=root / '.local') as temporary:
            stage = Path(temporary)
            try:
                config = connection(previous['service']) if previous['service'].is_file() else {}
            except configparser.Error:
                config = {}
            if configure:
                print('Zadajte vlastné údaje pripojenia od správcu.')
                host = prompt('DB server', config.get('host', ''))
                if not re.fullmatch(r'[A-Za-z0-9._:-]+', host) or host == 'SERVER_OD_SPRAVCU':
                    raise InstallError('Zadajte skutočnú adresu DB servera.')
                port = prompt('Port', config.get('port', '5432'))
                if not port.isdecimal() or not 1 <= int(port) <= 65535:
                    raise InstallError('Port musí byť 1 až 65535.')
                database = prompt('Databáza', config.get('dbname', 'landnod'))
                user = prompt('DB používateľ', config.get('user', ''))
                if not database or not user or user == 'VLASTNE_DB_MENO':
                    raise InstallError('Databáza a DB používateľ sú povinné.')
                password = getpass.getpass('DB heslo (Enter = vyžiada QGIS): ')
                if any(char in password for char in '\r\n\x00'):
                    raise InstallError('Heslo obsahuje nepodporovaný riadiaci znak.')
                save_password = bool(password) and prompt('Uložiť heslo miestne do súboru chráneného právami? a/N', 'n').lower() == 'a'
                ca_path = prompt('Vlastný CA súbor, alebo Enter pre Mozilla CA balík')
                ca = location(ca_path).read_bytes() if ca_path else fetch(CA_URL, 5 * 1024 * 1024)
                ssl.create_default_context(cadata=ca.decode('ascii'))
                config = {'host': host, 'port': port, 'dbname': database, 'user': user, 'sslmode': 'verify-full',
                          'sslrootcert': str(previous['ca']), 'connect_timeout': '8'}
                (stage / 'root.crt').write_bytes(ca)
                tested = test_database(qgis, stage, config, password)
                print('DB spojenie: ' + ('overené iba na čítanie' if tested else 'nastavené, sieťovo neoverené'))
                old_pass = Path(user_environment().get('PGPASSFILE') or
                                (str(Path(os.environ.get('APPDATA', str(Path.home()))) / 'postgresql/pgpass.conf')
                                 if WINDOWS else str(Path.home() / '.pgpass')))
                pass_text = merge_pgpass(read_text(previous['password']) or read_text(old_pass), config,
                                         password if save_password else None)
                password = None
            else:
                ca = previous['ca'].read_bytes()
                pass_text = read_text(previous['password'])
            contents = installation_files(root, qgis, release, project, config, ca, pass_text)
            # Preserve services from the previous explicit service file on first install.
            old_service = Path(user_environment().get('PGSERVICEFILE') or
                               (str(Path(os.environ.get('APPDATA', str(Path.home()))) / 'postgresql/pg_service.conf')
                                if WINDOWS else str(Path.home() / '.pg_service.conf')))
            service_text = read_text(previous['service']) or read_text(old_service)
            contents[previous['service']] = (ini_section(service_text, 'landnod', config).encode(), 0o600)
            backup = commit_installation(root, contents, lambda: all(inspect(root).values()))
    print('Nainštalované/obnovené: ' + str(previous['project']))
    print('Záloha predchádzajúcich súborov: ' + str(backup))
    print('Spustite ' + str(root / ('Start-Landnod.ps1' if WINDOWS else 'start-landnod.sh')))
    print('Použite nový spúšťač; ostatné QGIS profily zostávajú nezmenené. Globálne premenné sa prejavia po novom prihlásení.')
    print('Repozitár pluginov Landnod bude v profile pripravený; pluginy si nainštalujte v správcovi pluginov.')
    return 0


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except InstallError as error:
        print(str(error), file=sys.stderr)
        raise SystemExit(1)
    except (OSError, ValueError, configparser.Error, subprocess.SubprocessError, urllib.error.URLError):
        # Do not dump credentials, subprocess environments or tracebacks to a terminal/log.
        print('Inštalácia sa nedokončila. Overte vstupy, sieť, oprávnenia a prípadne spustite --configure.', file=sys.stderr)
        raise SystemExit(1)

'@
$exitCode = 1
try {
    $script = Join-Path $temporary 'install_landnod.py'
    [IO.File]::WriteAllText($script, $payload, (New-Object Text.UTF8Encoding($false)))
    & $python @prefix $script @forwardedArguments
    $exitCode = $LASTEXITCODE
} finally {
    Remove-Item -LiteralPath $temporary -Recurse -Force
}
exit $exitCode

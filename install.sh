#!/bin/sh
# SecurityRT Fleet Agent: download, verify and install on Linux/macOS.
set -eu
FLEET_INSTALL_PYTHON=${FLEET_PYTHON:-python3}
if ! command -v "$FLEET_INSTALL_PYTHON" >/dev/null 2>&1; then
    printf '%s\n' 'Python 3.9+ nao encontrado. Instale-o ou defina FLEET_PYTHON.' >&2
    exit 1
fi
exec "$FLEET_INSTALL_PYTHON" - "$@" <<'PY'
from __future__ import annotations
import argparse
import hashlib
import io
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tarfile
import tempfile
import urllib.request
from urllib.parse import urlsplit, unquote

REPOSITORY = 'securityrt/securityrt-fleet-agents-downloads'
ASSET = 'Fleet-Agent-Linux-macOS.tar.gz'
MAX_ARCHIVE = 64 * 1024 * 1024
FILES = {'fleet-agent.sh', 'fleet_agent.py', 'LEIA-ME.txt', 'SHA256.json'}


class HTTPSRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        if urlsplit(newurl).scheme != 'https':
            raise ValueError('Redirecionamento para URL nao HTTPS recusado')
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def request(url, limit, head=False):
    req = urllib.request.Request(url, headers={'User-Agent': 'SecurityRT-Fleet-Installer'}, method='HEAD' if head else 'GET')
    with urllib.request.build_opener(HTTPSRedirect()).open(req, timeout=30) as response:
        data = b'' if head else response.read(limit + 1)
        if len(data) > limit:
            raise ValueError('Download excedeu o tamanho permitido')
        return response.geturl(), data


def release_version(version):
    if version == 'latest':
        target, _ = request('https://github.com/' + REPOSITORY + '/releases/latest', 0, head=True)
        parsed = urlsplit(target)
        prefix = '/' + REPOSITORY + '/releases/tag/'
        if parsed.scheme != 'https' or parsed.hostname != 'github.com' or not parsed.path.startswith(prefix):
            raise ValueError('Destino inesperado ao resolver a Release')
        version = unquote(parsed.path[len(prefix):])
    if not re.fullmatch(r'v\d+\.\d+\.\d+', version):
        raise ValueError('Use --release-version vMAJOR.MINOR.PATCH ou latest')
    return version


def expected_hash(manifest):
    found = []
    for line in manifest.decode('ascii').splitlines():
        match = re.fullmatch(r'([0-9a-fA-F]{64})\s+\*?([^/\\\s]+)', line.strip())
        if match and match.group(2) == ASSET:
            found.append(match.group(1).lower())
    if len(found) != 1:
        raise ValueError('SHA-256 do pacote ausente ou duplicado no manifesto')
    return found[0]


def extract_archive(data, target):
    prefix = 'Fleet-Agent-Unix/'
    with tarfile.open(fileobj=io.BytesIO(data), mode='r:gz') as archive:
        members = archive.getmembers()
        if len(members) != len(FILES) or {m.name for m in members} != {prefix + n for n in FILES}:
            raise ValueError('Conteudo inesperado no pacote')
        if not all(m.isfile() and m.size <= MAX_ARCHIVE for m in members):
            raise ValueError('Pacote contem links ou entradas invalidas')
        for member in members:
            name = member.name[len(prefix):]
            destination = target / name
            destination.write_bytes(archive.extractfile(member).read())
            destination.chmod(0o755 if name.endswith('.sh') else 0o600)
    hashes = json.loads((target / 'SHA256.json').read_text(encoding='utf-8'))
    if set(hashes) != FILES - {'SHA256.json'}:
        raise ValueError('Manifesto interno invalido')
    for name, expected in hashes.items():
        if hashlib.sha256((target / name).read_bytes()).hexdigest() != expected:
            raise ValueError('Checksum interno incorreto: ' + name)


def main(argv=None):
    if sys.version_info < (3, 9):
        raise ValueError('Python 3.9+ exigido')
    if sys.platform not in ('linux', 'darwin'):
        raise ValueError('Este instalador se destina ao Linux e macOS')
    parser = argparse.ArgumentParser(add_help=False, allow_abbrev=False)
    parser.add_argument('--release-version', default='latest')
    known, forwarded = parser.parse_known_args(argv)
    if '--help' in forwarded or '-h' in forwarded:
        print('Uso: sh install.sh [--release-version latest|v0.1.1] --token TOKEN [--hub-url URL] [opcoes do agente]')
        print('Tambem aceita SECURITYRT_AGENT_TOKEN. Requer Python 3.9+. Execute sem sudo.')
        return 0
    if os.geteuid() == 0:
        raise ValueError('Execute como usuario normal, sem sudo; a instalacao e por usuario')
    version = release_version(known.release_version)
    base = 'https://github.com/' + REPOSITORY + '/releases/download/' + version + '/'
    _, manifest = request(base + 'SHA256SUMS.txt', 65536)
    expected = expected_hash(manifest)
    _, data = request(base + ASSET, MAX_ARCHIVE)
    if hashlib.sha256(data).hexdigest() != expected:
        raise ValueError('SHA-256 do pacote nao coincide; instalacao cancelada')
    print('Release %s: pacote verificado.' % version, flush=True)
    with tempfile.TemporaryDirectory(prefix='securityrt-install-') as temp:
        folder = Path(temp)
        extract_archive(data, folder)
        # Do not include command arguments/token in exception messages.
        result = subprocess.run([sys.executable, str(folder / 'fleet_agent.py'), 'install', *forwarded])
        return result.returncode


if __name__ == '__main__':
    try:
        raise SystemExit(main())
    except (OSError, ValueError, tarfile.TarError) as exc:
        print('Instalacao interrompida: ' + str(exc), file=sys.stderr)
        raise SystemExit(1)
PY

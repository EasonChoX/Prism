"""Apply a verified operator-supplied service origin to the staged app before signing."""
import plistlib, re, sys
from pathlib import Path

def configure(path, origin):
    if not re.fullmatch(r'https://(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,63}/?', origin):
        raise ValueError("PRISM_SERVICE_URL requires an HTTPS origin without port, credentials, or path")
    data = plistlib.loads(path.read_bytes())
    if data.get('CFBundleIdentifier') != 'space.thecgilab.Prism12':
        raise ValueError("Unexpected app identifier")
    data['PrismLoginURL'] = data['PrismCloudURL'] = origin.rstrip('/')
    path.write_bytes(plistlib.dumps(data,sort_keys=False))

if __name__ == '__main__':
    configure(Path(sys.argv[1]),sys.argv[2])

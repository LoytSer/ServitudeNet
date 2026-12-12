# Dump ASCII strings from a PEX file (string-table style), one per line.
# Usage: python -I pex_strdump.py <file.pex>
import sys, re

def main(path):
    with open(path, 'rb') as f:
        data = f.read()
    # ASCII printable runs, length >= 3 (covers string table + identifiers)
    for m in re.finditer(rb'[\x20-\x7e]{3,}', data):
        print(m.group().decode('ascii'))

if __name__ == '__main__':
    main(sys.argv[1])

import re, io, sys, glob, os

sys.stdout = io.TextIOWrapper(sys.stdout.buffer, encoding='utf-8')

lib = r'C:\Users\Yemen\Downloads\reevpoints.tr\reevpoints.tr\reevpoints.tr\lib'
keys = set()

# capture t( / translate( followed by one or more adjacent '...' literals
callpat = re.compile(r"(?:context\.t|LocaleService\.translate|\.t)\(\s*((?:'(?:[^'\\]|\\.)*'\s*)+)")
litpat = re.compile(r"'(?:[^'\\]|\\.)*'")

def unescape_dart(s):
    # s is a dart single-quoted literal content (without quotes)
    out = []
    i = 0
    while i < len(s):
        c = s[i]
        if c == '\\' and i + 1 < len(s):
            n = s[i + 1]
            if n == 'n':
                out.append('\n'); i += 2; continue
            if n == 't':
                out.append('\t'); i += 2; continue
            if n == 'r':
                out.append('\r'); i += 2; continue
            if n == 'u' and i + 5 < len(s):
                try:
                    out.append(chr(int(s[i + 2:i + 6], 16))); i += 6; continue
                except ValueError:
                    pass
            out.append(n); i += 2; continue
        out.append(c); i += 1
    return ''.join(out)

for f in glob.glob(os.path.join(lib, '**', '*.dart'), recursive=True):
    if 'app_strings' in f:
        continue
    src = open(f, encoding='utf-8').read()
    for m in callpat.finditer(src):
        lits = litpat.findall(m.group(1))
        key = ''.join(unescape_dart(l[1:-1]) for l in lits)
        keys.add(key)

dict_src = open(os.path.join(lib, 'l10n', 'app_strings.dart'), encoding='utf-8').read()

# dict keys may also be adjacent literals: capture map entries 'k': or 'k1' 'k2':
# simpler: find all string literals that are immediately followed by ':'
keypat = re.compile(r"((?:'(?:[^'\\]|\\.)*'\s*)+):", )
dict_keys = set()
for m in keypat.finditer(dict_src):
    lits = litpat.findall(m.group(1))
    key = ''.join(unescape_dart(l[1:-1]) for l in lits)
    dict_keys.add(key)

missing = sorted(k for k in keys if k not in dict_keys)
print('TOTAL USED KEYS:', len(keys))
print('DICT KEYS:', len(dict_keys))
print('MISSING KEYS:', len(missing))
for k in missing:
    print('---')
    print(repr(k))

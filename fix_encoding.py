import os, glob

base = r'd:\Meena-AI\RBNET\readybro'
dart_files = glob.glob(os.path.join(base, '**', '*.dart'), recursive=True)

# Common mojibake patterns (double-encoded UTF-8)
replacements = {
    '\u00e2\u201a\u00b9': '\u20b9',    # rupee
    '\u00e2\u20ac\u00a2': '\u2022',    # bullet
    '\u00e2\u20ac\u201c': '\u2013',    # en dash
    '\u00e2\u20ac\u201d': '\u2014',    # em dash
    '\u00e2\u20ac\u2122': '\u2019',    # right single quote
    '\u00e2\u20ac\u0153': '\u201c',    # left double quote
    '\u00c3\u2014': '\u00d7',          # multiplication
}

total_fixed = 0
for fp in dart_files:
    if '.dart_tool' in fp or os.sep + 'build' + os.sep in fp:
        continue
    try:
        with open(fp, 'r', encoding='utf-8') as fh:
            content = fh.read()
    except:
        continue
    changed = False
    for old, new in replacements.items():
        if old in content:
            count = content.count(old)
            content = content.replace(old, new)
            rel = os.path.relpath(fp, base)
            print(f'{rel}: {count}x {repr(new)}')
            changed = True
            total_fixed += count
    if changed:
        with open(fp, 'w', encoding='utf-8', newline='') as fh:
            fh.write(content)

print(f'\nTotal: {total_fixed} replacements')

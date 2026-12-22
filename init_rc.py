#!/usr/bin/env python3
#
# SPDX-FileCopyrightText: The LineageOS Project
# SPDX-License-Identifier: Apache-2.0
#
"""Remove services from an Android init script.

Used by extract-files.py for stock scripts, and by hand for rootdir/:
    ./init_rc.py rootdir/etc/init.qcom.rc <service>...
"""

import sys

SECTIONS = ('service', 'on', 'import')


def remove_services(lines, names):
    sections = [[]]
    for line in lines:
        words = line.split()
        if words and words[0] in SECTIONS:
            sections.append([])
        sections[-1].append(line)

    out = []
    for section in sections:
        words = section[0].split() if section else []
        kind = words[0] if words and words[0] in SECTIONS else None
        if kind == 'service' and words[1] in names:
            # Comments at the end belong to whatever follows.
            tail = []
            for line in reversed(section[1:]):
                if line.strip() and not line.startswith('#'):
                    break
                tail.insert(0, line)
            out += tail
            continue
        kept = [
            line
            for line in section
            if not (
                len(line.split()) == 2
                and line.split()[0] in ('start', 'stop', 'restart', 'enable', 'exec_start')
                and line.split()[1] in names
            )
        ]
        removed = len(kept) != len(section)
        has_command = any(
            line.strip() and not line.strip().startswith('#') for line in kept[1:]
        )
        if kind == 'on' and removed and not has_command:
            kept = kept[1:]
        out += kept

    return '\n'.join(out)


if __name__ == '__main__':
    path, names = sys.argv[1], sys.argv[2:]
    with open(path, encoding='utf-8') as f:
        data = f.read()
    with open(path, 'w', encoding='utf-8') as f:
        f.write(remove_services(data.split('\n'), names))

#!/usr/bin/env python3
"""Check that two result directories hold the same files, with equal numbers in the text files.

Usage: compare_dirs.py DIR_A DIR_B [--rtol 1e-6]

PDF and PNG files are skipped (they contain the creation date), the other files must exist in
both directories and be numerically equal text files.
"""
import argparse
import pathlib
import sys

import numpy as np

SKIP = {'.pdf', '.png'}


def files(root):
    return {p.relative_to(root) for p in root.rglob('*') if p.is_file() and p.suffix not in SKIP}


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('a', type=pathlib.Path)
    parser.add_argument('b', type=pathlib.Path)
    parser.add_argument('--rtol', type=float, default=1e-6)
    args = parser.parse_args()

    fa, fb = files(args.a), files(args.b)
    errors = [f"only in {args.a}: {f}" for f in sorted(fa - fb)]
    errors += [f"only in {args.b}: {f}" for f in sorted(fb - fa)]
    for f in sorted(fa & fb):
        try:
            x = np.loadtxt(args.a / f, ndmin=1)
            y = np.loadtxt(args.b / f, ndmin=1)
        except ValueError:
            if (args.a / f).read_bytes() != (args.b / f).read_bytes():
                errors.append(f"differs: {f}")
            continue
        if x.shape != y.shape or not np.allclose(x, y, rtol=args.rtol, atol=0):
            errors.append(f"differs: {f}")
    if not fa:
        errors.append(f"no files in {args.a}")
    print(f"compared {len(fa & fb)} files")
    if errors:
        print('\n'.join(errors[:50]))
        sys.exit(1)


if __name__ == '__main__':
    main()

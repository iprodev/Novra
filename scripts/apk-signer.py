#!/usr/bin/env python3
# SPDX-License-Identifier: AGPL-3.0-or-later
"""Prints who signed an APK: the SHA-256 of each signer's certificate, as
the APK itself records it, one to a line.

    scripts/apk-signer.py Novra-arm64-v8a.apk

It reads the APK Signing Block (signature schemes v2, v3 and v3.1), which
sits before the ZIP central directory. It does not check the signature:
apksigner does that. It is here so that a build can compare the signer
with the key it meant to sign with, without depending on how a tool words
what it prints.
"""
import hashlib
import struct
import sys

MAGIC = b"APK Sig Block 42"
SCHEMES = {0x7109871A: "v2", 0xF05368C0: "v3", 0x1B93AD61: "v3.1"}


def fail(why):
    sys.exit(f"{sys.argv[1]}: {why}")


def prefixed(data, at):
    """The length-prefixed field at an offset, and the offset after it."""
    if at + 4 > len(data):
        fail("a field runs past the end of its block")
    (size,) = struct.unpack_from("<I", data, at)
    if at + 4 + size > len(data):
        fail("a field runs past the end of its block")
    return data[at + 4 : at + 4 + size], at + 4 + size


def sequence(data):
    """The length-prefixed fields a block is made of."""
    at = 0
    while at < len(data):
        field, at = prefixed(data, at)
        yield field


def certificates(scheme):
    """The first certificate of each signer of a scheme's block."""
    signers, _ = prefixed(scheme, 0)
    for signer in sequence(signers):
        signed, _ = prefixed(signer, 0)
        _digests, at = prefixed(signed, 0)
        chain, _ = prefixed(signed, at)
        for certificate in sequence(chain):
            yield certificate
            break


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    with open(sys.argv[1], "rb") as f:
        apk = f.read()
    # The end of the central directory: found from the back, since a
    # comment may follow it.
    end = apk.rfind(b"PK\x05\x06")
    if end < 0 or end + 22 > len(apk):
        fail("not a ZIP file")
    (directory,) = struct.unpack_from("<I", apk, end + 16)
    if directory < 32 or apk[directory - 16 : directory] != MAGIC:
        fail("no APK Signing Block: not signed with scheme v2 or later")
    (size,) = struct.unpack_from("<Q", apk, directory - 24)
    start = directory - size - 8
    if start < 0 or struct.unpack_from("<Q", apk, start)[0] != size:
        fail("the APK Signing Block's two sizes differ")
    pairs = apk[start + 8 : directory - 24]

    found = []
    at = 0
    while at + 12 <= len(pairs):
        length, ident = struct.unpack_from("<QI", pairs, at)
        value = pairs[at + 12 : at + 8 + length]
        at += 8 + length
        if ident in SCHEMES:
            for certificate in certificates(value):
                digest = hashlib.sha256(certificate).hexdigest()
                if digest not in found:
                    found.append(digest)
    if not found:
        fail("the APK Signing Block names no signer")
    print("\n".join(found))


if __name__ == "__main__":
    main()

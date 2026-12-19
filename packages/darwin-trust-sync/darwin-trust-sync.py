#!/usr/bin/env python3
"""Reconcile a dedicated macOS keychain's trusted certificates to match a
desired set, removing stale entries (and tearing the keychain down entirely
once no certificates are desired).

Registers the keychain into both the system domain's search list (for
processes without a login session) and the console user's domain search
list (for GUI apps/CLI tools running in their session, e.g. browsers) -
since this runs as root during darwin-rebuild switch, the latter requires
running `security` as that user rather than root.

This covers consumers that evaluate trust via the Keychain (e.g. Firefox-
family browsers' enterprise-roots import). It does not cover consumers that
read a static CA bundle file instead (e.g. Apple's own curl, which reads
/etc/ssl/cert.pem) - that's handled separately, declaratively, in
modules/trust/default.nix.

Usage: darwin-trust-sync <keychain> <user> [cert...]
"""
import logging
import os
import re
import subprocess
import sys

logging.basicConfig(
    level=logging.INFO, format="[darwin-trust-sync] %(message)s", stream=sys.stderr
)
log = logging.getLogger()

SHA1_HASH_RE = re.compile(r"^SHA-1 hash:\s*([0-9A-Fa-f]+)$", re.MULTILINE)
FINGERPRINT_RE = re.compile(r"Fingerprint=([0-9A-Fa-f:]+)")


def run(cmd, check=True):
    return subprocess.run(cmd, capture_output=True, text=True, check=check)


def run_as(user, cmd):
    if user is None:
        return run(cmd)
    uid = run(["id", "-u", user]).stdout.strip()
    return run(["launchctl", "asuser", uid, "sudo", "-u", user, "--set-home", *cmd])


def fingerprint(cert):
    output = run(["openssl", "x509", "-in", cert, "-noout", "-fingerprint", "-sha1"]).stdout
    return FINGERPRINT_RE.search(output).group(1).replace(":", "")


def search_list(domain, user=None):
    output = run_as(user, ["security", "list-keychains", "-d", domain]).stdout
    return [line.strip().strip('"') for line in output.splitlines() if line.strip()]


def add_to_search_list(keychain, domain, user=None):
    current = search_list(domain, user=user)
    if keychain in current:
        return
    log.info("adding %s to the %s keychain search list", keychain, domain)
    run_as(user, ["security", "list-keychains", "-d", domain, "-s", *current, keychain])


def remove_from_search_list(keychain, domain, user=None):
    current = search_list(domain, user=user)
    if keychain not in current:
        return
    run_as(
        user,
        [
            "security",
            "list-keychains",
            "-d",
            domain,
            "-s",
            *[entry for entry in current if entry != keychain],
        ],
    )


def installed_hashes(keychain):
    result = run(["security", "find-certificate", "-a", "-Z", keychain], check=False)
    return set(SHA1_HASH_RE.findall(result.stdout))


def teardown(keychain, user):
    if not os.path.exists(keychain):
        return
    log.info("no certificates desired; removing keychain %s", keychain)
    remove_from_search_list(keychain, "system")
    remove_from_search_list(keychain, "user", user=user)
    run(["security", "delete-keychain", keychain])


def ensure_keychain(keychain):
    if os.path.exists(keychain):
        return
    log.info("creating keychain %s", keychain)
    run(["security", "create-keychain", "-p", "", keychain])
    run(["security", "set-keychain-settings", keychain])


def sync(keychain, certificates):
    desired = {fingerprint(cert): cert for cert in certificates}
    installed = installed_hashes(keychain)

    for hash_ in installed - desired.keys():
        log.info("removing stale certificate %s from %s", hash_, keychain)
        run(["security", "delete-certificate", "-Z", hash_, keychain])

    for hash_, cert in desired.items():
        if hash_ in installed:
            continue
        log.info("trusting %s in %s", cert, keychain)
        run(["security", "add-trusted-cert", "-d", "-r", "trustRoot", "-k", keychain, cert])


def main():
    if len(sys.argv) < 3:
        print("usage: darwin-trust-sync <keychain> <user> [cert...]", file=sys.stderr)
        sys.exit(1)

    keychain, user, certificates = sys.argv[1], sys.argv[2], sys.argv[3:]

    if not certificates:
        teardown(keychain, user)
        return

    ensure_keychain(keychain)
    add_to_search_list(keychain, "system")
    add_to_search_list(keychain, "user", user=user)
    sync(keychain, certificates)


if __name__ == "__main__":
    main()

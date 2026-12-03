#!/usr/bin/env bash
# Build the custom Fedora 45 installer ISO for this machine.
#
# Usage:
#   ./build-iso.sh --check     validate prerequisites + kickstart, no build
#   ./build-iso.sh             build out/f45-mbp-niri.iso
#
# Requirements: lorax (provides mkksiso), pykickstart (ksvalidator), curl.
# The ISO keeps the stock Everything-ISO boot structure, which is what keeps
# it Ventoy-compatible — see README.md for the Secure Boot / label caveats.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
KS="$SCRIPT_DIR/ks.cfg"
OUT_DIR="$(dirname "$SCRIPT_DIR")/out"
OUT_ISO="$OUT_DIR/f45-mbp-niri.iso"
ISO_URL="https://download.fedoraproject.org/pub/fedora/linux/releases/45/Everything/x86_64/iso/Fedora-Everything-netinst-x86_64-45-1.6.iso"
ISO_SEARCH=(/var/lib/libvirt/images/Fedora-Everything-netinst-x86_64-45*.iso \
            "$SCRIPT_DIR"/Fedora-Everything-netinst-x86_64-45*.iso \
            "$OUT_DIR"/Fedora-Everything-netinst-x86_64-45*.iso \
            ./Fedora-Everything-netinst-x86_64-45*.iso)

die() { echo "build-iso: ERROR: $*" >&2; exit 1; }
info() { echo "build-iso: $*"; }

# Find a local Everything ISO; download into out/ if none exists.
find_iso() {
    for pattern in "${ISO_SEARCH[@]}"; do
        # shellcheck disable=SC2086  # glob must expand, no match -> skip
        for f in $pattern; do
            [ -f "$f" ] && { echo "$f"; return 0; }
        done
    done
    echo ""
}

download_iso() {
    local dest="$OUT_DIR/$(basename "$ISO_URL")"
    info "Downloading Fedora 45 Everything ISO (~700 MB) ..."
    mkdir -p "$OUT_DIR"
    curl -fL --retry 3 -o "$dest" "$ISO_URL" || die "download failed from $ISO_URL"
    echo "$dest"
}

check() {
    for bin in mkksiso ksvalidator curl; do
        command -v "$bin" >/dev/null || die "missing dependency: $bin (dnf install lorax pykickstart)"
    done

    [ -f "$KS" ] || die "kickstart not found: $KS"
    ksvalidator "$KS" || die "kickstart failed validation"

    # Refuse to build until every TODO placeholder is resolved.
    # Comment-only TODOs (the header notes) are allowed; real ones are not.
    local unresolved
    unresolved="$(grep -n "TODO" "$KS" | grep -vE "^[0-9]+:[[:space:]]*#" || true)"
    # The disk-wipe decision is documented in a comment; force it to be made.
    grep -q "confirm target disk" "$KS" && \
        unresolved+="${unresolved:+$'\n'}?: clearpart/autopart policy not confirmed (see the 'confirm target disk' comment)"
    if [ -n "$unresolved" ]; then
        echo "build-iso: unresolved TODOs in ks.cfg:" >&2
        echo "$unresolved" >&2
        die "resolve the TODO placeholders in ks.cfg before building"
    fi
    info "check passed: deps present, ks.cfg valid, no unresolved TODOs"
}

main() {
    case "${1:-build}" in
        --check) check ;;
        build|"")
            check
            ISO="$(find_iso)"
            [ -z "$ISO" ] && ISO="$(download_iso)"
            info "source ISO: $ISO"
            mkdir -p "$OUT_DIR"
            # --add places ks.cfg on the ISO and rewrites boot entries to
            # point at it (inst.ks), preserving the stock boot structure.
            sudo mkksiso --add "$KS" "$ISO" "$OUT_ISO" \
                || die "mkksiso failed"
            info "built: $OUT_ISO"
            info "volume label (unchanged, do not relabel): $(blkid -s LABEL -o value "$OUT_ISO")"
            info "copy to a Ventoy stick; Secure Boot must be off or keys enrolled (see README.md)"
            ;;
        *) die "usage: $0 [--check]" ;;
    esac
}

main "$@"

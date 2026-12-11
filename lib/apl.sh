# shellcheck shell=bash
# AffinityPluginLoader + WineFix (https://github.com/noahc3/AffinityPluginLoader).
# Installed next to Affinity.exe after every Affinity install, since an MSI
# upgrade may replace files in the same directory. Affinity is then started
# through AffinityHook.exe so the WineFix patches are applied at runtime.

apl_install() {
    local archive="$CACHE_DIR/$APL_ASSET-$APL_VERSION"
    local url="https://github.com/noahc3/AffinityPluginLoader/releases/download/$APL_VERSION/$APL_ASSET"

    if [[ ! -f "$archive" ]] || ! sha256sum --status -c <<<"$APL_SHA256  $archive"; then
        log "downloading AffinityPluginLoader $APL_VERSION..."
        curl -fsSL --retry 3 -o "$archive.part" "$url" || die "failed to download $url"
        sha256sum --status -c <<<"$APL_SHA256  $archive.part" || {
            rm -f "$archive.part"
            die "checksum mismatch for $APL_ASSET $APL_VERSION"
        }
        mv "$archive.part" "$archive"
    fi
    # Archives of other (older) APL versions.
    local f
    for f in "$CACHE_DIR/$APL_ASSET"-*; do
        [[ -f "$f" && "$f" != "$archive" ]] && rm -f "$f"
    done

    # The archive only contains APL binaries and apl/plugins; the user's apl/config is left alone.
    tar -xJf "$archive" -C "$AFFINITY_DIR" --no-same-owner || die "failed to unpack $archive"
    [[ -f "$AFFINITY_DIR/AffinityHook.exe" ]] || die "AffinityHook.exe missing after unpacking APL"
    # WineFix bundles its own d2d1.dll (built against an older Wine; see
    # wine/patches/SOURCE.md) to apply its Widen()/bezier fixes without a custom
    # Wine build. Our own Wine already carries those fixes plus 9001-9004, so
    # drop WineFix's copy: left in place it shadows ours (both are native-type
    # PE DLLs, and Wine's DllOverrides "native,builtin" picks whichever one a
    # directory search finds first, which is the application directory), and
    # Affinity freezes at high canvas zoom again (close to its own symptom:
    # AffinityPluginLoader #58, AffinityOnLinux #134).
    rm -f "$AFFINITY_DIR/d2d1.dll"
    state_set APL_VERSION "$APL_VERSION"
    log "AffinityPluginLoader $APL_VERSION with WineFix installed"
}

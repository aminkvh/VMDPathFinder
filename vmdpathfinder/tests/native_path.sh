# Sourced, not run. Paths handed to a NATIVE Windows program (vmd.exe, a
# MinGW .exe) inside generated script text: MSYS converts argv and env values
# for a native child, but not text written into a file, so /tmp/x or /c/...
# pasted into a .tcl is unreadable there. No cygpath (Linux, macOS) = unchanged.
native_path() {
    if command -v cygpath >/dev/null 2>&1; then cygpath -m -- "$1"; else printf '%s\n' "$1"; fi
}
# An engine named without its suffix: Windows builds are NAME.exe.
native_exe() {
    if [ -f "$1.exe" ]; then printf '%s\n' "$1.exe"; else printf '%s\n' "$1"; fi
}

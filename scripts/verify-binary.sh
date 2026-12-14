#!/bin/sh
# What an aarch64 binary built with the xylem SDK asks of the device: its
# loader, the newest glibc and libstdc++ symbol versions it uses, and each
# NEEDED library with whether the SDK's sysroot has it. Fails if the loader
# isn't xylem's or a NEEDED library isn't in the sysroot.
set -eu

bin=${1:?usage: verify-binary.sh <elf>}
readelf=${READELF:-aarch64-buildroot-linux-gnu-readelf}
sysroot=${SYSROOT:?SYSROOT unset}
status=0

interp=$("$readelf" -l "$bin" | sed -n 's/.*Requesting program interpreter: \(.*\)]/\1/p')
echo "$bin"
echo "  interpreter: ${interp:-none (static)}"
if [ -n "$interp" ] && [ "$interp" != /lib/ld-linux-aarch64.so.1 ]; then
	echo "  unexpected interpreter" >&2
	status=1
fi

newest() {
	"$readelf" -V --wide "$bin" | grep -o "$1_[0-9.]*" | sed "s/$1_//" | sort -t. -k1,1n -k2,2n -k3,3n -u | tail -n 1
}
echo "  newest GLIBC_: $(newest GLIBC)"
cxx=$(newest GLIBCXX)
[ -z "$cxx" ] || echo "  newest GLIBCXX_: $cxx"

for lib in $("$readelf" -d "$bin" | sed -n 's/.*(NEEDED).*\[\(.*\)\]/\1/p'); do
	if [ -e "$sysroot/lib/$lib" ] || [ -e "$sysroot/usr/lib/$lib" ]; then
		echo "  needs $lib"
	else
		echo "  needs $lib: NOT IN THE SYSROOT" >&2
		status=1
	fi
done

# Guard against symbols exported by Mesa 26 in the SDK that are absent from
# the on-device Mali blob + JeffyCN hook (/usr/lib/mali/libmali.so.1 and
# libmali-hook.so.1). Verified against 10.60.0.1 .dynsym: libgbm.so.1 (38/38,
# including gbm_bo_create_with_modifiers2 and gbm_surface_create_with_modifiers2)
# and libGLESv2.so.2 (358/358) match; only these Mesa-GL-interop symbols in
# Mesa's libEGL.so.1 are absent on the device.
mesa_only_syms='MesaGLInteropEGLExportObject|MesaGLInteropEGLFlushObjects|MesaGLInteropEGLQueryDeviceInfo'
bad_syms=$("$readelf" --dyn-syms -W "$bin" | awk -v re="^($mesa_only_syms)$" '
	$7 == "UND" {
		sym = $8
		sub(/@.*/, "", sym)
		if (sym ~ re) print sym
	}
' | sort -u)
if [ -n "$bad_syms" ]; then
	for sym in $bad_syms; do
		echo "  references Mesa-only symbol $sym: ABSENT ON DEVICE" >&2
	done
	status=1
fi
exit "$status"

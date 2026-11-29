Building serialgateway with a current toolchain (musl, GCC 15)
==============================================================

The Makefile expects Realtek's old rsdk toolchain. If you build with jnilo1's
Lexra toolchain instead (crosstool-NG 1.28.0, GCC 15.2, musl 1.2.6,
https://github.com/jnilo1/rtl8196e-gateway), the static binary dies at startup
with `Illegal instruction` on the stock Tuya firmware: its Linux 3.10 kernel
does not emulate the MIPS `rdhwr` instruction that musl uses to read the thread
pointer. (`ll`/`sc` are emulated, so those are fine.)

The fix is to rebuild musl so the thread pointer lives in a plain variable set
by `__set_thread_area`. That is fine for serialgateway, which is single-threaded.

Files:
- `Dockerfile`: the Lexra toolchain only (build context = jnilo1's `1-Build-Environment` dir).
- `musl-no-rdhwr.patch`: first half of the musl change.
- `build.sh`: runs inside that container. Unpacks musl 1.2.6, applies jnilo1's
  musl patches plus `musl-no-rdhwr.patch`, rewrites `__get_tp()`, builds musl,
  then links serialgateway against it. Mount a dir at `/w` holding
  `musl-1.2.6.tar.gz`, `musl-no-rdhwr.patch`, the gateway sources in `sg/`, and an empty `out/`.

The script prints the number of `rdhwr` instructions left in the binary and fails unless it is 0.
`VERSION` in the environment sets the version string baked into the binary.

The GitHub Actions workflow `.github/workflows/serialgateway.yml` runs this
recipe on every push and pull request, and attaches the binary to the release
when a `Release-*` tag is pushed.

Tested on a Lidl Silvercrest gateway (stock Tuya Linux 3.10.90) running
`serialgateway -b 460800` with an EmberZNet 7.5.2 NCP.

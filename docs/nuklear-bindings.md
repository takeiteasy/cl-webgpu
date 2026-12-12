# cl-webgpu/nuklear-ffi — Nuklear Bindings

`cl-webgpu/nuklear-ffi` is the raw binding layer for the
[Nuklear](https://github.com/Immediate-Mode-UI/Nuklear) immediate-mode GUI
library: generated CFFI bindings (with an ECL path), plus a small wrapper of
lifecycle macros. The wgpu renderer lives in
[`cl-webgpu/nuklear`](nuklear.md).

## Package

The Lisp package is `nuklear` (nickname `nk`); the ASDF system is
`cl-webgpu/nuklear-ffi`. Raw functions keep their `nk-` prefix:

```lisp
(nuklear:nk-begin ctx "Panel" rect 0)
```

CFFI `defcfun`/`defcstruct` declarations are generated from the vendored
header, so struct type specifiers use the binding package directly
(`'(:struct nuklear::nk-rect)`).

## Native library

The header at `deps/nuklear/nuklear.h` (upstream v4.13.3) is compiled into a
small shared library that provides struct-by-value shims:

```sh
make nuklear            # from the repo root
```

This writes `bindings/nuklear/libnuklear.dylib` (or `.so` on Linux).
`library.lisp` adds that directory to `cffi:*foreign-library-directories*` at
load time, so `(ql:quickload :cl-webgpu/nuklear-ffi)` finds the library without
extra configuration.

## Wrapper macros

`bindings/nuklear/wrapper.lisp` provides scoped helpers over the raw API:

| Macro | Purpose |
|---|---|
| `with-context ((ctx atlas &key font-size) &body)` | Bakes the default font atlas, initialises a heap-allocated `nk_context`, and frees both on exit. Inside the body `*atlas-pixels*`, `*atlas-width*` and `*atlas-height*` hold the baked RGBA image. |
| `with-panel ((ctx x y w h title &key flags) &body)` | Begins a panel and runs the body only when `nk-begin` succeeds, always calling `nk-end`. |
| `with-nk-buffer ((buffer) &body)` | Default-initialised `nk_buffer`, freed on exit. |
| `with-color ((color r g b a) &body)` | Stack-allocated `nk_color`. |
| `with-vec2 ((vec x y) &body)` | Stack-allocated `nk-vec2`. |

The wrapper covers lifecycle only; styling, layouts, tree/combo widgets and
input handling use the raw bindings.

## Variadic helpers

Nuklear's printf-style entry points are wrapped as ordinary Lisp functions in
`bindings/nuklear/variadic.lisp`:

| Function | Wraps |
|---|---|
| `nk-labelf`, `nk-tooltipf`, … | `nk_label`, `nk_tooltip`, … with a `format`-style string |

## ECL

Every generated file carries `#+ecl` branches that use ECL's native FFI
(`ffi:def-function`, `ffi:def-c-struct`) instead of CFFI. On ECL the library is
loaded by name, so `libnuklear` must be on the platform loader path.

## Regenerating the bindings

The header is pinned in `dependencies.rb`. After changing it:

```sh
pip install libclang     # one-off
make -C bindings/nuklear api       # nuklear.h -> nuklear_api.json
make -C bindings/nuklear bindings  # JSON -> package/enums/structs/functions + C shims
make nuklear                       # rebuild libnuklear
```

Generated files live beside the hand-maintained ones:

| File | Source |
|---|---|
| `package.lisp`, `library.lisp`, `enums.lisp`, `structs.lisp`, `functions.lisp`, `nuklear_shims.c` | `tools/bindings2lisp.py` |
| `nuklear_api.json` | `tools/nuklear2json.py` (libclang) |
| `variadic.lisp`, `exports.lisp`, `wrapper.lisp` | hand-maintained |

The ASDF system definition lives in `cl-webgpu.asd` (`:pathname
"bindings/nuklear/"`), not in the binding directory, because ASDF keeps all
`cl-webgpu/*` systems in the primary `.asd`.

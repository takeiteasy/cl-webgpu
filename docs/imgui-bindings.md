# cl-webgpu/imgui-ffi — Dear ImGui Bindings

`cl-webgpu/imgui-ffi` binds [Dear ImGui](https://github.com/ocornut/imgui) for
Common Lisp. The bindings are generated from dear_bindings metadata, and the
ABI shims cover calls CFFI cannot express. The wgpu renderer lives in
[`cl-webgpu/imgui`](imgui.md).

## Package

The Lisp package is `cl-dear-imgui`; the ASDF system is
`cl-webgpu/imgui-ffi`. The package keeps its original name and is deliberately
*not* re-exported under a prefix: it already exports ~1650 short names, many of
which collide with `COMMON-LISP` (`render`, `begin`, `end`, `io`, `key`, …).
Reach it through a local nickname:

```lisp
(defpackage #:my-app
  (:use #:cl #:cl-webgpu/wrapper)
  (:local-nicknames (#:ig #:cl-dear-imgui)))

(ig:begin "Panel" (cffi:null-pointer) 0)
(ig:text "hello")
(ig:end)
```

Struct slot names are not exported, so slot access uses the double-colon form:
`(cffi:foreign-slot-value io '(:struct ig:io) 'cl-dear-imgui::delta-time)`.

## Native library

Dear ImGui is vendored at `deps/imgui/` (pinned in `dependencies.rb`). Build the
native library:

```sh
make imgui                 # native host -> bindings/imgui/libdcimgui.dylib
```

The binding Makefile also carries explicit cross targets:

| Target | Output |
|---|---|
| `make -C bindings/imgui` | native host build (default) |
| `make -C bindings/imgui linux` | `libdcimgui-linux-x86_64.so` |
| `make -C bindings/imgui windows` | `dcimgui-windows-x86_64.dll` |
| `make -C bindings/imgui macos-universal` | `libdcimgui-universal.dylib` (arm64 + x86_64) |
| `make -C bindings/imgui all` | all of the above |

Cross-compilers: Linux needs `x86_64-linux-musl-g++` (or `LINUX_CXX=…`), Windows
needs `x86_64-w64-mingw32-g++` (or `WIN_CXX=…`); the macOS universal build uses
`clang++ -target` plus `lipo` and a full Xcode SDK.

`bindings.lisp` adds the binding directory to
`cffi:*foreign-library-directories*` at load time, so `(ql:quickload
:cl-webgpu/imgui-ffi)` finds the library automatically.

## ARM64 ABI shims

CFFI cannot pass `ImVec2`, `ImVec4` or `ImTextureRef` by value correctly on
ARM64. Functions taking them by value are omitted from the generated bindings
and replaced by C++ shims that expand the struct into scalar arguments:

- `abi_shim.cpp` — hand-maintained shims.
- `abi_shim_generated.cpp` — generated shims for the remaining functions.
- `shim.lisp` / `shim_generated.lisp` — CFFI declarations for both.

Shims are bound under the original Lisp name, so call sites are unaffected:
`(ig:set-next-window-pos-ex 100.0 200.0 0 0.0 0.0)` calls the `…ExXY` shim
underneath.

## Naming conventions

The generator strips C++ prefixes, converts to kebab-case, and normalises enum
names:

| C++ | Lisp |
|---|---|
| `ImGui_GetIO` | `get-io` |
| `ImVec2` | `vec2` |
| `ImGui_WindowFlags_` enum | `im-window-flags` type, `:window-flags-none` value |
| `ImGuiCol_Text` | `:col-text` |

Enum *types* keep the `im-` prefix to avoid collisions; enum *values* drop their
type prefix.

## Regenerating the bindings

`dcimgui.h`, `dcimgui.cpp` and `dcimgui.json` are generated artifacts; the Lisp
generator consumes the JSON:

1. Regenerate the C++/JSON layer with [dear_bindings](https://github.com/dearimgui/dear_bindings)
   (not vendored):

   ```sh
   git clone https://github.com/dearimgui/dear_bindings
   pip install -r dear_bindings/requirements.txt
   python3 dear_bindings/dear_bindings.py deps/imgui/imgui.h \
     -o bindings/imgui/dcimgui --emit-combined-json-metadata \
     --imgui-include-dir deps/imgui/
   ```

2. Regenerate the Lisp bindings and shims:

   ```lisp
   (ql:quickload :cl-webgpu/imgui-ffi/generator)
   (cl-webgpu/imgui-ffi/generator:generate-bindings
     "bindings/imgui/dcimgui.json"
     "bindings/imgui/package.lisp"
     "bindings/imgui/bindings.lisp")
   ```

   This also rewrites `abi_shim_generated.cpp` and `shim_generated.lisp` next to
   `abi_shim.cpp`.

3. Rebuild: `make imgui`.

| File | Source |
|---|---|
| `dcimgui.h`, `dcimgui.cpp`, `dcimgui.json` | dear_bindings |
| `package.lisp`, `bindings.lisp`, `abi_shim_generated.cpp`, `shim_generated.lisp` | `cl-webgpu/imgui-ffi/generator` |
| `abi_shim.cpp`, `shim.lisp`, `dcimgui_imconfig.json` | hand-maintained |

The ASDF system definition lives in `cl-webgpu.asd` (`:pathname
"bindings/imgui/"`), not in the binding directory.

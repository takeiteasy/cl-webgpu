# cl-webgpu/nuklear — Nuklear GUI Backend

`cl-webgpu/nuklear` integrates the [Nuklear](https://github.com/Immediate-Mode-UI/Nuklear)
immediate-mode GUI library with the wgpu rendering backend.

## Dependencies

- `cl-webgpu/nuklear-ffi` — bundled CFFI/ECL bindings for Nuklear (see
  [nuklear-bindings.md](nuklear-bindings.md))
- `cl-webgpu/wrapper` — CLOS wrapper layer

Build the native library once with `make nuklear` from the repo root.

## Symbol forwarding

All symbols from the `nuklear` package are forwarded into `cl-webgpu/nuklear`
with the `NK-` prefix stripped. For example:

- `nuklear:nk-begin` → `cl-webgpu/nuklear:begin`
- `nuklear:nk-convert` → `cl-webgpu/nuklear:convert`
- `nuklear:with-context` → `cl-webgpu/nuklear:with-context`

CFFI struct/union type specifiers still use their full names (e.g. `(:struct nuklear::nk-rect)`)
since CFFI type keys are symbols in the originating package.

## Backend API

```lisp
(make-nuklear-renderer device queue width height surface-format
                       atlas atlas-pixels atlas-w atlas-h)
  → nuklear-renderer
```

Creates all GPU resources: vertex/index/uniform buffers, font atlas texture,
sampler, bind group, and render pipeline. Returns a `nuklear-renderer` struct.

- `atlas` — foreign `nk_font_atlas*` pointer after `nk-font-atlas-begin`
- `atlas-pixels` — pixel data pointer returned by `nk-font-atlas-bake`
- `atlas-w`, `atlas-h` — atlas dimensions in pixels
- `surface-format` — WGPUTextureFormat keyword (e.g. `:bgra8-unorm`)

```lisp
(render-nuklear renderer ctx pass width height queue)
```

Converts the Nuklear context to GPU buffers and issues draw calls on the render pass.
Call once per frame, after building your UI with `nk-begin`/`nk-end` etc., and before
`end-and-submit`. Clears the Nuklear context state after drawing.

```lisp
(free-nuklear-renderer renderer)
```

Releases all GPU resources held by the renderer. Call during cleanup.

## Vertex format

Each vertex is 20 bytes:

| Offset | Type | Semantic |
|--------|------|----------|
| 0 | `vec2<f32>` | position (pixels) |
| 8 | `vec2<f32>` | UV |
| 16 | `unorm8x4` | color (RGBA) |

## Render pipeline

The pipeline uses a raw WGSL shader with one bind group (group 0):

| Binding | Resource |
|---------|----------|
| 0 | Ortho projection uniform (`mat4x4<f32>`) |
| 1 | Font atlas texture (`texture_2d<f32>`) |
| 2 | Font atlas sampler |

Alpha blending is enabled (SRC_ALPHA / ONE_MINUS_SRC_ALPHA).

## Input wiring

`cl-webgpu/nuklear` only renders; feeding mouse/keyboard/scroll into a Nuklear
context is a per-windowing-backend glue system:

| System | Backend | File |
|---|---|---|
| `cl-webgpu/nuklear-glfw-glue` | GLFW (`cl-webgpu/glfw`) | `nuklear/glfw-input.lisp` |
| `cl-webgpu/nuklear-sdl3-glue` | SDL3 (`cl-webgpu/sdl3`) | `nuklear/sdl3-input.lisp` |

Both expose the same two entry points:

```lisp
(install-input-callbacks window)   ; register scroll/text callbacks once
(nuklear-new-frame ctx window)     ; call each frame, after event pump, before widgets
```

`nuklear-new-frame` opens `nk-input-begin`, feeds cursor position, mouse
buttons, accumulated scroll, typed text and the tracked modifier/edit keys,
then closes with `nk-input-end`. Cursor coordinates are scaled from logical
points to framebuffer pixels to match `render-nuklear`'s projection.

### Shared plumbing — `cl-webgpu/nuklear-input-common`

Both glue systems depend on `cl-webgpu/nuklear-input-common`
(`nuklear/input-common.lisp`), which holds everything the two backends have in
common:

- the accumulator specials (`*scroll-x*` / `*scroll-y*` / `*text-buffer*`) and
  `*debug-input*`, plus `accumulate-scroll` / `accumulate-char` /
  `clear-accumulators` for the callbacks to call;
- `pump-nuklear-frame`, which runs the whole `nk-input-begin` … `nk-input-end`
  sequence and drains the accumulators. It takes the backend-specific pieces as
  closures and alists: `:pixel-size`, `:point-size`, `:cursor-position`,
  `:tracked-buttons` + `:button-pressed-p`, `:tracked-keys` + `:key-pressed-p`,
  and an optional `:debug-when` gate.

Each glue file is then just its key/button name tables, its callback (GLFW's
top-level scroll/char callbacks) or event watch (SDL's non-destructive
`SDL_AddEventWatch`, so the app's own event loop still sees every event), and a
thin `nuklear-new-frame` that calls `pump-nuklear-frame` with the right
closures.

Because the accumulators are process-global, only one window's input can be
tracked at a time — fine for the single-window demos here.
`cl-webgpu/nuklear-sdl3-glue` also adds `remove-input-callbacks` to unregister
the watch on shutdown.

## Example usage

- `examples/nuklear-static.lisp` — GLFW window, live slider + button driven by real input via `cl-webgpu/nuklear-glfw-glue`.
- `examples/nuklear-static-sdl3.lisp` — the same demo on SDL3 via `cl-webgpu/nuklear-sdl3-glue` (see [sdl3.md](sdl3.md)).

```lisp
(ql:quickload '(:cl-webgpu/wrapper :cl-webgpu/glfw :cl-webgpu/nuklear))

;; Init atlas and bake font
(cffi:with-foreign-objects ((ctx   '(:struct nuklear::nk-context))
                             (atlas '(:struct nuklear::nk-font-atlas))
                             (aw :int) (ah :int))
  (nuklear::nk-font-atlas-init-default atlas)
  (nuklear::nk-font-atlas-begin atlas)
  (let* ((font    (nuklear::nk-font-atlas-add-default atlas 13.0 (cffi:null-pointer)))
         (pixels  (nuklear::nk-font-atlas-bake atlas aw ah :nk-font-atlas-rgba32))
         (renderer (cl-webgpu/nuklear:make-nuklear-renderer
                    device queue 640 480 surface-format
                    atlas pixels (cffi:mem-ref aw :int) (cffi:mem-ref ah :int))))
    (nuklear::nk-font-atlas-cleanup atlas)
    (nuklear::nk-init-default ctx (cffi:foreign-slot-pointer font '(:struct nuklear::nk-font) 'nuklear::handle))
    ;; Render loop
    (loop do
      (nuklear::nk-begin ctx "Panel" rect flags)
      (nuklear::nk-label ctx "Hello!" :nk-text-left)
      (nuklear::nk-end ctx)
      (with-render-pass (pass encoder view)
        (cl-webgpu/nuklear:render-nuklear renderer ctx pass 640 480 queue))
      ...)))
```

## Known limitations / follow-up tickets

- **Fixed buffer sizes** — vertex (512KB), index (128KB), and command (64KB) buffers are statically allocated. Complex UIs that overflow will silently clip. A dynamic resizing strategy is tracked separately.
- **Single font** — only the default Nuklear font is supported. Custom TTF fonts require extending `make-nuklear-renderer`.

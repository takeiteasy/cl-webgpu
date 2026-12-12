;;;; cl-webgpu.asd

(asdf:defsystem #:cl-webgpu
  :description "Common Lisp FFI bindings for WebGPU via wgpu-native"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cffi)
  :components ((:module "src"
                :components
                ;; All files except library.lisp are AUTO-GENERATED.
                ;; Run (cl-webgpu/codegen:generate) to regenerate.
                ((:file "package")
                 (:file "library")
                 (:file "types")
                 (:file "functions")
                 (:file "functions-shim")))))

(asdf:defsystem #:cl-webgpu/wrapper
  :description "CLOS wrapper layer for cl-webgpu"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu)
  :components ((:module "wrapper"
                :components
                ((:file "package")
                 (:file "wrapper")))))

(asdf:defsystem #:cl-webgpu/glfw
  :description "GLFW integration for cl-webgpu"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu #:cl-glfw3)
  :components ((:module "glfw"
                :components
                ((:file "package")
                 (:file "library")))))

(asdf:defsystem #:cl-webgpu/sdl3
  :description "SDL3 integration for cl-webgpu"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu #:sdl3)
  :components ((:module "sdl3"
                :components
                ((:file "package")
                 (:file "library")))))

(asdf:defsystem #:cl-webgpu/headless
  :description "Render to an offscreen GPU target and read the result back as a PNG"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/wrapper #:zpng)
  :components ((:module "headless"
                :components
                ((:file "package")
                 (:file "headless")))))

(asdf:defsystem #:cl-webgpu/shader
  :description "WGSL shader DSL for cl-webgpu"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cffi #:bordeaux-threads #:alexandria)
  :components ((:module "wgsl"
                :components
                ((:file "package")
                 (:file "ir")
                 (:file "walker")
                 (:file "types")
                 (:file "infer")
                 (:file "shader-base")
                 (:file "cl-functions")
                 (:file "builtins")
                 (:file "finalize-inference")
                 (:file "print-base")
                 (:file "wgsl-printer")
                 (:file "compiler")
                 (:file "api")))))

(asdf:defsystem #:cl-webgpu/shader/tests
  :description "Tests for cl-webgpu/shader (the WGSL DSL)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :depends-on (#:cl-webgpu/shader #:fiveam)
  :pathname "tests/"
  :serial t
  :components ((:file "package")
               (:file "fixtures")
               (:file "wgsl-tests"))
  :perform (test-op (op c)
             (unless (uiop:symbol-call :cl-webgpu/shader/tests :run-tests)
               (error "cl-webgpu/shader/tests: one or more tests failed"))))

(asdf:defsystem #:cl-webgpu/wrapper/tests
  :description "Smoke tests for cl-webgpu/wrapper (require a real GPU adapter)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :depends-on (#:cl-webgpu/wrapper #:cl-webgpu/headless #:fiveam)
  :pathname "tests/"
  :serial t
  :components ((:file "wrapper-package")
               (:file "wrapper-tests"))
  :perform (test-op (op c)
             (unless (uiop:symbol-call :cl-webgpu/wrapper/tests :run-tests)
               (error "cl-webgpu/wrapper/tests: one or more tests failed"))))

(asdf:defsystem #:cl-webgpu/nuklear-ffi
  :description "CFFI/ECL bindings for the Nuklear immediate-mode GUI library"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.1.0"
  :pathname "bindings/nuklear/"
  :serial t
  :depends-on (#-ecl :cffi)
  :components ((:file "package")
               (:file "library")    ; loads the bundled libnuklear
               (:file "enums")
               (:file "structs")
               (:file "functions")
               (:file "variadic")   ; Lisp wrappers for printf-style functions
               (:file "exports")    ; exports every home symbol from the nuklear package
               (:file "wrapper")))  ; ergonomic with-* lifecycle macros

(asdf:defsystem #:cl-webgpu/nuklear
  :description "Nuklear immediate-mode GUI integration for cl-webgpu"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu #:cl-webgpu/wrapper #:cl-webgpu/nuklear-ffi)
  :components ((:module "nuklear"
                :components
                ((:file "package")
                 (:file "backend")))))

(asdf:defsystem #:cl-webgpu/nuklear-input-common
  :description "Shared Nuklear input plumbing for the per-backend glue systems"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/nuklear)
  :components ((:module "nuklear"
                :components
                ((:file "input-common")))))

(asdf:defsystem #:cl-webgpu/nuklear-glfw-glue
  :description "GLFW input wiring for cl-webgpu/nuklear (mouse/keyboard/scroll)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/nuklear-input-common #:cl-webgpu/glfw)
  :components ((:module "nuklear"
                :components
                ((:file "glfw-input")))))

(asdf:defsystem #:cl-webgpu/nuklear-sdl3-glue
  :description "SDL3 input wiring for cl-webgpu/nuklear (mouse/keyboard/scroll)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/nuklear-input-common #:cl-webgpu/sdl3)
  :components ((:module "nuklear"
                :components
                ((:file "sdl3-input")))))

(asdf:defsystem #:cl-webgpu/imgui-ffi
  :description "CFFI bindings for Dear ImGui (dcimgui)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.1.0"
  :pathname "bindings/imgui/"
  :serial t
  :depends-on (#:cffi)
  :components ((:file "package")
               (:file "bindings")
               (:file "shim")))

(asdf:defsystem #:cl-webgpu/imgui-ffi/generator
  :description "Generator for cl-webgpu/imgui-ffi bindings from dcimgui.json"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.1.0"
  :pathname "bindings/imgui/"
  :depends-on (#:com.inuoe.jzon)
  :components ((:file "generator")))

(asdf:defsystem #:cl-webgpu/imgui
  :description "Dear ImGui immediate-mode GUI integration for cl-webgpu"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu #:cl-webgpu/wrapper #:cl-webgpu/imgui-ffi)
  :components ((:module "imgui"
                :components
                ((:file "package")
                 (:file "backend")))))

(asdf:defsystem #:cl-webgpu/imgui-input-common
  :description "Shared Dear ImGui input plumbing for the per-backend glue systems"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/imgui)
  :components ((:module "imgui"
                :components
                ((:file "input-common")))))

(asdf:defsystem #:cl-webgpu/imgui-glfw-glue
  :description "GLFW input wiring for cl-webgpu/imgui (mouse/keyboard/scroll/text)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/imgui-input-common #:cl-webgpu/glfw)
  :components ((:module "imgui"
                :components
                ((:file "glfw-input")))))

(asdf:defsystem #:cl-webgpu/imgui-sdl3-glue
  :description "SDL3 input wiring for cl-webgpu/imgui (mouse/keyboard/scroll/text)"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-webgpu/imgui-input-common #:cl-webgpu/sdl3)
  :components ((:module "imgui"
                :components
                ((:file "sdl3-input")))))

(asdf:defsystem #:cl-webgpu/codegen
  :description "Code generator for cl-webgpu CFFI bindings from C headers"
  :author "George Watson <gigolo@hotmail.co.uk>"
  :license "MIT"
  :version "0.0.1"
  :serial t
  :depends-on (#:cl-ppcre #:uiop)
  :components ((:module "codegen"
                :components
                ((:file "package")
                 (:file "name-transformer")
                 (:file "c-parser")
                 (:file "lisp-generator")
                 (:file "main")))))

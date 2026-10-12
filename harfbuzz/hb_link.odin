package harfbuzz

// Note: In Odin 0.13+, foreign import aliases are file-scoped.
// Linking is handled in each .odin file to ensure visibility.

// RuiShin, pure-WASM (js_wasm32): the library is ONE object, imported exactly once, here.
// Every other file's JS branch imports libs/harfbuzz_empty.o (see build_wasm.sh for why).
when ODIN_OS == .JS {
    @(require) foreign import hb_wasm_lib "../libs/harfbuzz_wasm.o"
}

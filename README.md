# Odin HarfBuzz Bindings

Odin bindings for the HarfBuff library.

The Harfbuzz API can be found at: https://harfbuzz.github.io/

The API source code is made up the `hb-*.h` files at: https://github.com/harfbuzz/harfbuzz/tree/main/src

## Key Features:

- Up to HarfBuzz version 9.0.
- Includes bindings for all the headers classified as "Core API" by the HarfBuzz API site and included in the main `hb.h` include file
(but excluding `hb-deprecated.h`).
- Includes bindings for the headers classified as "OpenType API"

## Limitations

- Does not include the bindings for other classes of headers (AAT API, Integration API, Subset API), which may be added later.

- **Does not include the HarfBuzz library itself**: the library binary for Windows 32 and 64 bit can be downloaded from the [HarfBuzz
repository release page](https://github.com/harfbuzz/harfbuzz/releases/tag/9.0.0); binaries for other OSes have to be compiled from the sources.

## Note

This project is rather massive and almost impossible to test thoroughly: **errors and omissions are possible and even likely**,
any correction and/or addition is welcome (see at the end under *Contributions*).

Should an issue show up, the binding of each type and each C function defined be the original API is prefixed with a comment showing
the original C definition (and notes), which can be used to check the correctness of the binding.

## Versions

- **0.2.0**: Add "openType API" bindings.
- **0.1.0**: Initial release.

## Example

The `examples` directory contains the simple HarfBuzz example listed in the API site ported to Odin.

## Installing

### Project-specific installation

1. Create a directory named `libs` in the root of your project.
2. Copy the `harfbuzz` directory (with all its files) of this project in the
   aforementioned `libs` directory by any way available to you (from `git
   submodule add` to manual file copying...).
3. You can now import this library in your source file as follows:

    ```odin
    import hb "libs/harfbuzz"
    ```

Alternatively, you may place this project wherever you want (for instance in a
git-cloned directory) and import it in your sources using the full relative path
from your sources to the project `harfbuzz` directory: this will not be portable
to other machines or platforms, though (not recommended if you are developing a
library other developers may re-use)

### Odin-wide installation

To make the bindings directly available to all your Odin projects:

1. Copy the `harfbuzz` directory (with all its files) of this project in the
   `shared` directory of your Odin installation.
2. You can now import this bindings in whatever Odin source file as follows:

    ```odin
    import hb "shared:harfbuzz"
    ```

In both cases the `hb` label can be replaced with any identifier of your
liking which does not conflict with existing identifiers.

## Contributing

Pull requests and bug or issue reports are very welcome, as well as suggestions about code style improvements!

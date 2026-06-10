# Odin HarfBuzz Bindings

Odin bindings for the HarfBuff library.

The HarfBuzz API can be found at: https://harfbuzz.github.io/

The API source code is derived from the `https://harfbuzz.github.io/harfbuzz-hb-*.html` at the site quoted above and from the `hb-*.h` files at: https://github.com/harfbuzz/harfbuzz/tree/main/src .

### Versions:

- HarfBuzz version: 12.1.0. HarfBuzz version 13.x and 14.x have already been published; as they introduce a lot of new code, I thought a sspecific, smaller, version to be useful. The newer HarfBuzz versions will be supported with separate binding versions soon.
- version of these bindings: 12.1.0: from this version, the version number of these bindings is aligned with the HarfBuzz version number itself.

## Key Features:

- Up to HarfBuzz version 12.1.0
- Includes bindings for all the headers classified as "Core API" by the HarfBuzz API site and included in the main `hb.h` include file (but excluding `hb-deprecated.h`): these bindings are in the top level source code (`harfbuzz` directory).
- In specific subdirectories includes the bindings for headers classified as "OpenType API", "Apple Advanced Typography API",
"Style API" and Subset API" by the HarfBuzz API site.

## Limitations

- Does not include the bindings for "Integration API" headers: as they required additional libraries, they will be probably dealt with later in some specific way.

- **Does not include the HarfBuzz library itself**: static libraries are needed for Odin bindings.
	- Linux distros usually include a more or less recent HarfBuzz version complete of dynamic and static library; if a more recent version is needed, it has to be compiled from sources;
	- on Windows, the static library needs to be compiled from the source (a summary is provided at the end of this document);
	- on OSX, the static library needs to be compiled from the source

'Official' informations about building HarfBuzz from sources is [here](https://github.com/harfbuzz/harfbuzz/blob/main/BUILD.md) and [here](https://harfbuzz.github.io/building.html#building.windows)

## Note

This project is rather massive and almost impossible to test thoroughly: **errors and omissions are possible and even likely**,
any correction and/or addition is welcome (see at the end under *Contributions*).

Should an issue show up, the binding of each type and each C function defined be the original API is prefixed with a comment showing the original C definition (and notes), which can be used to check the correctness of the binding.

## Version history:

- **12.1.0**: Update to HarfBuzz 12.1.0
- **0.4.1**: Update to HarfBuzz 10.1.0; fix Windows static library imports
- **0.4.0**: Update to HarfBuzz 10.0.1; fix Windows static library imports
- **0.3.0**: Add "Apple Advanced Typography API", "Style API" and "Subset API"; small code cleanups.
- **0.2.0**: Add "OpenType API" bindings.
- **0.1.0**: Initial release.

## Example

The `examples` directory contains the simple HarfBuzz example listed in the API site ported to Odin.

## Installing

### Project-specific installation

1. Create a directory (named for instance `libs`) in the root of your project.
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

1. Copy the `harfbuzz` directory of this project (with all its files) in the
   `shared` directory of your Odin installation.
2. You can now import this bindings in whatever Odin source file as follows:

    ```odin
    import hb "shared:harfbuzz"
    ```

In both cases the `hb` label can be replaced with any identifier of your
liking which does not conflict with existing identifiers.

## Windows: compiling HarfBuzz static library

The HarfBuzz release package for Windows only contains dynamic libraries (`*.dll`), while Odin currently needs
static libraries (`*.lib`) for importing library functions.

To compile the static version of the HarfBuzz library/-ies (thanks to [numbers-zz](https://codeberg.org/numbers-zz) for the info):

- download the latest HarfBuzz released version (`harfbuzz-x.x.x.tar.xz`) from https://github.com/harfbuzz/harfbuzz ;
- install the *meson* build system (https://mesonbuild.com/Getting-meson.html#);
- from the extracted harfbuzz folder: run `meson build`
- and run `meson compile -C build`
- copy `harfbuzz.lib` from the HarfBuzz `build/src/` to the `libs` folder of this project
- copy `harfbuzz.dll` file into the location where your Odin-based `.exe` will be compiled; remember to distribute / install / etc. both the `harfbuzz.dll` and your `.exe` always together.

## Contributing

Pull requests and bug or issue reports are very welcome, as well as suggestions about code style improvements!

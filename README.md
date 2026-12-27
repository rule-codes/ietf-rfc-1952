# ietf-rfc-1952

RFC 1952: the gzip file format.

Class: standard.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/ietf-rfc-1952", branch: "main")`
- `.product(name: "IETF RFC 1952", package: "ietf-rfc-1952")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

## Products

- `IETF RFC 1952` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### IETF_RFC_1952

- `IETF.RFC.1952` (enum)
- `IETF.RFC.1952.Compressor` (struct)
- `IETF.RFC.1952.Decompressor` (struct)
- `IETF.RFC.1952.Error` (enum)
- `IETF.RFC.1952.Header` (struct)
- `IETF.RFC.1952.Header.Check` (enum)
- `IETF.RFC.1952.Header.Compression` (struct)
- `IETF.RFC.1952.Header.Extra` (struct)
- `IETF.RFC.1952.Header.Kind` (enum)
- `IETF.RFC.1952.Header.System` (struct)
- `IETF.RFC.1952.Header.Text` (struct)
- `IETF.RFC.1952.Member` (struct)

# Source integrity and original previews

Use CryptoKit SHA-256 over the complete delivered file in 256 KiB blocks. The digest identifies byte changes independently of the filename, decoded pixels or device decoder. The version 1 benchmark manifest pairs each approved ID and filename with the digest of the supplied resource, measured before renaming its extension. The loader checks the actual bundle file before exposing it in the library. The local Git baseline retains the supplied filenames and redundant catalog inputs.

Use Image I/O to read the container type, encoded dimensions, orientation and profile name, and to decode a small image during validation. A missing orientation or profile stays absent. An untagged orientation uses the stored pixel axes for display. Image I/O applies the orientation once when generating a display image. The view draws the resulting pixels upright. Only derived images are downsampled.

## Import and storage

PhotosPicker requests the current representation. A Core Transferable file callback copies the provider file while access is valid. The recorded filename is the basename the provider delivered. The detected container, dimensions, profile, EXIF and digest describe those bytes. A provider may rename or convert a selection.

Each import receives a UUID. Application Support contains `RacqeePhotographyLab/Imports/<UUID>/source` and its version 1 `metadata.json`. A same-volume staging directory holds both files until metadata validation, an atomic JSON write and a final cancellation check succeed. One directory rename publishes the pair. A failed or interrupted import cannot expose a half-written record. The temporary transfer copy is released after registration.

On launch, each UUID record is decoded and checked against its managed source. A bad record produces a library issue and leaves other photographs usable. Relative paths must match the UUID directory. Per-photo records allow a later import to proceed even if an older record needs recovery.

A dedicated actor reads or regenerates thumbnail and preview PNGs in Caches. The cache key includes the source digest, the maximum long edge (192 or 1600 pixels), and a directory version. PNG preserves alpha and avoids additional lossy compression of a cached image. A cache write failure still returns the decoded preview.

## Incomplete files

On the iOS 18.5 simulator, Image I/O returned a thumbnail and a complete image status for three still-image fixtures cut to 75% of their delivered size. Before accepting a source, also check JPEG segments through the end-of-image marker, PNG chunk lengths and CRCs through IEND, or HEIC top-level box boundaries. These checks use the mapped source bytes and Apple's system zlib for PNG CRCs. Image I/O still identifies the format, reads its properties and tests pixel decoding. SHA-256 subsequently detects changes to the accepted bytes.

# Source integrity and original previews

Use CryptoKit SHA-256 over the complete delivered file in 256 KiB blocks. The digest identifies byte changes independently of the filename, decoded pixels or device decoder. The version 1 benchmark manifest pairs each approved ID and filename with the digest of the supplied resource, measured before renaming its extension. The loader checks the actual bundle file before exposing it in the library. The local Git baseline retains the supplied filenames and redundant catalog inputs.

Use Image I/O to read the container type, encoded dimensions, orientation and profile name, and to decode a small image during validation. A missing orientation or profile stays absent. An untagged orientation uses the stored pixel axes for display. Image I/O applies the orientation once when generating a display image. The view draws the resulting pixels upright. Only derived images are downsampled.

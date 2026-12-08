/// Version of the key bundle layout (`keys/bundle.v1`).
const kKeyFormatVersion = 1;

/// Version of the secretstream file format produced by `StreamCrypto`.
const kFileEncVersion = 1;

/// Version of the chunked AEAD file format produced by `ChunkedFileCrypto`.
/// Also the version byte inside its header.
const kFileEncVersionChunked = 2;

/// Version byte that leads every blob produced by `BlobCrypto`.
const kBlobEncVersion = 1;

/// Context string of the key that seals the face index and person names.
const indexKeyContext = 'obsc_mlx';

/// Subkey id of the index key.
final BigInt indexKeySubkeyId = BigInt.two;

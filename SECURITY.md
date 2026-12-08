# Security

If you find a way to read, alter or forge anything in a library or a shared
link without its keys, or a mistake in how a key is made, kept or used, please
report it privately before telling anyone else: on GitHub under Security,
Report a vulnerability, or through https://flx.es/contact. I answer within a few
days and say what I will do about it.

Please include what you did, what you expected and what happened, and the
release you looked at (the tag of this repository). A proof of concept against
your own bucket is welcome. Please do not test against storage that is not
yours.

What counts most: anything in `core_crypto`, the formats in `ARCHITECTURE.md`,
how `core_sync` checks what it reads from storage, and the link page in
`tool/link_viewer`, which runs in a stranger's browser. What the threat model
in `ARCHITECTURE.md` already names as out of scope, such as a provider deleting
data, is known; a way around one of its stated limits is not.

Fixes go into the next release of the app and of this repository. Only the
newest release is supported.

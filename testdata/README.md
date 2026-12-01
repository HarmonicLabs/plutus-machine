# Conformance fixtures

`plutus_conformance_2026/` and `bench/` are vendored from the Plutus
conformance suite (January 2026) that accompanied the TypeScript
`@harmoniclabs/plutus-machine` reference implementation.

The fixtures and their `.expected` / `.budget.expected` files are the oracle.
Do not edit them to make a test pass. If an expectation is wrong, document the
upstream source and reason before changing it.

Upstream Plutus is Apache-2.0; the repository root `LICENSE` applies to this
tree. Preserve upstream notices when refreshing the fixtures.

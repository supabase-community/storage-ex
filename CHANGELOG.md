# Changelog

## [0.7.1](https://github.com/supabase-community/storage-ex/compare/v0.7.0...v0.7.1) (2026-12-26)


### Bug Fixes

* confine storage paths and preserve errors ([80ca2ce](https://github.com/supabase-community/storage-ex/commit/80ca2ce8d4ab9384b2b8b516ac3622cf827ef73a))
* **storage:** align wire requests and metadata handling ([#41](https://github.com/supabase-community/storage-ex/issues/41)) ([cd887bd](https://github.com/supabase-community/storage-ex/commit/cd887bd766ec672127b5903a47f77b7a8d12c07f))


### Miscellaneous Chores

* **nix:** migrate dev shell to beam-overlay ([3f91eb5](https://github.com/supabase-community/storage-ex/commit/3f91eb55c57d4b9ac0d84a9a6a1c250475947a8a))
* update contact email ([8b149c1](https://github.com/supabase-community/storage-ex/commit/8b149c1d5aa8beec6e1fbbcfa9f79809adfd368c))
* update storage dependencies ([2d94426](https://github.com/supabase-community/storage-ex/commit/2d9442690870d6cfb0a9f907140bdc0a83be6e29))

## [0.7.0](https://github.com/supabase-community/storage-ex/compare/v0.6.1...v0.7.0) (2026-10-16)


### Features

* analytics buckets api ([f25fff5](https://github.com/supabase-community/storage-ex/commit/f25fff51887fc8d83dc238d977c9b23db69339ae))
* cache_nonce option on signed urls and downloads ([625dd12](https://github.com/supabase-community/storage-ex/commit/625dd1296450b6e2b0c6e4cd6907deef6bec4384))
* cdn cache purge for buckets and files ([50ee5f7](https://github.com/supabase-community/storage-ex/commit/50ee5f75a2e2a2669e04c2fd3003662b193f2951))
* iceberg catalog write operations ([f119a3e](https://github.com/supabase-community/storage-ex/commit/f119a3e21e458ae7b3cc7b5ff75593118fc116fb))
* in-memory and streaming upload bodies ([8e37308](https://github.com/supabase-community/storage-ex/commit/8e373089e7f7fd372684cc8ae7918641bf440020))
* per-request receive_timeout option ([e9e7d15](https://github.com/supabase-community/storage-ex/commit/e9e7d15cd50a0c43bc95cc02309fe8a5485b28cd))
* read-only iceberg rest catalog client ([4776203](https://github.com/supabase-community/storage-ex/commit/4776203a1cf5544415610daff64a768e5f7acad3))


### Miscellaneous Chores

* do not use jason directly ([d061f0d](https://github.com/supabase-community/storage-ex/commit/d061f0d5cab21d411b321dda2c1df70eeb48427d))
* remove internal file ([a9ca24e](https://github.com/supabase-community/storage-ex/commit/a9ca24ecc8530cc74f188c2e8c76929c0e06b069))

## [0.6.1](https://github.com/supabase-community/storage-ex/compare/v0.6.0...v0.6.1) (2026-08-27)


### Bug Fixes

* improve test suite, cautght bunch of errors ([#38](https://github.com/supabase-community/storage-ex/issues/38)) ([d3de7b9](https://github.com/supabase-community/storage-ex/commit/d3de7b942b37b04cfca190be5ecd81fb7258a58e))
* vector buckets api wire format ([#33](https://github.com/supabase-community/storage-ex/issues/33)) ([d10e840](https://github.com/supabase-community/storage-ex/commit/d10e84076565d191daa656df93287ed0370c57de))


### Miscellaneous Chores

* bump upstream lib version ([360f8b9](https://github.com/supabase-community/storage-ex/commit/360f8b95aefd421731dc4f9ca6038b3e5fe7abe1))

## [0.6.0](https://github.com/supabase-community/storage-ex/compare/v0.5.1...v0.6.0) (2026-04-07)


### Features

* **alpha:** vector buckets api ([#29](https://github.com/supabase-community/storage-ex/issues/29)) ([9425a77](https://github.com/supabase-community/storage-ex/commit/9425a77f8284931083bc01f620871106da53d7d2))

## [0.5.1](https://github.com/supabase-community/storage-ex/compare/v0.5.0...v0.5.1) (2026-01-09)


### Bug Fixes

* omit download param from signed URLs when download is false ([#28](https://github.com/supabase-community/storage-ex/issues/28)) ([2da4325](https://github.com/supabase-community/storage-ex/commit/2da43254d556ad230bd0ce969e01f35d7e81b33d))

## [0.5.0](https://github.com/supabase-community/storage-ex/compare/v0.4.3...v0.5.0) (2025-12-10)


### Features

* batch create signed url function ([#23](https://github.com/supabase-community/storage-ex/issues/23)) ([d1e76b0](https://github.com/supabase-community/storage-ex/commit/d1e76b07ba626c5985f314bd34e7a6c4798acded))
* bucket type support ([#24](https://github.com/supabase-community/storage-ex/issues/24)) ([625b6bc](https://github.com/supabase-community/storage-ex/commit/625b6bc6dcd2098f79fabc883d82760c4a6a1ce3))
* list v2 method ([#25](https://github.com/supabase-community/storage-ex/issues/25)) ([bcb079c](https://github.com/supabase-community/storage-ex/commit/bcb079c46d5d63768fd7267be99d51429d80fd22))
* update file function ([#21](https://github.com/supabase-community/storage-ex/issues/21)) ([86b7dc5](https://github.com/supabase-community/storage-ex/commit/86b7dc50e330a0f22162fb07aad6ce3a07969184))


### Bug Fixes

* follow `json_library` option from main library ([#12](https://github.com/supabase-community/storage-ex/issues/12)) ([d95ab4a](https://github.com/supabase-community/storage-ex/commit/d95ab4a344b99221630afae32739daeb13d32b4a))


### Continuous Integration

* we need ex_doc to publish ([e2fb1bd](https://github.com/supabase-community/storage-ex/commit/e2fb1bd8f86ad63b1e80b939e9f535b790038a75))

## [0.4.3](https://github.com/supabase-community/storage-ex/compare/v0.4.2...v0.4.3) (2025-09-08)


### Bug Fixes

* update docs accordingly to Object -&gt; File rename ([#10](https://github.com/supabase-community/storage-ex/issues/10)) ([5b29f7f](https://github.com/supabase-community/storage-ex/commit/5b29f7fa877583dc19d674b92f6d28057de83415))

## [0.4.2](https://github.com/supabase-community/storage-ex/compare/v0.4.2...v0.4.2) (2025-07-15)


### config

* release-please ([#7](https://github.com/supabase-community/storage-ex/issues/7)) ([0b4382e](https://github.com/supabase-community/storage-ex/commit/0b4382e1ddd2aa96483e4fd34fbba5db976839c8))


### Features

* follow base SDK update ([6cf4c56](https://github.com/supabase-community/storage-ex/commit/6cf4c56f08c8a81c674f91b47a2dfb90b7796959))
* port from supabase-potion ([8373482](https://github.com/supabase-community/storage-ex/commit/83734820566fa463fcee7167dab3685d6801a8ec))
* release 0.3.0 ([6ddea65](https://github.com/supabase-community/storage-ex/commit/6ddea6586c26b38a2517a2d3fce0fb32766ffd33))


### Bug Fixes

* remove empty transform struct when generating document URLs ([#6](https://github.com/supabase-community/storage-ex/issues/6)) ([bb19e5d](https://github.com/supabase-community/storage-ex/commit/bb19e5d2d7e001107de6a0213ec3926905731ce3))


### Code Refactoring

* follow storage-js ([#4](https://github.com/supabase-community/storage-ex/issues/4)) ([f5c7803](https://github.com/supabase-community/storage-ex/commit/f5c7803ea5b2aee863bb78b398aad731aa258cf0))
* match with new supabase_potion release ([#3](https://github.com/supabase-community/storage-ex/issues/3)) ([90ad694](https://github.com/supabase-community/storage-ex/commit/90ad694f596065ba3373761a85927f9534476dc8))

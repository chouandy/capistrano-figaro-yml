# Changelog

### v1.0.7, 2026-12-29

- Fixed YAML aliases and dates in `application.yml` on Ruby 3.1 and later
- `setup` now stops with an error when `application.yml` has neither settings for
  the stage nor top-level shared keys, instead of overwriting the file on the
  server with an empty one
- Added tests, run on GitHub Actions

### v1.0.6, 2023-04-03 (not published to RubyGems)

- Fixed Ruby 3.2 compatibility, by @scarroll32

### v1.0.5, 2016-09-27

- Fixed typo in README, by @brateq

### v1.0.4, 2016-09-03

- Fixed the environment name being written as a symbol, by @sedx

### v1.0.3, 2016-07-04

- `application.yml` is evaluated as ERB, by @sedx
- Settings are written under `rails_env` when it differs from the stage, by @mike-stewart

### v1.0.2, 2015-04-24

- Fixed Keys that are not defined inside a specific environment are also export

by @jameslafa

### v1.0.1, 2015-01-24

- Started the project
- First working version

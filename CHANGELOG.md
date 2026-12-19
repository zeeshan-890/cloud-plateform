# Changelog

Notable changes are recorded here. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and releases use [semantic versioning](https://semver.org/). No version has been released yet.

## [Unreleased]

### Added

* Apache-2.0 license, contributing guide, code of conduct, security policy, support and governance notes.
* Issue forms, pull request template, code owners and Dependabot configuration.

### Changed

* Renamed the project from JP Cloud to CloudPerch. The CLI is now `perch` and the project file `perch.yaml`; existing `jp.yaml` files and CLI logins still work. Server-side `jp` identifiers are unchanged.
* Image publishing and releases require CI to pass.
* Updated dependencies with known advisories.

### Fixed

* Pending GitHub CI holds now match both branch and commit. Holds created before this change expire without deploying.
* Runtime job race conditions, request body and redirect handling, and backup retention.

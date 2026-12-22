# Changelog

All notable changes to this project are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow
[Semantic Versioning](https://semver.org/).

## [Unreleased]

### Added

- Header image in light and dark variants, and Dependabot for GitHub Actions.
- A `bootstrap` AppProject for the `root` app-of-apps: it may create only `Application` objects in `argocd`.
- NetworkPolicy traffic tests in the kind deploy job. kindnet, kind's default CNI, has enforced NetworkPolicy
  since kind v0.24.0, so the README's claim that the policies could not be traffic-tested was wrong. A client
  in an allowed namespace must reach the service; one in any other namespace must be blocked. kind is pinned
  to v0.33.0.

### Changed

- Prod no longer syncs on its own. `platform-prod` had automated prune and self-heal; it is now manual like
  `webapp-prod`. `root`, which owns the prod `Application` objects, is manual too.
- `webapp-prod` and `platform-prod` follow the `v1.0.0` release tag instead of `main`.
- The `platform` AppProject lists `webapp-dev` and `webapp-prod` as its only destinations, replacing the
  `webapp-*` wildcard and the `argocd` namespace, which only `root` needs.
- Every GitHub Action is pinned to a full commit SHA, with the version in a comment for Dependabot.

### Removed

- The contributing guide, security policy, code of conduct, issue and pull request templates and CODEOWNERS
  added earlier in this cycle.

## [1.0.0] - 2026-12-16

First tagged release. See the [release notes](https://github.com/pavantrivedi/k8s-gitops-platform/releases/tag/v1.0.0).

[Unreleased]: https://github.com/pavantrivedi/k8s-gitops-platform/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/pavantrivedi/k8s-gitops-platform/releases/tag/v1.0.0

---
type: module
path: "@root/test/release-plan.test.py"
fidelity: Active
domain: "[[Testing]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, test, release]
aliases: [Release Plan Test]
---

# Release Plan Test

## Purpose and interface

Unit tests for the release decision in the release planning script. The script's `plan` function receives a ref, a version, existing tags, the changed paths, and whether release notes exist, and returns the release, build, tag, and prerelease values.

The tests check that:

- a compiler change on `main` at an untagged version releases and builds, and its tag is the version
- a zero major version is a prerelease, and a version at 1.0 or above is not
- documentation, website, example, changelog, contributing-guide, and empty changes never release

## Grill Log

- **Q:** Why does a documentation-only merge never release? **A:** A release publishes a compiler build to users. A change that does not alter the compiler has nothing new to publish, so the decision keys on the compiler paths.
- **Q:** Why is a zero major version marked as a prerelease? **A:** Releases below 1.0 may change their interface, so the release is flagged as a prerelease for the consumers that read the flag.

## Referenced by

[[00-INDEX]]

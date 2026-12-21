# GitHub Cookbook CHANGELOG

This file is used to list changes made in each version of the GitHub cookbook.

## [1.1.19](https://github.com/sous-chefs/github/compare/v1.1.18...v1.1.19) (2026-12-21)


### Bug Fixes

* preserve cached asset permissions during atomic downloads ([cce1451](https://github.com/sous-chefs/github/commit/cce1451d12cd7401445ccdb35667ce741893ddb1)), refs [#46](https://github.com/sous-chefs/github/issues/46)
* refresh cached release assets when force is enabled ([6c85fc7](https://github.com/sous-chefs/github/commit/6c85fc73fbf1108ff756e13414c0c741e25ab393)), refs [#46](https://github.com/sous-chefs/github/issues/46)

## [1.1.18](https://github.com/sous-chefs/github/compare/v1.1.17...v1.1.18) (2026-11-10)


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#53](https://github.com/sous-chefs/github/issues/53)) ([34368fb](https://github.com/sous-chefs/github/commit/34368fb9112e40e1f17cdcd1e82eaa99f1997b8d))

## [1.1.17](https://github.com/sous-chefs/github/compare/1.1.16...v1.1.17) (2025-10-15)


### Bug Fixes

* **ci:** Update workflows to use release pipeline ([#53](https://github.com/sous-chefs/github/issues/53)) ([34368fb](https://github.com/sous-chefs/github/commit/34368fb9112e40e1f17cdcd1e82eaa99f1997b8d))

## 1.1.5 - *2023-06-08*

Standardise files with files in sous-chefs/repo-management

## 1.1.0 - *2022-01-24*

* Add :extract action to github_asset resource

## 1.0.1 - *2021-11-02*

* Fix typo

## 1.0.0 - *2021-09-08*

* Sous-Chefs adoption
* Migrate to modern custom resources and enable `unified_mode`
* Remove dependency on libarchive
* Cookstyle fixes
* Fix URI deprecation issues
* Replace `extract` method with using the `archive_file` native resource

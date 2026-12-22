# github_asset

[Back to resource list](../README.md#resources)

Downloads an asset from a Github repository

## Actions

| Action      | Description                                              |
| ----------- | -------------------------------------------------------- |
| `:download` | Downloads an asset from a Github repository              |
| `:extract`  | Downloads and extracts an asset from a Github repository |
| `:delete`   | Deletes a local asset from a Github repository           |

## Properties

| Name           | Type            | Default       | Description                              |
| -------------- | --------------- | ------------- | ---------------------------------------- |
| `file`         | String          | Resource name | File name of the asset                   |
| `path`         | String          | Asset cache   | Full local file path for the download    |
| `release`      | String          |               | Release tag (required unless using ref)  |
| `ref`          | String          |               | Repository branch or commit SHA          |
| `repo`         | String          |               | Repository org and name                  |
| `github_user`  | String          |               | Github user for authentication           |
| `github_token` | String          |               | Github token for authentication          |
| `owner`        | String          |               | Owner for extracted archive              |
| `group`        | String          |               | Group for extracted archive              |
| `force`        | `true`, `false` | `false`       | Force downloading and extracting archive |
| `extract_to`   | String          |               | Path to extract asset to                 |

The `file` property identifies the remote asset. By default the local path is
`<file_cache_path>/github_assets/<repo>/<release>/<file>`. Set `path` to a full
file name to override it. Missing parent directories are created on download.
An existing file is reused unless `force` is true. Use a distinct path for
each release if you keep multiple versions.

The `:extract` action reads the archive from this path. The `:delete` action
removes only the downloaded file, preserving the directory and other assets.

## Files from a branch or commit

Supply exactly one of `release` and `ref`. Use `ref` for files committed to the
repository, including archives. Specify the repository-relative path in `file`
or as the resource name. Directories and generated release assets are not
repository files. The token needs read access to repository contents for
private files.

Without an explicit `path`, repository files use a separate `github_files`
cache keyed by repository, ref and file name. Branch names can contain
slashes. Pin a commit SHA for repeatable downloads or set `force true` to
refresh a cached file when a branch moves.

```ruby
github_asset 'builds/example.zip' do
  repo 'example/project'
  ref 'feature/new-build'
  path '/var/cache/releases/example.zip'
  force true
end
```

## Examples

```ruby
github_asset 'Precompiled.zip' do
  repo 'elixir-lang/elixir'
  release 'v1.12.2'
end

github_asset 'Precompiled.zip' do
  repo 'elixir-lang/elixir'
  release 'v1.12.2'
  action :delete
end

github_asset 'Precompiled.zip' do
  repo 'elixir-lang/elixir'
  release 'v1.12.2'
  path '/var/cache/releases/elixir-1.12.2.zip'
  extract_to '/opt/elixir'
  action :extract
end
```

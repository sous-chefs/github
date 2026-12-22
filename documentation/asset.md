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
| `release`      | String          |               | Release name of the asset (required)     |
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

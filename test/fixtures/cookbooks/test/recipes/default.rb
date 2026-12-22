# frozen_string_literal: true

GithubCB::Asset.prepend(ElixirFixture)

apt_update if platform_family?('debian')

github_asset 'Precompiled.zip' do
  repo 'elixir-lang/elixir'
  release 'v1.12.2'
end

directory '/tmp/github-assets'

file '/tmp/github-assets/keep' do
  content 'unrelated file'
end

file '/tmp/github-assets/delete.zip' do
  content 'old asset'
  not_if { ::File.exist?('/tmp/github-assets/downloads/elixir.zip') }
end

github_asset 'Precompiled.zip-delete' do
  file 'Precompiled.zip'
  repo 'elixir-lang/elixir'
  release 'v1.12.1'
  path '/tmp/github-assets/delete.zip'
  action :delete
end

github_asset 'Precompiled.zip-extract' do
  file 'Precompiled.zip'
  repo 'elixir-lang/elixir'
  release 'v1.13.0'
  path '/tmp/github-assets/downloads/elixir.zip'
  extract_to '/tmp/extract'
  action :extract
end

github_archive 'elixir-lang/elixir' do
  extract_to '/tmp/test'
end

github_archive 'elixir-lang/elixir-delete' do
  repo 'elixir-lang/elixir'
  version 'delete'
  extract_to '/tmp/delete'
  action :delete
end

github_deploy 'elixir-lang/elixir' do
  version 'v1.12'
  path '/tmp/deploy'
end

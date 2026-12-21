# frozen_string_literal: true

# Hosted runners can share an exhausted anonymous GitHub API quota.
# Keep the real download and extraction checks for these public fixtures.
module ElixirFixture
  def asset_url(options)
    super
  rescue Octokit::TooManyRequests
    raise if options[:token] || options[:user]
    raise unless fqrn == 'elixir-lang/elixir' && name == 'Precompiled.zip' && %w(v1.12.2 v1.13.0).include?(tag_name)

    "https://github.com/elixir-lang/elixir/releases/download/#{tag_name}/Precompiled.zip"
  end
end

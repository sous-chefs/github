# frozen_string_literal: true

require 'spec_helper'
require 'octokit'
require_relative '../../libraries/github_asset'

RSpec.describe GithubCB::Asset do
  subject(:asset) { described_class.new(repository, release: 'v1.2.3', name: 'example.zip') }

  let(:repository) { 'example/project' }
  let(:client) { instance_double(Octokit::Client) }
  let(:download_url) { 'https://api.github.com/repos/example/project/releases/assets/123' }
  let(:release_asset) { double('release asset', name: 'example.zip', rels: { self: double(href: download_url) }) }
  let(:assets_response) { double(data: [release_asset]) }
  let(:release) { double('release', tag_name: 'v1.2.3', rels: { assets: double(get: assets_response) }) }
  let(:other_release) { double('other release', tag_name: 'v2.0.0') }

  before do
    allow(Octokit::Client).to receive(:new).and_return(client)
  end

  ['feature/new-build', '7ef8ebf497d8857a0b96efb64134348e697824b3'].each do |ref|
    it "downloads a repository file at #{ref} without a release" do
      file = described_class.new(repository, ref: ref, name: 'dist/my app#.zip')
      expect(client).to receive(:contents).with(repository, path: 'dist/my%20app%23.zip', ref: ref)
                                          .and_return(double(type: 'file', download_url: download_url))
      allow(URI).to receive(:open).with(download_url).and_yield(StringIO.new('archive'))
      Dir.mktmpdir do |directory|
        path = File.join(directory, 'app.zip')
        file.download(path: path)
        expect(File.read(path)).to eq('archive')
        expect(file.download(path: path)).to be(false)
      end
    end
  end

  it 'separates branch caches and keeps path separators out of the cache key' do
    first = described_class.new(repository, ref: 'feature/new', name: 'dist/app.zip')
    second = described_class.new(repository, ref: 'feature-new', name: 'dist/app.zip')
    expect(first.path).not_to eq(second.path)
    expect(first.path).to end_with('/app.zip')
    expect(first.path).not_to include('feature/new')
  end

  it 'rejects unsafe repository file paths' do
    ['../secret', 'dir/../file', '/absolute', 'dir/', 'dir\\file'].each do |name|
      expect { described_class.new(repository, ref: 'main', name: name) }.to raise_error(ArgumentError)
    end
  end

  it 'rejects local paths, malformed URLs and unencrypted downloads' do
    file = described_class.new(repository, ref: 'main', name: 'app.zip')
    expect(URI).not_to receive(:open)
    ['/tmp/file', 'https://bad host', 'http://example.com/file'].each do |url|
      allow(client).to receive(:contents).and_return(double(type: 'file', download_url: url))
      expect { file.download(path: file.path) }.to raise_error(GithubCB::AssetNotFound, /HTTPS/)
    end
  end

  it 'rejects directory listings' do
    file = described_class.new(repository, ref: 'main', name: 'dist')
    allow(client).to receive(:contents).and_return([])
    expect { file.download(path: file.path) }.to raise_error(GithubCB::AssetNotFound)
  end

  it 'returns a matching first-page asset without requesting more pages' do
    expect(Octokit::Client).to receive(:new).with(hash_including(login: 'example-user', access_token: 'example-token')).and_return(client)
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 1).once.and_return([release])

    expect(asset.asset_url(user: 'example-user', token: 'example-token')).to eq(download_url)
  end

  it 'uses JSON when the embedded Sawyer default cannot provide a serializer' do
    allow(Sawyer::Serializer).to receive(:any_json).and_raise(NameError, 'Yajl does not implement dump')
    allow(Octokit).to receive(:instance_variable_get).and_call_original
    allow(Octokit).to receive(:instance_variable_get).with(:@login).and_return('other-user')
    allow(Octokit).to receive(:instance_variable_get).with(:@access_token).and_return('other-token')
    allow(Octokit::Client).to receive(:new).and_wrap_original do |constructor, options|
      real_client = constructor.call(options)
      allow(real_client).to receive(:releases) do
        expect(real_client.login).to be_falsey
        expect(real_client.access_token).to be_falsey
        expect(real_client.agent.decode_body('{"version":"v1.2.3"}')).to eq(version: 'v1.2.3')
        [release]
      end
      real_client
    end

    expect(asset.asset_url({})).to eq(download_url)
  end

  it 'finds an older release on a later page' do
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 1).ordered.and_return([other_release])
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 2).ordered.and_return([release])

    expect(asset.asset_url({})).to eq(download_url)
  end

  it 'raises ReleaseNotFound after reaching an empty page' do
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 1).ordered.and_return([other_release])
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 2).ordered.and_return([])

    expect { asset.asset_url({}) }.to raise_error(GithubCB::ReleaseNotFound, 'release not found')
  end

  it 'raises AssetNotFound when the matching release has no matching asset' do
    allow(client).to receive(:releases).and_return([release])
    allow(assets_response).to receive(:data).and_return([])

    expect { asset.asset_url({}) }.to raise_error(GithubCB::AssetNotFound, 'asset not found')
  end

  it 'propagates errors from a later release page' do
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 1).ordered.and_return([other_release])
    expect(client).to receive(:releases).with(repository, per_page: 100, page: 2).ordered.and_raise(Octokit::Unauthorized)

    expect { asset.asset_url({}) }.to raise_error(Octokit::Unauthorized)
  end

  it 'does not discard an authenticated draft or prerelease returned by the API' do
    allow(release).to receive_messages(draft: true, prerelease: true)
    allow(client).to receive(:releases).and_return([release])

    expect(asset.asset_url(user: 'example-user', token: 'example-token')).to eq(download_url)
  end

  it 'keeps the cached asset if a forced refresh fails' do
    Dir.mktmpdir do |directory|
      path = File.join(directory, 'example.zip')
      File.write(path, 'cached')
      allow(asset).to receive(:asset_url).and_raise(GithubCB::AssetNotFound)

      expect { asset.download(path: path, force: true) }.to raise_error(GithubCB::AssetNotFound)
      expect(File.read(path)).to eq('cached')
    end
  end

  it 'honours the umask for new files and preserves permissions when replacing an asset' do
    allow(asset).to receive(:asset_url).and_return(download_url)
    allow(Net::HTTP).to receive(:Proxy).and_return(double(start: { 'location' => download_url }))
    allow(URI).to receive(:open).with(download_url).and_yield(StringIO.new('initial'))

    Dir.mktmpdir do |directory|
      path = File.join(directory, 'example.zip')
      asset.download(path: path)
      expect(File.stat(path).mode & 0o777).to eq(0o666 & ~File.umask)

      File.chmod(0o640, path)
      allow(URI).to receive(:open).with(download_url).and_yield(StringIO.new('replacement'))
      asset.download(path: path, force: true)
      expect(File.stat(path).mode & 0o777).to eq(0o640)
      expect(File.read(path)).to eq('replacement')
    end
  end
end

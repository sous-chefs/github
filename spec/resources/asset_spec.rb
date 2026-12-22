# frozen_string_literal: true

require 'spec_helper'
require_relative '../../libraries/github_asset'

describe 'github_asset' do
  step_into :github_asset
  platform 'ubuntu', '22.04'

  before do
    allow_any_instance_of(GithubCB::Asset).to receive(:downloaded?).and_return(true)
  end

  context 'with a cached asset' do
    recipe do
      github_asset 'example.zip' do
        repo 'example/project'
        release 'v1'
      end
    end

    it 'uses the cached file by default' do
      expect_any_instance_of(GithubCB::Asset).not_to receive(:download)
      chef_run
    end
  end

  context 'with a custom path' do
    recipe do
      github_asset 'example.zip' do
        repo 'example/project'
        release 'v1'
        path '/opt/releases/app-v1.zip'
        extract_to '/opt/example'
        action :extract
      end
    end

    it 'checks, downloads and extracts the same local file' do
      expect_any_instance_of(GithubCB::Asset).to receive(:downloaded?).with('/opt/releases/app-v1.zip').and_return(false)
      expect_any_instance_of(GithubCB::Asset).to receive(:download).with(hash_including(path: '/opt/releases/app-v1.zip'))
      expect(chef_run).to extract_archive_file('/opt/releases/app-v1.zip')
    end
  end

  context 'when deleting a custom download' do
    recipe do
      github_asset 'example.zip' do
        repo 'example/project'
        release 'v1'
        path '/opt/releases/app-v1.zip'
        action :delete
      end
    end

    it 'leaves the parent directory intact' do
      expect(chef_run).to delete_file('/opt/releases/app-v1.zip')
      expect(chef_run).not_to delete_directory('/opt/releases')
    end
  end

  context 'with force enabled' do
    recipe do
      github_asset 'example.zip' do
        repo 'example/project'
        release 'v1'
        force true
        extract_to '/opt/example'
        action :extract
      end
    end

    it 'downloads and extracts the asset again' do
      expect_any_instance_of(GithubCB::Asset).to receive(:download).with(hash_including(force: true))
      expect(chef_run).to extract_archive_file(GithubCB::Asset.asset_path('example/project', 'v1', 'example.zip')).with(overwrite: true)
    end
  end
end

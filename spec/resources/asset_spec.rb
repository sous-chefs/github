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

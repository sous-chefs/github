# frozen_string_literal: true

unified_mode true

default_action :download

property :file, String, name_property: true
property :path, String
property :release, String
property :ref, String
property :repo, String, required: true
property :github_user, String
property :github_token, String
property :owner, String
property :group, String
property :force, [true, false], default: false
property :extract_to, String, required: [:extract]

action :download do
  do_download
end

action :extract do
  do_download

  if new_resource.force || !::File.exist?(new_resource.extract_to)
    converge_by "extracting #{new_resource.file} to #{new_resource.extract_to}" do
      archive_file asset_path do
        destination new_resource.extract_to
        overwrite new_resource.force
        owner new_resource.owner
        group new_resource.group
      end
    end
  end
end

action :delete do
  validate_source!

  file asset_path do
    action :delete
  end
end

action_class do
  def validate_source!
    sources = [new_resource.release, new_resource.ref].compact
    raise ArgumentError, 'Specify exactly one of release or ref' unless sources.one? && !sources.first.empty?
  end

  def do_download
    validate_source!

    chef_gem 'octokit' do
      compile_time true
    end

    if new_resource.force || !asset.downloaded?(asset_path)
      converge_by "downloading #{new_resource.file} to #{asset_path}" do
        asset.download(
          user: new_resource.github_user,
          token: new_resource.github_token,
          force: new_resource.force,
          path: asset_path
        )
      end
    end
  end

  def asset
    GithubCB::Asset.new(new_resource.repo, name: new_resource.file, release: new_resource.release, ref: new_resource.ref)
  end

  def asset_path
    new_resource.path || asset.path
  end
end

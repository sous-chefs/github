# frozen_string_literal: true

require 'digest'
require 'net/http'
require 'open-uri'
require 'uri'
require 'tempfile'
require 'fileutils'
require_relative 'github_errors'

module GithubCB
  class Asset
    module JsonSerialization
      private

      def sawyer_options
        super.merge(serializer: Sawyer::Serializer.json)
      end
    end
    private_constant :JsonSerialization

    class << self
      def asset_cache
        ::File.join(Chef::Config[:file_cache_path], 'github_assets')
      end

      def asset_path(fqrn, tag, name)
        ::File.join(asset_cache, fqrn, tag, name)
      end

      def default_host
        @default_host ||= 'https://github.com'
      end
    end

    attr_reader :fqrn
    attr_reader :organization
    attr_reader :repo
    attr_reader :tag_name
    attr_reader :name
    attr_reader :host

    def initialize(fqrn, options = {})
      @fqrn                = fqrn
      @organization, @repo = fqrn.split('/')
      @tag_name            = options[:release]
      @ref                 = options[:ref]
      @name                = options[:name]
      @host                = options[:host] ||= self.class.default_host
      return unless @ref

      raise ArgumentError, 'Expected owner/repository' unless fqrn.match?(%r{\A[\w.-]+/[\w.-]+\z}) && (fqrn.split('/') & %w(. ..)).empty?
      raise ArgumentError, 'Expected a relative repository file' if name.empty? || name.include?('\\') || (name.split('/', -1) & ['', '.', '..']).any?
    end

    def path
      return self.class.asset_path(fqrn, tag_name, name) unless @ref

      key = Digest::SHA256.hexdigest([fqrn, @ref, name].join("\0"))
      ::File.join(Chef::Config[:file_cache_path], 'github_files', key, ::File.basename(name))
    end

    def client_for(options)
      require 'octokit'

      # Some embedded Ruby runtimes expose Yajl without Sawyer's dump/load API.
      Octokit::Client.new(
        login: options[:user] || false,
        access_token: options[:token] || false,
        connection_options: Octokit.connection_options.dup
      ).extend(JsonSerialization)
    end
    private :client_for

    def asset_url(options)
      client = client_for(options)
      page = 1
      release = nil
      loop do
        releases = client.releases(fqrn, per_page: 100, page: page)
        release = releases.find { |r| r.tag_name == tag_name }
        break if release || releases.empty?

        page += 1
      end

      raise GithubCB::ReleaseNotFound, 'release not found' if release.nil?

      asset = release.rels[:assets].get.data.find do |a|
        a.name == name
      end

      raise GithubCB::AssetNotFound, 'asset not found' if asset.nil?

      asset.rels[:self].href
    end

    # @option options [String] :path
    # @option options [String] :user
    # @option options [String] :token
    # @option options [Boolean] :force
    def download(options = {})
      return false if !options[:force] && downloaded?(options[:path])

      location = @ref ? repository_file_url(options) : release_download_url(options)

      directory = ::File.dirname(options[:path])
      FileUtils.mkdir_p(directory)
      Tempfile.create('github-asset', directory) do |file|
        file.binmode
        URI.open(location) { |source| IO.copy_stream(source, file) }
        # Keep the original file mode or honour the process umask on first download.
        mode = ::File.exist?(options[:path]) ? ::File.stat(options[:path]).mode & 0o777 : 0o666 & ~::File.umask
        file.chmod(mode)
        file.close
        ::File.rename(file.path, options[:path])
      end
      true
    rescue OpenURI::HTTPError => ex
      case ex.message
      when /406 Not Acceptable/
        raise GithubCB::AuthenticationError
      else
        raise ex
      end
    end

    def downloaded?(path)
      ::File.exist?(path)
    end

    private

    def repository_file_url(options)
      escaped_path = name.split('/').map { |part| URI.encode_www_form_component(part).gsub('+', '%20') }.join('/')
      file = client_for(options).contents(fqrn, path: escaped_path, ref: @ref)
      unless file.respond_to?(:download_url) && file.download_url && file.type == 'file'
        raise GithubCB::AssetNotFound, 'repository file not found'
      end

      location = URI.parse(file.download_url)
      raise GithubCB::AssetNotFound, 'expected an HTTPS download URL' unless location.is_a?(URI::HTTPS) && location.host

      file.download_url
    rescue URI::InvalidURIError
      raise GithubCB::AssetNotFound, 'expected an HTTPS download URL'
    end

    def release_download_url(options)
      proxy_uri = ENV['https_proxy'] ? URI.parse(ENV['https_proxy']) : URI('')
      proxy_uri = URI.parse(ENV['HTTPS_PROXY']) if ENV['HTTPS_PROXY']
      p_user, p_pass = proxy_uri.userinfo.split(':') if proxy_uri.userinfo
      uri = URI(asset_url(options))
      res = Net::HTTP::Proxy(proxy_uri.host, proxy_uri.port, p_user, p_pass).start(uri.hostname, uri.port, use_ssl: true) do |http|
        req                  = Net::HTTP::Get.new(uri.to_s)
        req['Authorization'] = "token #{options[:token]}" unless options[:token].nil?
        req['Accept']        = 'application/octet-stream'

        http.request(req)
      end
      res['location']
    end
  end
end

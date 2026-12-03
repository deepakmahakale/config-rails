# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "json"
require "open3"
require "fileutils"
require "active_support"
require "active_support/encrypted_configuration"

class IntegrationTest < Minitest::Test
  LIB = File.expand_path("../lib", __dir__)

  def setup
    @root = Dir.mktmpdir("config-rails")
    FileUtils.mkdir_p(File.join(@root, "config/settings"))
    File.write(File.join(@root, "config.ru"), "")
  end

  def teardown
    FileUtils.rm_rf(@root)
  end

  def write(path, content)
    full = File.join(@root, path)
    FileUtils.mkdir_p(File.dirname(full))
    File.write(full, content)
  end

  # Encrypts +hash+ (as YAML) to +path+ with a fresh key written to +key_path+.
  def write_credentials(hash = nil, path: "config/credentials.yml.enc", key_path: "config/master.key", **values)
    hash ||= values
    key = ActiveSupport::EncryptedConfiguration.generate_key
    write(key_path, key)
    ActiveSupport::EncryptedConfiguration.new(
      config_path: File.join(@root, path), key_path: File.join(@root, key_path),
      env_key: "UNUSED", raise_if_missing_key: true
    ).write(hash.to_yaml)
    key
  end

  # Boots a Rails app in a subprocess, evaluates +script+ after initialize!
  # and returns its JSON output.
  def boot(script = "Settings.to_h", app_config: "", env: {}, rails_env: "test")
    write("config/application.rb", <<~RUBY)
      require "rails"
      require "config-rails"

      module Dummy
        class Application < Rails::Application
          config.eager_load = false
          config.logger = Logger.new(nil)
          #{app_config}
        end
      end
    RUBY
    write("boot.rb", <<~RUBY)
      require_relative "config/application"
      Dummy::Application.initialize!
      puts JSON.generate(begin; #{script}; end)
    RUBY

    env = { "RAILS_ENV" => rails_env, "SECRET_KEY_BASE_DUMMY" => "1",
            "RAILS_MASTER_KEY" => nil,
            "BUNDLE_GEMFILE" => File.expand_path(ENV.fetch("BUNDLE_GEMFILE", "Gemfile"), File.expand_path("..", __dir__)) }.merge(env)
    out, err, status = Open3.capture3(env, RbConfig.ruby, "-rbundler/setup", "-I", LIB, "boot.rb", chdir: @root)
    assert status.success?, "app failed to boot:\n#{err}"
    JSON.parse(out.lines.last)
  end

  def boot_error(**kwargs)
    boot(**kwargs)
  rescue Minitest::Assertion => e
    e.message
  end
end

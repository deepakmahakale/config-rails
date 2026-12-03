# frozen_string_literal: true

require "test_helper"

class ConfigRailsTest < IntegrationTest
  def test_credentials_are_deep_merged_over_yaml
    write "config/settings.yml", { "api" => { "url" => "https://example.com", "key" => "from-yaml" }, "name" => "app" }.to_yaml
    write_credentials(api: { key: "from-credentials" }, secret: "s3cr3t")

    assert_equal(
      { "api" => { "url" => "https://example.com", "key" => "from-credentials" }, "name" => "app", "secret" => "s3cr3t" },
      boot
    )
  end

  def test_credentials_override_environment_and_local_yaml
    write "config/settings/test.yml", { "a" => "env-yaml" }.to_yaml
    write "config/settings/test.local.yml", { "a" => "local-yaml" }.to_yaml
    write_credentials(a: "credentials")

    assert_equal "credentials", boot("Settings.a")
  end

  def test_env_overrides_credentials_when_use_env_is_enabled
    write "config/initializers/config.rb", "Config.setup { |c| c.use_env = true }"
    write_credentials(api: { key: "from-credentials" })

    assert_equal "from-env", boot("Settings.api.key", env: { "Settings.api.key" => "from-env" })
  end

  def test_can_be_disabled
    write "config/settings.yml", { "a" => "yaml" }.to_yaml
    write "config/initializers/config.rb", "Config.setup { |c| c.use_rails_credentials = false }"
    write_credentials(a: "credentials", b: "credentials")

    assert_equal({ "a" => "yaml" }, boot)
  end

  def test_missing_key_falls_back_to_yaml
    write "config/settings.yml", { "a" => "yaml" }.to_yaml
    write_credentials(a: "credentials")
    File.delete(File.join(@root, "config/master.key"))

    assert_equal({ "a" => "yaml" }, boot)
  end

  def test_require_master_key_is_honoured
    write_credentials(a: "credentials")
    File.delete(File.join(@root, "config/master.key"))

    assert_match(/MissingKeyError/, boot_error(app_config: "config.require_master_key = true"))
  end

  def test_rails_master_key_env
    key = write_credentials(a: "credentials")
    File.delete(File.join(@root, "config/master.key"))

    assert_equal "credentials", boot("Settings.a", env: { "RAILS_MASTER_KEY" => key })
  end

  def test_per_environment_credentials
    write_credentials({ a: "global" })
    write_credentials({ a: "production" }, path: "config/credentials/production.yml.enc", key_path: "config/credentials/production.key")

    assert_equal "production", boot("Settings.a", rails_env: "production")
    assert_equal "global", boot("Settings.a", rails_env: "development")
  end

  def test_credentials_paths_set_in_application_rb_are_honoured
    write_credentials({ a: "default" })
    write_credentials({ a: "custom" }, path: "config/custom.yml.enc", key_path: "config/custom.key")

    result = boot("[Settings.a, Rails.application.credentials.a]", app_config: <<~RUBY)
      config.credentials.content_path = root.join("config/custom.yml.enc")
      config.credentials.key_path = root.join("config/custom.key")
    RUBY
    assert_equal %w[custom custom], result
  end

  def test_reload_picks_up_edited_credentials
    write_credentials(a: "before")
    script = <<~RUBY
      before = Settings.a
      Rails.application.encrypted("config/credentials.yml.enc").write({ "a" => "after" }.to_yaml)
      Settings.reload!
      [before, Settings.a]
    RUBY

    assert_equal %w[before after], boot(script)
  end

  def test_heroku_task_does_not_export_credentials
    write "config/settings.local.yml", { "a" => "local" }.to_yaml
    write_credentials(secret: "credentials")
    # config's Heroku integration calls a bare `Rails.root`, which resolves to
    # Config::Integrations::Rails; point it at the app so #vars can run.
    script = <<~RUBY
      Config::Integrations::Rails.define_singleton_method(:root) { ::Rails.root }
      heroku = Config::Integrations::Heroku.new(nil)
      heroku.define_singleton_method(:environment) { "test" }
      [heroku.vars.strip, Config.use_rails_credentials]
    RUBY

    assert_equal ["Settings.a=local", true], boot(script)
  end

  def test_plain_load_files_is_untouched
    write "config/other.yml", { "x" => 1 }.to_yaml
    write_credentials(a: "credentials")

    assert_equal({ "x" => 1 }, boot("Config.load_files(Rails.root.join('config/other.yml')).to_h"))
  end
end

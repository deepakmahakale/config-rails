# frozen_string_literal: true

require "config"
require "config/integrations/heroku"
require "config/rails_credentials/version"
require "config/sources/rails_credentials_source"

module Config
  extend Config::Configuration.new(use_rails_credentials: true)

  module RailsCredentials
    # Adds Rails credentials as a source of the Settings constant, after the
    # YAML files and extra_sources and before ENV (when Config.use_env is on).
    module LoadAndSetSettings
      def load_and_set_settings(*sources)
        return super unless Config.use_rails_credentials && RailsCredentials.rails_app?

        super(*sources, Config::Sources::RailsCredentialsSource.new)
      end
    end

    # `rake config:heroku` copies Settings into Heroku config vars and prints
    # them. It is meant to copy only *.local.yml, so keep credentials out.
    module HerokuVars
      def vars
        enabled = Config.use_rails_credentials
        Config.use_rails_credentials = false
        super
      ensure
        Config.use_rails_credentials = enabled
      end
    end

    def self.rails_app?
      defined?(::Rails) && ::Rails.respond_to?(:application) && !::Rails.application.nil?
    end
  end

  singleton_class.prepend RailsCredentials::LoadAndSetSettings
  Integrations::Heroku.prepend RailsCredentials::HerokuVars
end

require "config/rails_credentials/railtie" if defined?(::Rails::Railtie)

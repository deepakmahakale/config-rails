require "config"
require "config/rails_credentials/version"
require "config/sources/rails_credentials_source"

module Config
  extend Config::Configuration.new(use_rails_credentials: true)

  module RailsCredentials
    # Adds Rails credentials as a source of the Settings constant, after the
    # YAML files and before ENV (when Config.use_env is on), so:
    #
    #   settings.yml < settings/<env>.yml < *.local.yml < credentials < ENV
    module LoadAndSetSettings
      def load_and_set_settings(*sources)
        return super unless Config.use_rails_credentials && RailsCredentials.rails_app?

        super(*sources, Config::Sources::RailsCredentialsSource.new)
      end
    end

    def self.rails_app?
      defined?(::Rails) && ::Rails.respond_to?(:application) && !::Rails.application.nil?
    end
  end

  singleton_class.prepend RailsCredentials::LoadAndSetSettings
end

require "config/rails_credentials/railtie" if defined?(::Rails::Railtie)

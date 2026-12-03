# frozen_string_literal: true

module Config
  module RailsCredentials
    class Railtie < ::Rails::Railtie
      # Config builds Settings in before_configuration, i.e. before the body of
      # config/application.rb and config/environments/*.rb have run. Rebuild it
      # once they have, so custom config.credentials paths and
      # config.require_master_key are honoured.
      config.before_initialize do
        ::Config.reload! if ::Config.use_rails_credentials
      end
    end
  end
end

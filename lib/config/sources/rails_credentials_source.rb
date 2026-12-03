# frozen_string_literal: true

require "active_support/core_ext/hash/keys"

module Config
  module Sources
    class RailsCredentialsSource
      # Credentials are decrypted on every load, so Settings.reload! (and the
      # per-request reload in development) picks up edited credentials.
      #
      # Keys are stringified to match the YAML and ENV sources; otherwise
      # DeepMerge treats :foo and "foo" as different keys.
      def load
        credentials.config.deep_stringify_keys
      end

      private

      # Deliberately not Rails.application.credentials: that is memoized, and
      # this runs before config/application.rb, so memoizing here would pin the
      # credentials before the app gets a chance to configure them.
      def credentials
        app = ::Rails.application
        app.encrypted(app.config.credentials.content_path, key_path: app.config.credentials.key_path)
      end
    end
  end
end

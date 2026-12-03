# frozen_string_literal: true

require_relative "lib/config/rails_credentials/version"

Gem::Specification.new do |s|
  s.name        = "config-rails"
  s.version     = Config::RailsCredentials::VERSION
  s.authors     = ["Deepak Mahakale"]
  s.email       = ["deepakmahakale@gmail.com"]
  s.summary     = "Merge Rails encrypted credentials into the config gem's Settings"
  s.description = "A small patch for the config gem (rubyconfig/config) that adds " \
                  "Rails.application.credentials as a Settings source, so Settings.x.y " \
                  "reads from settings YAML files and Rails credentials alike."
  s.homepage    = "https://github.com/deepakmahakale/config-rails"
  s.license     = "MIT"

  s.metadata = {
    "source_code_uri" => s.homepage,
    "changelog_uri" => "#{s.homepage}/blob/master/CHANGELOG.md",
    "bug_tracker_uri" => "#{s.homepage}/issues",
    "rubygems_mfa_required" => "true"
  }

  s.files = Dir["lib/**/*.rb", "README.md", "LICENSE.txt", "CHANGELOG.md"]
  s.require_paths = ["lib"]

  s.required_ruby_version = ">= 3.1"

  s.add_dependency "config", ">= 5.0", "< 6"
  s.add_dependency "railties", ">= 7.1"
end

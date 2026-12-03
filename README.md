# config-rails

[![Gem Version](https://badge.fury.io/rb/config-rails.svg)](https://badge.fury.io/rb/config-rails)
[![CI](https://github.com/deepakmahakale/config-rails/actions/workflows/ci.yml/badge.svg)](https://github.com/deepakmahakale/config-rails/actions/workflows/ci.yml)

Rails encrypted credentials support for the [config](https://github.com/rubyconfig/config) gem.

`Settings` is loaded from your YAML files as usual, with `Rails.application.credentials` merged on top.
See [rubyconfig/config#68](https://github.com/rubyconfig/config/issues/68).

## Installation

Add the gem alongside `config`:

```ruby
gem "config"
gem "config-rails"
```

## Usage

Keep defaults in YAML and secrets in credentials:

```yaml
# config/settings.yml
stripe:
  api_base: https://api.stripe.com
  secret_key: ~
```

```yaml
# bin/rails credentials:edit
stripe:
  secret_key: sk_live_123
```

```ruby
Settings.stripe.api_base   # => "https://api.stripe.com"
Settings.stripe.secret_key # => "sk_live_123"
```

Sources are deep-merged in the following order, later ones taking precedence:

1. `config/settings.yml`
2. `config/settings/<env>.yml`, `config/environments/<env>.yml`
3. `*.local.yml`
4. `Config.extra_sources`
5. Rails credentials
6. `ENV`, when `Config.use_env` is enabled

Credentials are resolved the same way Rails resolves them, including per-environment files,
`RAILS_MASTER_KEY`, custom `config.credentials` paths and `config.require_master_key`.
If no key is available, credentials are skipped, unless `require_master_key` is set, in which case boot fails.

`Settings.reload!` re-reads the credentials, as does the per-request reload in development.

## Configuration

To disable credentials loading:

```ruby
# config/initializers/config.rb
Config.setup do |config|
  config.use_rails_credentials = false
end
```

## Caveats

`Settings` is first built before `config/application.rb` runs, and rebuilt once the application and environment
configuration have loaded. Code in `config/application.rb` that reads `Settings` therefore sees credentials from
the default location, not from a custom `config.credentials.content_path`.

## Compatibility

Ruby 3.1+, Rails 7.1+, config 5.x.

## Development

```sh
bundle install
bundle exec rake test
```

To test against a specific Rails version:

```sh
BUNDLE_GEMFILE=gemfiles/rails_7_2.gemfile bundle install
BUNDLE_GEMFILE=gemfiles/rails_7_2.gemfile bundle exec rake test
```

## License

Released under the [MIT License](LICENSE.txt).

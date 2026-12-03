# config-rails

[![Gem Version](https://badge.fury.io/rb/config-rails.svg)](https://badge.fury.io/rb/config-rails)
[![CI](https://github.com/deepakmahakale/config-rails/actions/workflows/ci.yml/badge.svg)](https://github.com/deepakmahakale/config-rails/actions/workflows/ci.yml)

Adds Rails encrypted credentials to the [config](https://github.com/rubyconfig/config) gem's `Settings`
([rubyconfig/config#68](https://github.com/rubyconfig/config/issues/68)).

Keep using `Settings.x.y`. Values come from your settings YAML files as before, plus `Rails.application.credentials`.

## Installation

```ruby
gem "config"
gem "config-rails"
```

There is nothing else to set up.

## Precedence

Later sources win, deep-merged:

```
config/settings.yml
config/settings/<env>.yml
config/environments/<env>.yml
*.local.yml
Config.extra_sources
Rails credentials            <- added by this gem
ENV (when Config.use_env)
```

So you can keep defaults in YAML and put only the secrets in credentials:

```yaml
# config/settings.yml
stripe:
  api_base: https://api.stripe.com
  secret_key: ~
```

```yaml
# bin/rails credentials:edit
stripe:
  secret_key: sk_live_...
```

```ruby
Settings.stripe.api_base   # => "https://api.stripe.com"
Settings.stripe.secret_key # => "sk_live_..."
```

Credentials are read the same way Rails reads them. This covers per-environment files
(`config/credentials/<env>.yml.enc`), `RAILS_MASTER_KEY`, `config.credentials.content_path` / `key_path`,
and `config.require_master_key`. If no key is available, `Settings` holds only the YAML values, unless
`require_master_key` is set, in which case it raises.

## Disabling

```ruby
# config/initializers/config.rb
Config.setup do |config|
  config.use_rails_credentials = false
end
```

## How it works

This gem is a small patch on top of `config`:

* `Config.load_and_set_settings` (which builds the `Settings` constant) gets an extra source,
  `Config::Sources::RailsCredentialsSource`. `Config.load_files` is left alone.
* The source decrypts the credentials again on every load, so `Settings.reload!`, and the per-request
  reload in development, pick up edits.
* It does **not** call `Rails.application.credentials`, because that method caches its result. `config` builds
  `Settings` before `config/application.rb` runs. Reading that method at that point would cache the credentials
  before your app could change their path, which is the "eager loads credentials" problem reported in #68.
* `Settings` is rebuilt once in `before_initialize`, after `config/application.rb` and
  `config/environments/*.rb` have run, so settings made there (custom paths, `require_master_key`) are picked up.

Caveat: if `config/application.rb` itself reads `Settings`, it sees the credentials from the default path,
because your overrides have not run yet at that point.

## Development

```
bundle install
bundle exec rake test
```

## License

MIT

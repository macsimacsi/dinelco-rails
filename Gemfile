# frozen_string_literal: true

source "https://rubygems.org"

gemspec

gem "actionpack", ENV.fetch("RAILS_VERSION", ">= 7.1")
# json 3 rompe ActiveSupport 7.1 y 8.0 ("unknown keyword: quirks_mode").
gem "json", "< 3" if ENV.fetch("RAILS_VERSION", "").match?(/7\.1|8\.0/)
gem "kramdown", require: false
gem "kramdown-parser-gfm", require: false
gem "minitest", "~> 5.20"
gem "rack-test"
gem "railties", ENV.fetch("RAILS_VERSION", ">= 7.1")
gem "rake"
gem "rouge", require: false
gem "rubocop", require: false
gem "webmock"

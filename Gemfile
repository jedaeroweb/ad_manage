source "https://rubygems.org"

gem "rails", "~> 8.1.4", ">= 8.1.4.1"

# 에셋: bootstrap gem 의 SCSS 를 쓰므로 sprockets 를 유지한다
gem "sprockets-rails"
gem "dartsass-sprockets"
gem "bootstrap", "~> 5.3.1"

gem "sqlite3", ">= 2.1"
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"

# has_secure_password (관리자 비밀번호)
gem "bcrypt", "~> 3.1.7"

# Ruby 3.4 부터 기본 gem 에서 빠졌다 (관리자 CSV 내보내기)
gem "csv"

gem "tzinfo-data", platforms: %i[ windows jruby ]
gem "bootsnap", require: false

gem "cancancan"
gem "kaminari"
gem "carrierwave", "~> 3.1"
# CarrierWave 가 ImageMagick 보안 정책을 먼저 걸고 불러온다 (include CarrierWave::RMagick)
gem "rmagick", require: false

# 사이트맵 (config/sitemap.rb). 배포할 때 public/sitemap.xml 을 만든다
gem "sitemap_generator"

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
end

group :development do
  gem "web-console"

  # Capistrano
  gem "capistrano"
  gem "capistrano-rbenv"
  gem "capistrano-bundler"
  gem "capistrano-passenger"
  gem "capistrano-rails"
end

group :test do
  gem "capybara"
  gem "selenium-webdriver"
end

group :production do
  gem "asset_sync"
  gem "fog-azure-rm", git: "https://github.com/sleepinglion/fog-azure-rm"
  gem "mysql2"
  gem "redis", "~> 5.0"
  gem "redis-actionpack", "~> 5.3" # Redis 세션 저장소
  gem "dotenv-rails"
end

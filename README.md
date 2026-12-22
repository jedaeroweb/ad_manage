# Ad Manage – Open Source Ad Management & Rewarded Advertising Platform (Ruby on Rails 8)

[![Ruby on Rails](https://img.shields.io/badge/Rails-8.1-CC0000?logo=rubyonrails&logoColor=white)](https://rubyonrails.org/)
[![Ruby](https://img.shields.io/badge/Ruby-3.3-CC342D?logo=ruby&logoColor=white)](https://www.ruby-lang.org/)
[![Bootstrap](https://img.shields.io/badge/Bootstrap-5.3-7952B3?logo=bootstrap&logoColor=white)](https://getbootstrap.com/)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](license.txt)

**Ad Manage** is a self-hosted **ad management system** and **rewarded ads (get-paid-to) platform** built with **Ruby on Rails 8**, Hotwire and Bootstrap 5. Advertisers' campaigns are scheduled and targeted from an admin dashboard, and members earn **reward points** for viewing ads, which they can spend in a point store, play on a roulette, or request as a cash payout.

> 🇰🇷 **한국어 요약:** Ruby on Rails 8로 만든 오픈소스 **광고 관리 시스템 / 리워드 광고(앱테크) 플랫폼**입니다. 광고 등록·일정·타겟팅, 포인트 적립, 룰렛, 출석체크, 포인트 상점, 현금전환과 관리자 페이지를 제공합니다. [한국어 안내 보기](#한국어-안내)

## Table of Contents

- [Features](#features)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Running Tests](#running-tests)
- [Configuration](#configuration)
- [Deployment](#deployment)
- [Project Structure](#project-structure)
- [한국어 안내](#한국어-안내)
- [Contributing](#contributing)
- [License](#license)

## Features

### Ad campaign management

- Banner, call, full-screen (interstitial) and app-install ad types
- Campaign schedules with start, end and expiry times
- Audience targeting data: interests, occupation, gender, marital status, age group, vehicle and region
- Sponsors (advertisers), agents, creatives and campaign priority
- Total and daily view limits, with a configurable reward per view
- Ad event logs and daily statistics records

### Rewards and member engagement

- **Reward points** – members are paid once per ad, with a full point history
- **Roulette game** – configurable odds, daily win limits and consolation prizes; results are decided on the server
- **Daily attendance check** – consecutive-day streaks and event prizes
- **Point store** – exchange points for goods, with stock and order tracking
- **Cash-out requests** – convert points to a bank payout request
- Sign-up, login by username or email, password reset, profile page and account withdrawal
- Notices and FAQ

### Admin dashboard

- CRUD screens for 68 database tables, generated from a single registry ([`admin_resource.rb`](app/models/admin_resource.rb))
- Search and **CSV export**
- Role-based access control: administrator, operator, sub-operator, ad manager, store manager, customer support, reader and sponsor
- Login history and admin action logs
- Quiz and survey data management

### User interface

- Multilingual member site: **English, Korean, Japanese and Simplified Chinese** (the admin dashboard is in Korean)
- Light and dark themes
- Bootstrap 5 with Turbo and Stimulus; import maps, so no JavaScript bundler is needed

## Tech Stack

| Area | Technology |
| --- | --- |
| Backend | Ruby 3.3, Ruby on Rails 8.1, Puma |
| Frontend | Hotwire (Turbo, Stimulus), Bootstrap 5.3, Sass, import maps |
| Database | SQLite by default; the `mysql2` gem is included for production |
| Authorization | CanCanCan |
| File uploads | CarrierWave, RMagick (ImageMagick) |
| Pagination | Kaminari |
| Production services | Redis (cache and sessions), Azure Blob Storage (assets and uploads) |
| Deployment | Capistrano, Passenger |

## Getting Started

### Prerequisites

- Ruby 3.3 and Bundler
- SQLite 3
- ImageMagick, including its development headers (needed by RMagick)

### Installation

```bash
git clone https://github.com/jedaeroweb/ad_manage.git
cd ad_manage

# Skip production-only gems (MySQL, Redis, Azure)
bundle config set --local without production
bundle install

# Create the database, run migrations and load sample data
bin/rails db:prepare

bin/rails server
```

| Page | URL |
| --- | --- |
| Member site | <http://localhost:3000> |
| Member site in English | <http://localhost:3000/?locale=en> |
| Admin dashboard | <http://localhost:3000/admins/login> |

### Sample accounts

| Role | Login | Password |
| --- | --- | --- |
| Administrator | `admin@jedaeroweb.co.kr` | `a12345` |
| Member | `user1` | `123456` |

> ⚠️ **Change the administrator password before going live.** `db:seed` creates the administrator account in production too. Sample members and ads are created in production only in [demo mode](#demo-mode).

### Demo mode

Set `DEMO=true` to pre-fill the member and admin login forms, so visitors only need to press the login button.

In production, set it in `.env` (copy [`.env.example`](.env.example)). The `.env` file is loaded only in production, so in development pass the variable directly:

```bash
DEMO=true bin/rails server
```

The sample accounts are used by default. Set `DEMO_USER_LOGIN`, `DEMO_USER_PASSWORD`, `DEMO_ADMIN_LOGIN` and `DEMO_ADMIN_PASSWORD` to use others. Restart the server after changing them. To load the sample members and ads in production, run `DEMO=true RAILS_ENV=production bin/rails db:seed`; it refuses if real members already exist.

> ⚠️ Demo mode shows the passwords to every visitor. Do not enable it on a site with real member data.

## Running Tests

```bash
bin/rails test
```

## Configuration

Production settings are read from environment variables, which can be kept in a `.env` file (see [`.env.example`](.env.example)).

| Variable | Purpose |
| --- | --- |
| `DEMO` | `true` pre-fills the login forms ([demo mode](#demo-mode)) |
| `ADSENSE_CLIENT`, `ADSENSE_SLOT` | Google AdSense publisher ID (`ca-pub-...`) and ad unit ID. When both are set, an ad is shown below the member site header and `/ads.txt` is served |
| `RAILS_MASTER_KEY` | Decrypts Rails credentials (or use `config/master.key`) |
| `APP_HOST` | Host name used in email links |
| `DOMAIN_NAME` | Session cookie domain |
| `REDIS_CACHE_URL`, `REDIS_SESSION_URL` | Redis cache and session store |
| `FOG_PROVIDER`, `FOG_DIRECTORY` | Cloud storage provider and container |
| `AZURE_STORAGE_ACCOUNT_NAME`, `AZURE_STORAGE_ACCESS_KEY` | Azure Blob Storage credentials |
| `SMTP_ADDRESS`, `SMTP_PORT`, `SMTP_USERNAME`, `SMTP_PASSWORD` | Outgoing mail server |
| `MAILER_SENDER` | Sender address for outgoing mail |

The database is configured in [`config/database.yml`](config/database.yml).

## Deployment

Deployment uses Capistrano and releases the `main` branch. Set your own repository and server in [`config/deploy.rb`](config/deploy.rb) and [`config/deploy/production.rb`](config/deploy/production.rb), then run:

```bash
bundle exec cap production deploy
```

## Project Structure

```text
app/
├── controllers/        Member site: ads, roulette, store, points, attendance
│   └── admin/          Admin dashboard
├── models/             Ads, targeting, points, store, roulette, quizzes, roles
│   ├── admin_resource.rb   Tables shown in the admin dashboard
│   └── admin_ability.rb    Permissions for each admin role
├── javascript/         Stimulus controllers
└── uploaders/          CarrierWave image uploaders
config/locales/         Korean, English, Japanese and Chinese translations
db/seeds.rb             Base data and sample data
```

## 한국어 안내

**Ad Manage**는 Ruby on Rails 8 기반의 오픈소스 광고 관리 시스템이자 리워드 광고 플랫폼입니다.

- **광고 관리:** 배너·전화·전면·앱 광고, 노출 일정, 타겟팅, 광고주, 목표 수량과 보상 설정
- **회원 서비스:** 광고 보기 포인트 적립, 룰렛, 출석체크, 포인트 상점, 현금전환 신청
- **관리자:** 역할별 권한, 검색, CSV 내보내기, 로그인·작업 기록
- **다국어:** 한국어, 영어, 일본어, 중국어(간체)

설치 방법은 [Getting Started](#getting-started)를 참고하세요. 운영 환경에서는 기본 관리자 비밀번호를 반드시 변경해야 합니다.

## Contributing

Bug reports and pull requests are welcome on [GitHub Issues](https://github.com/jedaeroweb/ad_manage/issues). Please open pull requests against the `main` branch.

## License

Released under the [MIT License](license.txt).

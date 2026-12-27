Rails.application.routes.draw do
  root :to => 'home#index'

  # 로드밸런서·모니터링용 상태 확인
  get 'up' => 'rails/health#show', :as => :rails_health_check

  # 검색엔진용
  get '/robots.txt' => 'sitemaps#robots', :format => false
  get '/ads.txt' => 'sitemaps#ads', :format => false
  # /sitemap.xml 은 배포할 때 만드는 public 의 파일이다 (config/sitemap.rb). 예전 주소로 와도 찾게 한다
  get '/sitemap.xml.gz' => redirect('/sitemap.xml'), :format => false

  # 관리자 로그인과 본인 정보 수정
  get '/admins/login' => 'admins/sessions#new', :as => :new_admin_session
  post '/admins/login' => 'admins/sessions#create', :as => :admin_session
  delete '/admins/logout' => 'admins/sessions#destroy', :as => :destroy_admin_session
  resource :admin_profile, :path => 'admins', :controller => 'admins/profiles', :only => [:edit, :update]

  # 회원
  get '/login' => 'users/sessions#new', :as => :new_user_session
  post '/login' => 'users/sessions#create', :as => :user_session
  delete '/logout' => 'users/sessions#destroy', :as => :destroy_user_session
  get '/signup' => 'users/registrations#new', :as => :new_user_registration
  post '/signup' => 'users/registrations#create', :as => :user_registration

  resources :ads, :only => [:index, :show] do
    post :reward, :on => :member
  end
  get '/roulette' => 'roulette#index', :as => :roulette
  post '/roulette' => 'roulette#create'
  resources :store_goods, :only => [:index, :show]
  resources :store_orders, :only => [:index, :create]
  resources :cash_requests, :only => [:index, :create]
  resources :points, :only => :index
  resource :mypage, :only => [:show, :edit, :update] do
    patch :password
    get :withdraw
    delete :withdraw, :action => :destroy
  end
  # 비밀번호 찾기: new/create 로 메일을 보내고, 메일의 링크가 edit/update 를 연다
  resource :password_reset, :only => [:new, :create, :edit, :update]
  resource :attendance, :only => [:show, :create]
  # 공개 게시판은 보기만 한다. 등록·수정·삭제는 관리자 화면에서 한다
  resources :notices, :only => [:index, :show]
  resources :faqs, :only => :index

  # 관리자
  namespace :admin do
    get '/' => 'home#index'

    get '/no_auth', :to=> 'home#no_auth'
    resources :stats

    # DB 테이블 관리 화면 (목록은 app/models/admin_resource.rb)
    AdminResource.all.each do |resource|
      resources resource.key, controller: 'resources', only: resource.actions, defaults: { resource: resource.key } do
        patch :toggle_enable, on: :member if resource.allow?(:update)
      end
    end
  end
end

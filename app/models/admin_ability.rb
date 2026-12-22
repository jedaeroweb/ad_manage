class AdminAbility
  include CanCan::Ability

  # 관리자 계정·권한·기록은 administrator 만 다룬다
  ADMIN_ONLY = [Admin, AdminPicture, AdminLoginLog, AdminActionLog, Role, RoleAdmin, AdminSession].freeze

  def initialize(admin)
    # 삭제 권한(:delete)이 컨트롤러의 destroy 액션에도 적용되게 한다
    alias_action :destroy, to: :delete

    if admin
      can :read, Home

      if admin.role? :administrator
        can :manage, :all
      elsif admin.role? :operator
        can :manage, :all
        cannot :delete, [AdType,AdFileType,AdLog,AdLogType,Address,AddressSection,Bank,Target,TargetType,PointType,RequestSetting,RequestType,StoreGood]
        cannot :manage, ADMIN_ONLY
      elsif admin.role? :sub_operator
        can :read, :all
        can :update,  [Ad,AdType,AdFileType,AdLogType,Address,AddressSection,Bank,Request,Target,TargetType,PointType,RequestSetting,RequestType,StoreGood,Sponsor,User]
        cannot :manage, ADMIN_ONLY
      elsif admin.role? :ad_manager
        can :manage, [Ad,AdSchedule,AdState,AdOption,AdMemo,AdFileType,AdFile,Sponsor,AdTarget,AdTargetAddress,AdTargetCid]
        cannot :manage, ADMIN_ONLY
      elsif admin.role? :store_manager
        can :manage, [StoreGood,StoreOrder,StoreGoodPicture]
        cannot :manage, ADMIN_ONLY
      elsif admin.role? :cs_manager
        can :read,[User,UserLoginLog,Point,Request,Message]
      elsif admin.role? :reader
        can :read, :all
        cannot :manage, ADMIN_ONLY
      elsif admin.role? :sponsor
        can :read, [Stat]
        cannot :manage, ADMIN_ONLY
      end
    else
      cannot :manage, :all
    end
  end
end
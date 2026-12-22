class RoulettePlay < ActiveRecord::Base
  #  attr_accessible :id, :user_id, :roulette_setting_id, :point_id, :client_ip
  validates_presence_of :user_id, :point_id, :client_ip
  validates :user_id, :numericality => { :only_integer => true }
  validates :point_id, :numericality => { :only_integer => true }   
  validates :amount, :numericality => { :only_integer => true }
  belongs_to :point
  belongs_to :user
  belongs_to :roulette_setting, :optional => true
  has_many :roulette_plays_roulette_present, :dependent=>:destroy  
  has_many :roulette_present, :through => :roulette_plays_roulette_present

  CONSOLATION = '연속꽝 보상' # 이 이름의 설정은 뽑기에서 빠지고 연속 꽝일 때만 준다
  LOSE_STREAK = 5

  class << self
    # 한 번 돌리는 데 드는 포인트 (포인트 유형 "게임실행")
    def cost
      PointType.find(PointType::GAME_PLAY).amount.abs
    end

    # 룰렛 판의 칸. nil 은 꽝. 줄 선물이 없으면 상품 칸은 뺀다
    def slots
      settings = RouletteSetting.where(:flag => true).where('percentage > 0').includes(:translations).order(:id).to_a
      settings.reject! { |setting| setting.amount.zero? } if presents.none?
      settings + [nil]
    end

    def presents
      RoulettePresent.where(:flag => true).where.not(:title => CONSOLATION)
    end

    # 0 이상 100 미만의 값에 해당하는 칸. 확률을 모두 더하고 남은 만큼이 꽝이다
    def pick(value, settings = slots.compact)
      settings.each do |setting|
        return setting if value < setting.percentage

        value -= setting.percentage
      end
      nil
    end

    # 결과는 서버에서 정한다. 차감, 추첨, 지급, 기록을 한 트랜잭션으로 묶고 회원을 잠가 동시에 눌러도 어긋나지 않는다
    def play!(user, client_ip, value = SecureRandom.random_number * 100)
      user.with_lock do
        paid = user.change_point!(PointType::GAME_PLAY, -cost)
        setting = pick(value)
        setting = nil if setting && limit_reached?(user, setting)
        setting ||= consolation_for(user)

        won = user.change_point!(PointType::GAME_WIN, setting.amount) if setting && setting.amount.positive?
        play = create!(:user => user, :roulette_setting => setting, :point => won || paid, :amount => setting ? setting.amount : 0, :client_ip => client_ip)
        present = present_for(setting)
        RoulettePlaysRoulettePresent.create!(:roulette_play => play, :roulette_present => present) if present
        play
      end
    end

    private

    # 설정의 "제한"은 회원 한 명이 하루에 당첨될 수 있는 횟수. 0 이면 제한 없음
    def limit_reached?(user, setting)
      setting.limit.positive? &&
        where(:user_id => user.id, :roulette_setting_id => setting.id, :created_at => Time.current.all_day).count >= setting.limit
    end

    def consolation_for(user)
      recent = where(:user_id => user.id).order(:id => :desc).limit(LOSE_STREAK - 1).pluck(:roulette_setting_id)
      RouletteSetting.find_by(:title => CONSOLATION, :flag => true) if recent.size == LOSE_STREAK - 1 && recent.none?
    end

    def present_for(setting)
      return if setting.nil?
      return RoulettePresent.find_by(:title => CONSOLATION, :flag => true) if setting.title == CONSOLATION

      return unless setting.amount.zero?

      # 우선순위가 가장 높은 선물 중에서 하나를 고른다
      list = presents.order(:priority => :desc).to_a
      list.select { |present| present.priority == list.first.priority }.sample
    end
  end
end

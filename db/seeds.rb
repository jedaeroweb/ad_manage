# 기본 데이터와 테스트 데이터.
#
#   bin/rails db:seed    지금 DB 에 없는 것만 채운다 (여러 번 실행해도 중복되지 않는다)
#   bin/rails db:reset   DB 를 지우고 처음부터 다시 만든다
#
# 운영 환경(production)에서는 기본 데이터까지만 넣고 테스트 데이터는 넣지 않는다.
# 데모 서버라면 DEMO=true 일 때 테스트 데이터도 넣는다. 실제 회원이 있으면 섞이지 않게 넣지 않는다.

# 같은 key 의 레코드가 없을 때만 만든다. 이미 있으면 고치지 않는다
def seed(model, key, attributes = {})
  model.find_or_create_by!(key) { |record| record.assign_attributes(attributes) }
end

# 다국어 번역 (Translatable). 한국어는 원래 컬럼에 있으므로 다른 언어만 넣는다. 이미 있는 번역은 고치지 않는다
def translate(record, field, en: nil, ja: nil, zh: nil)
  record&.translate(field, **{ en: en, ja: ja, 'zh-CN': zh }.compact)
end

# { 한국어 제목 => [영어, 일본어, 중국어] } 를 model 의 title 번역으로 넣는다
def translate_titles(model, titles)
  titles.each { |title, (en, ja, zh)| translate(model.find_by(title: title), :title, en: en, ja: ja, zh: zh) }
end

def print_seed_result(message)
  puts message
  puts "관리자 #{Admin.count} · 회원 #{User.count} · 광고 #{Ad.count} · 상품 #{StoreGood.count} · 공지 #{Notice.count}"
end

# 테스트 회원에게만 있는 device_id. 실제 회원과 구분할 때 쓴다
TEST_DEVICE_ID = 'awegweg'

# ==================== 기본 데이터 ====================

seed Admin, { id: 1 }, email: 'admin@jedaeroweb.co.kr', name: '잠자는-사자', password: 'a12345'

[
  [1, '관리자', 'administrator'],
  [2, '운영자', 'operator'],
  [3, '보조운영자', 'sub_operator'],
  [4, '알바생', 'reader'],
  [5, '스폰서', 'sponsor'],
  [6, '광고관리자', 'ad_manager'],
  [7, '상점관리자', 'store_manager'],
  [8, '고객상담관리자', 'cs_manager']
].each { |id, title, role| seed Role, { id: id }, title: title, role: role }

seed RoleAdmin, { admin_id: 1 }, role_id: 1

['China Mobile', 'China Unicom', 'China Telecom', '기타은행'].each { |title| seed Bank, { title: title } }

[[1, '신청완료'], [2, '처리완료']].each { |id, title| seed RequestType, { id: id }, title: title }

[1000, 2000, 4000, 5000, 10_000].each do |amount|
  seed RequestSetting, { title: "#{amount} point - #{amount}won" }, amount: amount
end

[
  ['배너광고', 'ad_banner', 1],
  ['전화광고', 'ad_call', 3],
  ['전면광고', 'ad_front', 2],
  ['App광고', 'ad_list', 2]
].each { |title, prefix, count| seed AdType, { title: title }, file_prefix: prefix, max_file_count: count }

[
  [1, '회원가입', 10],
  [2, '회원추천', 10],
  [3, '회원추천받음', 30],
  [4, '설문조사참여', 20],
  [5, '게임실행', -3],
  [6, '게임당첨', 5],
  [7, '현금전환', 50],
  [8, '전화광고보기', 1],
  [9, 'app다운', 20],
  [15, '이메일입력', 1],
  [16, '주소입력', 1],
  [17, '설문조사1', 1],
  [18, '설문조사2', 1],
  [19, '설문조사3', 1],
  [20, '설문조사4', 1],
  [21, '설문조사5', 1],
  [22, '설문조사6', 1],
  [23, '설문조사7', 1],
  [24, '사진 수정', 1],
  [25, '전화번호 입력', 1],
  [26, '상품구매', 0]
].each { |id, title, amount| seed PointType, { id: id }, title: title, amount: amount }

[
  [1, '관심분야', [
    '게임, 스포츠', '영화,연극', '공연,전시', '패션,쇼핑',
    '피부,미용', '맛집,요리', '사진,여행', '연예,오락',
    '도서,음악', '클럽,이벤트', 'IT,전자', '재테크,투자',
    '취업,스펙', '육아,교육', '헬스,다이어트', '자동차,부동산'
  ]],
  [2, '직업', [
    '농업,임업및어업', '광업', '제조업', '전기,가스,증기및수도사업',
    '하수·폐기물처리,원료재생및환경복원업', '건설업', '도매및소매업', '운수업',
    '숙박및음식점업', '출판,영상,방송통신및정보서비스업', '금융및보험업', '부동산업및임대업',
    '전문,과학및기술서비스업', '사업시설관리및사업지원서비스업', '공공행정,국방및사회보장행정', '교육서비스업',
    '보건업및사회복지서비스업', '예술,스포츠및여가관련서비스업', '협회및단체,수리 및 기타 개인 서비스업', '가구내고용활동및달리분류되지않은자가소비생산활동'
  ]],
  [3, '성별', [
    '남자', '여자'
  ]],
  [4, '결혼유무', [
    '기혼', '미혼'
  ]],
  [5, '연령대', [
    '10대', '20대', '30대', '40대',
    '50대', '60대 이상'
  ]],
  [6, '차량', [
    '무소유', '자전거', 'SUV', '일반차',
    '수입차', 'Van'
  ]]
].each do |id, title, targets|
  type = seed(TargetType, { id: id }, title: title)
  targets.each { |target| seed Target, { target_type_id: type.id, title: target } }
end

[
  [1, 0, -1, '지구', '지구', false],
  [2, 1, 0, '대한민국', '대한민국', true],
  [3, 1, 0, '중국', '중국', true],
  [4, 2, 1, '서울', '서울시', true],
  [5, 3, 1, '상해', '상해', true],
  [6, 2, 1, '강남구', '서울시 강남구', true],
  [7, 6, 2, '삼성동', '서울시 강남구 삼성동', true],
  [8, 6, 2, '역삼동', '서울시 강남구 역삼동', true],
  [9, 2, 1, '금천구', '서울시 금천구', true],
  [10, 9, 2, '가산동', '서울시 금천구 가산동', true],
  [11, 9, 2, '독산동', '서울시 금천구 독산동', true]
].each do |id, parent_id, level, name, full_address, flag|
  seed Address, { id: id }, parent_address_id: parent_id, level: level, name: name, full_address: full_address, flag: flag
end

[
  [1, '노출'],
  [2, '클릭'],
  [3, '수신'],
  [4, '발신'],
  [5, '만료'],
  [6, '설치'],
  [7, '웹이동'],
  [8, 'Expose'],
  [9, '전화접속']
].each { |id, title| seed AdLogType, { id: id }, title: title }

%w[썸네일 광고이미지 이미지압축 임시파일].each { |title| seed AdFileType, { title: title } }

[
  ['1000포인트', 0.01, 1000, 1],
  ['100포인트', 0.1, 100, 2],
  ['50포인트', 0.5, 50, 5],
  ['10포인트', 4.29, 10, 0],
  ['5포인트', 20, 5, 0],
  ['2포인트', 35, 2, 0],
  ['상품', 0.1, 0, 1],
  ['연속꽝 보상', 0, 10, 0]
].each do |title, percentage, amount, limit|
  seed RouletteSetting, { title: title }, percentage: percentage, amount: amount, limit: limit
end

%w[포인트 쿠폰].each { |title| seed StoreType, { title: title } }
[[1, '주문접수'], [2, '배송준비'], [3, '배송중'], [4, '배송완료'], [5, '주문취소']].each do |id, title|
  seed StoreOrderStatus, { id: id }, title: title
end
[['SK텔레콤', '45005'], ['KT', '45008'], ['LG U+', '45006']].each do |title, code|
  seed Carrier, { title: title }, code: code, flag: true
end
[['포인트변환', 5000], ['게임실행', -5], ['광고보기', 10]].each do |name, amount|
  seed CouponType, { name: name }, amount: amount, flag: true
end
%w[객관식 OX퀴즈 설문조사].each { |title| seed QuizType, { title: title } }
['앱 실행', '앱 종료', '푸시 열람', '화면 잠금해제'].each { |title| seed AppLogType, { title: title }, flag: true }

# ---------- 기본 데이터 다국어 (회원 화면에 나오는 이름) ----------
translate_titles PointType, {
  '회원가입' => ['Sign-up', '会員登録', '注册'],
  '회원추천' => ['Referral', '会員紹介', '推荐会员'],
  '회원추천받음' => ['Referred by a member', '紹介で登録', '被会员推荐'],
  '설문조사참여' => ['Survey', 'アンケート参加', '参与问卷'],
  '게임실행' => ['Roulette play', 'ルーレット利用', '转盘游戏'],
  '게임당첨' => ['Roulette win', 'ルーレット当選', '转盘中奖'],
  '현금전환' => ['Cash out', '換金', '提现'],
  '전화광고보기' => ['Ad view', '広告視聴', '观看广告'],
  'app다운' => ['App download', 'アプリのダウンロード', '下载应用'],
  '이메일입력' => ['Email added', 'メールアドレス登録', '填写邮箱'],
  '주소입력' => ['Address added', '住所登録', '填写地址'],
  '사진 수정' => ['Photo updated', '写真変更', '修改照片'],
  '전화번호 입력' => ['Phone number added', '電話番号登録', '填写电话号码'],
  '상품구매' => ['Store purchase', '商品購入', '购买商品'],
  **(1..7).to_h { |n| ["설문조사#{n}", ["Survey #{n}", "アンケート#{n}", "问卷#{n}"]] }
}
translate_titles RequestType, {
  '신청완료' => ['Requested', '申請済み', '已申请'],
  '처리완료' => ['Completed', '処理完了', '已处理']
}
translate_titles StoreOrderStatus, {
  '주문접수' => ['Order received', '注文受付', '已下单'],
  '배송준비' => ['Preparing', '配送準備中', '备货中'],
  '배송중' => ['Shipping', '配送中', '配送中'],
  '배송완료' => ['Delivered', '配送完了', '已送达'],
  '주문취소' => ['Cancelled', '注文キャンセル', '已取消']
}
translate_titles RouletteSetting, {
  **[1000, 100, 50, 10, 5, 2].to_h { |n| ["#{n}포인트", ["#{n.to_fs(:delimited)} pts", "#{n.to_fs(:delimited)}ポイント", "#{n.to_fs(:delimited)}积分"]] },
  '상품' => ['Prize', '賞品', '奖品'],
  '연속꽝 보상' => ['Losing-streak bonus', '連続はずれ特典', '连续未中奖励']
}
translate_titles Bank, {
  'China Mobile' => [nil, nil, '中国移动'],
  'China Unicom' => [nil, nil, '中国联通'],
  'China Telecom' => [nil, nil, '中国电信'],
  '기타은행' => ['Other bank', 'その他の銀行', '其他银行']
}
RequestSetting.find_each do |setting|
  amount = setting.amount.to_i
  translate setting, :title, ja: "#{amount}ポイント - #{amount}ウォン", zh: "#{amount}积分 - #{amount}韩元"
end

if Rails.env.production?
  unless ENV['DEMO'].to_s.strip.casecmp?('true')
    print_seed_result '기본 데이터를 확인했습니다. 운영 환경이라 테스트 데이터는 넣지 않았습니다 (데모 서버라면 DEMO=true 로 실행).'
    return
  end
  if User.where.not(device_id: TEST_DEVICE_ID).exists?
    print_seed_result '기본 데이터를 확인했습니다. 이미 가입한 회원이 있어 테스트 데이터는 넣지 않았습니다.'
    return
  end
end

# ==================== 테스트 데이터 ====================
# 번호는 실제로 쓰이지 않는 010-0000-xxxx, IP 는 문서용 203.0.113.x 를 쓴다

# 테이블이 비어 있을 때만 채운다. 중간에 실패하면 그 묶음은 남기지 않는다
def fill(model, &block)
  model.transaction(&block) if model.none?
end

RANDOM = Random.new(20_160_506) # 실행할 때마다 같은 데이터가 나오게 한다

def past(days)
  Time.current - RANDOM.rand(days * 24 * 60).minutes
end

def fake_phone(number)
  format('010-0000-%04d', number)
end

def fake_ip
  IPAddr.new("203.0.113.#{RANDOM.rand(1..254)}").to_i
end

def seed_image(name = 'logo.png')
  File.open(Rails.root.join('app/assets/images', name))
end

# ---------- 관리자: 역할별 계정 (비밀번호는 모두 a12345) ----------
[
  [3, 'user1@jedaeroweb.co.kr', 'Jon Doe1', 1],
  [4, 'user2@jedaeroweb.co.kr', 'Operator', 2],
  [5, 'user3@jedaeroweb.co.kr', 'SubOperator', 3],
  [6, 'user4@jedaeroweb.co.kr', 'Reader', 4],
  [7, 'user5@jedaeroweb.co.kr', 'Sponsor', 5],
  [8, 'user6@mysrheven.co.kr', 'ad_manager', 6],
  [9, 'user7@myserheven.co.kr', 'store_manager', 7],
  [10, 'user8@myserhevwegen.co.kr', 'cs', 8]
].each do |id, email, name, role_id|
  admin = seed(Admin, { id: id }, email: email, name: name, password: 'a12345')
  next unless admin.email == email # 같은 번호를 쓰는 다른 관리자에게 권한을 주지 않는다

  seed RoleAdmin, { admin_id: id }, role_id: role_id
end
# 사용여부 확인용: 로그인이 막혀야 한다
seed Admin, { email: 'stopped@example.com' }, name: '중지된 관리자', password: 'a12345', enable: false

admins = Admin.order(:id).to_a
fill(AdminPicture) { AdminPicture.create!(admin: admins.first, picture: seed_image) }
fill(AdminLoginLog) { 40.times { AdminLoginLog.create!(admin: admins.sample(random: RANDOM), client_ip: fake_ip, created_at: past(30)) } }
fill(AdminActionLog) do
  40.times do
    AdminActionLog.create!(admin: admins.sample(random: RANDOM), action: %w[광고등록 광고수정 회원수정 신청처리 공지등록].sample(random: RANDOM),
                           user_ip: "203.0.113.#{RANDOM.rand(1..254)}", created_at: past(30))
  end
end

# ---------- 회원 (비밀번호는 모두 123456) ----------
[
  [1, 'user1', 'toughjjh@gmail1.com', '잠자는-사자1', '82', '010-4141-3726', 20000, 20000],
  [2, 'user2', 'toughjjh@gmail2.com', '잠자는-사자2', '82', '010-4141-3726', 20000, 20000],
  [3, 'user3', 'toughjjh@gmail3.com', '잠자는-사자3', '82', '010-4141-3726', 20000, 20000],
  [4, 'user4', 'toughjjh@gmail4.com', '잠자는-사자4', '82', '010-4141-3726', 0, 0],
  [5, 'user5', 'toughjjh@gmail5.com', '잠자는-사자5', '82', '010-4141-3726', 0, 0],
  [6, 'user6', 'toughjjh@gmail6.com', '잠자는-사자6', '82', '010-4141-3726', 0, 0],
  [7, 'elandor', 'elandor@nate.com', '안대식', '86', '15214346349', 100000, 0],
  [8, 'ccstest', 'ccsccs1004@nate.com', '최철승', '86', '15214347041', 100000, 0],
  [9, 'yjkim', 'yjkim@jedaeroweb.co.kr', '김테스트', '86', '15800406171', 100000, 0],
  [10, 'user10', 'toughjjh@gmai24l1.com', '잠자는-사자14', '82', '010-4141-3726', 20000, 20000],
  [11, 'user25', 'toughjjh@g235mail2.com', '잠자는-사자2t', '82', '010-4141-3726', 20000, 20000],
  [12, 'user3t', 'toughjjh@gm25ail3.com', '잠자는-사자3t', '82', '010-4141-3726', 20000, 20000],
  [13, 'user4h', 'toughjjh@g325mail4.com', '잠자는-사자43', '82', '010-4141-3726', 0, 0],
  [14, 'user5r', 'toughjjh@g325mail5.com', '잠자는-사자5e', '82', '010-4141-3726', 0, 0],
  [15, 'user6e', 'toughjjh@g235mail6.com', '잠자는-사자6e', '82', '010-4141-3726', 0, 0],
  [16, 'elandohhr', 'elando35r@nate.com', '안대gg식', '86', '15214346349', 100000, 0],
  [17, 'ccstestr', 'ccsccs2351004@nate.com', '최철ea승', '86', '15214347041', 100000, 0],
  [18, 'yjkimnn', 'yjkim@253jedaeroweb.co.kr', '김테스awe트', '86', '15800406171', 100000, 0],
  [19, 'user1hs', 'toughj325jh@gmail1.com', '잠자는-사we자1', '82', '010-4141-3726', 20000, 20000],
  [20, 'user2serh', 'tou325ghjjh@gmail2.com', '잠자는-사aweg자2', '82', '010-4141-3726', 20000, 20000],
  [21, 'user3e', 'tough235jjh@gmail3.com', '잠자는-사자awe3', '82', '010-4141-3726', 20000, 20000],
  [22, 'user4ree', 'tou25235ghjjh@gmail4.com', '잠자는-사awg자4', '82', '010-4141-3726', 0, 0],
  [23, 'user5see', 'to235ughjjh@gmail5.com', '잠awge자는-사자5', '82', '010-4141-3726', 0, 0],
  [24, 'user6nn', 'tou235ghjjh@gmail6.com', '잠자는-aweg사자6', '82', '010-4141-3726', 0, 0],
  [25, 'elandorehs', 'el352andor@nate.com', '안aweg대식', '86', '15214346349', 100000, 0],
  [26, 'ccstestsdh', 'ccsc325cs1004@nate.com', '최철aweg승', '86', '15214347041', 100000, 0],
  [27, 'yjkiserhseddddm', 'yjk325235im@jedaeroweb.co.kr', '김wega테스트', '86', '15800406171', 100000, 0]
].each do |id, username, email, nickname, nation_num, mobile_num, point, coupon|
  seed User, { id: id }, username: username, email: email, nickname: nickname, password: '123456', nation_num: nation_num,
                         mobile_num: mobile_num, point: point, coupon: coupon, device_id: TEST_DEVICE_ID, service_provider: '010111'
end

[
  [1, 'delete_user1', 'toughjjh@gmail1.com', '탈퇴한 잠자는-사자1'],
  [2, 'delete_user2', 'toughjjh@gmail2.com', '탈퇴한 잠자는-사자2'],
  [3, 'delete_user3', 'toughjjh@gmail3.com', '탈퇴한 잠자는-사자3'],
  [4, 'delete_user4', 'toughjjh@gmail4.com', '탈퇴한 잠자는-사자4'],
  [5, 'delete_user5', 'toughjjh@gmail5.com', '탈퇴한 잠자는-사자5'],
  [6, 'delete_user6', 'toughjjh@gmail6.com', '탈퇴한 잠자는-사자6']
].each do |id, username, email, nickname|
  seed DeleteUser, { id: id }, username: username, email: email, nickname: nickname, nation_num: '82', mobile_num: '010-4141-3726'
end

users = User.order(:id).to_a
addresses = Address.where(level: 2).to_a
targets = Target.all.group_by(&:target_type_id).values

fill(UserTarget) { users.each { |user| targets.each { |group| UserTarget.create!(user: user, target: group.sample(random: RANDOM)) } } }
fill(UserTargetAddress) { users.each { |user| UserTargetAddress.create!(user: user, address: addresses.sample(random: RANDOM)) } }
fill(UserReferral) { users.drop(1).first(12).each { |user| UserReferral.create!(user: user, recommend_user: users.first) } }
fill(UserAddressBook) do
  users.first(15).each.with_index(1) do |user, i|
    region = addresses.sample(random: RANDOM)
    UserAddressBook.create!(user: user, region: region, name: "받는사람#{i}", mobilephone: fake_phone(i), address: "#{region.full_address} #{i}번지")
  end
end
fill(Device) do
  users.each { |user| Device.create!(user: user, device_id: format('TEST-DEVICE-%04d', user.id), registration_id: format('test-registration-%04d', user.id)) }
end
fill(UserLoginLog) do
  80.times do
    user = users.sample(random: RANDOM)
    UserLoginLog.create!(user: user, device_id: format('TEST-DEVICE-%04d', user.id), client_ip: fake_ip, flag: RANDOM.rand < 0.9, created_at: past(30))
  end
end

# ---------- 광고 ----------
%w[스폰서1 스폰서2].each { |title| seed Sponsor, { title: title } }
seed Sponsor, { title: '계약 끝난 스폰서' }, flag: false

fill(Ad) do
  sponsors = Sponsor.where(flag: true).to_a
  ad_types = AdType.order(:id).to_a
  file_types = AdFileType.order(:id).to_a
  # [제목, 사용여부, 우선집행, 시작(오늘부터 며칠), 끝]
  [
    ['봄맞이 할인 배너', true, true, -20, 20],
    ['신규 가입 전화 이벤트', true, false, -10, 30],
    ['주말 특가 전면광고', true, false, -5, 10],
    ['게임 앱 설치 광고', true, true, -30, 60],
    ['끝난 겨울 세일', true, false, -90, -30],
    ['다음 달 시작하는 광고', true, false, 15, 45],
    ['검수 중인 광고', false, false, 1, 31],
    ['중지된 광고', false, false, -40, 5]
  ].each_with_index do |(title, flag, priority, from, to), i|
    ad = Ad.create!(title: title, description: "#{title} 설명", flag: flag, priority: priority, ad_type: ad_types[i % ad_types.size],
                    sponsor: sponsors[i % sponsors.size], admin: admins.first, agent: admins.first,
                    ad_memo_attributes: { content: "#{title} 담당자 메모" },
                    ad_option_attributes: { web_flag: true, web_addr: "https://example.com/ads/#{i + 1}", web_comment: '자세히 보기',
                                            callback_flag: i.odd?, callback_number: fake_phone(9000 + i), callback_comment: '상담 전화' },
                    ad_state_attributes: { expose_target: 10_000, expose_daylimit: 500, expose_budget: 1_000_000, expose_cost: 100, expose_reward: 1,
                                           view_target: 1000, view_daylimit: 50, view_budget: 500_000, view_cost: 500, view_reward: 5 })

    schedule = AdSchedule.create!(ad: ad, title: "#{title} 일정", start_time: from.days.from_now.beginning_of_day, end_time: to.days.from_now.end_of_day,
                                  expire_time: (to + 7).days.from_now.end_of_day, start_hour: 0, end_hour: 23,
                                  **(0..6).to_h { |day| [:"weekday#{day}", i != 2 || [0, 6].include?(day)] })
    targets.each { |group| AdTarget.create!(ad_schedule: schedule, target: group.sample(random: RANDOM)) }
    addresses.sample(2, random: RANDOM).each { |address| AdTargetAddress.create!(ad_schedule: schedule, address: address) }
    2.times { |n| AdTargetCid.create!(ad_schedule: schedule, cid: "0100000#{format('%04d', i * 10 + n)}") }

    AdFile.create!(ad: ad, ad_file_type: file_types.first, photo: seed_image)
    AdFile.create!(ad: ad, ad_file_type: file_types.second, photo: seed_image('sprite.png'))
    ad.update_columns(ad_file_image_count: 2)
  end
end

ads = Ad.order(:id).to_a
fill(AdUser) do
  users.first(15).each { |user| AdUser.create!(ad: ads.sample(random: RANDOM), user: user, ad_log_type_id: [1, 2, 3].sample(random: RANDOM)) }
end
fill(AdLog) do
  # 노출 > 클릭 > 웹이동·설치 순으로 적어지게 한다
  types = [1] * 12 + [2] * 4 + [7] * 2 + [6]
  400.times do
    type = types.sample(random: RANDOM)
    point = { 1 => 1, 2 => 5 }.fetch(type, 0)
    AdLog.create!(ad: ads.first(5).sample(random: RANDOM), user: users.sample(random: RANDOM), ad_log_type_id: type,
                  point: point, clientpoint: point, clienttime: RANDOM.rand(1..30), created_at: past(30))
  end

  # 광고별 집행 수량은 위 기록과 맞춘다
  { 1 => 'expose', 2 => 'view', 6 => 'install' }.each do |type, name|
    logs = AdLog.where(ad_log_type_id: type)
    totals = logs.group(:ad_id).count
    todays = logs.where(created_at: Time.current.all_day).group(:ad_id).count
    AdState.find_each { |state| state.update_columns("#{name}_total": totals.fetch(state.ad_id, 0), "#{name}_today": todays.fetch(state.ad_id, 0)) }
  end
end
fill(AdDailyStat) do
  AdLog.all.group_by { |log| [log.ad_id, log.ad_log_type_id, log.created_at.to_date, log.created_at.hour] }.each do |(ad_id, type_id, date, hour), logs|
    AdDailyStat.create!(ad_id: ad_id, ad_log_type_id: type_id, date: date, hour: hour, log_count: logs.size, point_sum: logs.sum(&:point))
  end
end

# ---------- 포인트, 현금전환 ----------
fill(Point) do
  types = PointType.where(id: [4, 5, 6, 8, 9, 15, 16]).to_a
  users.each do |user|
    Point.create!(user: user, point_type_id: 1, amount: 10, created_at: 31.days.ago)
    RANDOM.rand(2..6).times do
      type = types.sample(random: RANDOM)
      point = Point.create!(user: user, point_type: type, amount: type.amount, created_at: past(30))
      PointsAd.create!(point: point, ad: ads.sample(random: RANDOM)) if [8, 9].include?(type.id)
    end
  end
end
fill(Request) do
  settings = RequestSetting.order(:id).to_a
  banks = Bank.where(flag: true).to_a
  25.times do |i|
    user = users.sample(random: RANDOM)
    setting = settings.sample(random: RANDOM)
    time = past(30)
    # 실제로 신청할 때와 똑같이 "현금전환" 포인트를 차감으로 남긴다
    point = Point.create!(user: user, point_type_id: 7, amount: -setting.amount, created_at: time)
    Request.create!(user: user, request_setting: setting, amount: setting.amount, point: point, bank: banks.sample(random: RANDOM),
                    request_type_id: i < 8 ? 1 : 2, account_number: format('000-000-%06d', i + 1), created_at: time)
  end
end

# ---------- 게시판 ----------
seed Notice, { title: '중지된 공지 (공개 화면에 보이면 안 됨)' }, flag: false, notice_content_attributes: { content: '숨김 확인용' }, created_at: 40.days.ago
25.times do |i|
  seed Notice, { title: "#{i + 1}번째 공지사항입니다" }, view_count: RANDOM.rand(300), created_at: (30 - i).days.ago,
                                                 notice_content_attributes: { content: "공지사항 #{i + 1}번의 내용입니다.\n줄바꿈도 확인해 보세요." }
end

[
  ['포인트는 어떻게 모으나요?', '광고를 보거나 앱을 설치하면 포인트가 쌓입니다.'],
  ['현금으로 바꿀 수 있나요?', '1000포인트부터 현금전환을 신청할 수 있습니다.'],
  ['비밀번호를 잊어버렸어요', '고객센터로 문의해 주세요.'],
  ['출석체크는 언제 초기화되나요?', '매일 0시에 초기화됩니다.'],
  ['룰렛은 하루에 몇 번 할 수 있나요?', '포인트가 있으면 횟수 제한이 없습니다.']
].each { |title, content| seed Faq, { title: title }, view_count: RANDOM.rand(300), faq_content_attributes: { content: content } }
seed Faq, { title: '중지된 질문 (공개 화면에 보이면 안 됨)' }, flag: false, faq_content_attributes: { content: '숨김 확인용' }

# ---------- 상점 ----------
[
  # [제목, 가격, 재고, 판매 시작(오늘부터 며칠), 끝, 사용여부]
  ['test product', 150, 100, -400, -200, true],
  ['커피 교환권', 4500, 50, -30, 60, true],
  ['편의점 5천원권', 5000, 200, -30, 90, true],
  ['영화 관람권', 12_000, 0, -30, 30, true],
  ['다음 달 판매 예정 상품', 9900, 30, 20, 80, true],
  ['중지된 상품', 1000, 10, -30, 30, false]
].each_with_index do |(title, price, stock, from, to, flag), i|
  seed StoreGood, { title: title }, store_type: StoreType.order(:id).first, description_short: "#{title} 한 줄 설명", description: "#{title} 자세한 설명",
                                    sale_price: price, sale_type: 'point', stock_count: stock, flag: flag, hot_flag: i == 1, new_flag: i == 2,
                                    sale_start_time: from.days.from_now, sale_end_time: to.days.from_now
end
goods = StoreGood.where(flag: true).order(:id).to_a

fill(StoreGoodPicture) { goods.each { |good| StoreGoodPicture.create!(store_good: good, title: "#{good.title} 사진", photo: seed_image) } }
fill(StoreApplication) { users.first(15).each { |user| StoreApplication.create!(store_good: goods.sample(random: RANDOM), user: user) } }
fill(StoreOrder) do
  25.times do |i|
    good = goods.sample(random: RANDOM)
    status = RANDOM.rand(1..5)
    time = past(30)
    shipped = [3, 4].include?(status)
    StoreOrder.create!(store_good: good, user: users.sample(random: RANDOM), store_order_status_id: status, amount: good.sale_price,
                       customer_tel: fake_phone(i), delivery_tel: fake_phone(i), delivery_zipcode: '00000', delivery_address_1: '서울시 강남구 역삼동',
                       delivery_address_2: "#{i + 1}번지", delivery_note: '문 앞에 놓아 주세요', created_at: time, shipping_flag: shipped,
                       **(shipped ? { shipping_method: '택배', shipping_track_number: format('TEST%08d', i), shipping_time: time + 1.hour } : {}))
  end
  StoreOrder.group(:store_good_id).count.each { |id, count| StoreGood.where(id: id).update_all(order_count: count) }
end

# ---------- 룰렛 ----------
seed RoulettePresent, { title: '연속꽝 보상' }, photo: seed_image('dog.png')
seed RoulettePresent, { title: '커피 교환권' }, photo: seed_image
fill(RouletteBackground) { RouletteBackground.create!(title: '기본 배경', photo: seed_image('dog.png'), priority: true) }
fill(RoulettePlay) do
  settings = RouletteSetting.order(:id).to_a
  40.times do
    user = users.sample(random: RANDOM)
    setting = settings.sample(random: RANDOM)
    time = past(30)
    point = Point.create!(user: user, point_type_id: 6, amount: setting.amount, created_at: time)
    play = RoulettePlay.create!(user: user, roulette_setting: setting, point: point, amount: setting.amount, client_ip: fake_ip, created_at: time)
    RoulettePlaysRoulettePresent.create!(roulette_play: play, roulette_present: RoulettePresent.find_by!(title: '연속꽝 보상')) if setting.title == '연속꽝 보상'
  end
end

# ---------- 퀴즈 ----------
fill(Quiz) do
  [
    ['대한민국의 수도는?', %w[부산 서울 대전 인천], 1],
    ['1년은 몇 개월일까요?', %w[10개월 11개월 12개월], 2],
    ['바닷물은 짜다', %w[O X], 0]
  ].each_with_index do |(title, answers, correct), i|
    quiz = Quiz.create!(quiz_type: QuizType.order(:id)[i / 2], title: title, description: "#{title} 맞히면 포인트를 드려요", point: 10,
                        photo: seed_image, start_time: 10.days.ago, end_time: 20.days.from_now)
    question = QuizQuestion.create!(quiz: quiz, title: title)
    choices = answers.each_with_index.map { |answer, n| QuizAnswer.create!(quiz_question: question, title: answer, is_correct: n == correct) }
    users.sample(12, random: RANDOM).each do |user|
      choice = choices.sample(random: RANDOM)
      QuizLog.create!(quiz: quiz, quiz_answer: choice, user: user, winner_flag: choice.is_correct ? 1 : 0, created_at: past(10))
    end
  end
end

# ---------- 출석 ----------
fill(AttendanceEvent) do
  event = AttendanceEvent.create!(title: '이번 달 출석체크', photo: seed_image, flag: true)
  AttendanceEvent.create!(title: '지난 출석체크', photo: seed_image, flag: false)
  [['7일 연속 출석', 7], ['14일 연속 출석', 14], ['개근상', 30]].each do |title, count|
    AttendanceEventPrize.create!(attendance_event: event, title: title, count: count, photo: seed_image, flag: true)
  end
  users.first(8).each do |user|
    days = RANDOM.rand(2..10)
    days.times { |n| Attendance.create!(attendance_event: event, user: user, today: Date.current - (days - 1 - n), count: n + 1, flag: true) }
  end
end

# ---------- 메시지, 앱 ----------
fill(Message) do
  25.times do |i|
    sent = i >= 5 # 앞의 5건은 발송 대기
    time = past(30)
    Message.create!(user: users.sample(random: RANDOM), msg_status: sent ? 1 : 0, msg_phone: fake_phone(i), msg_callback: fake_phone(9999), msg_charset: 'UTF-8',
                    msg_text: "[테스트] 인증번호는 #{format('%06d', RANDOM.rand(1_000_000))} 입니다", msg_sendtime: time, msg_rslttime: (time + 5.seconds if sent),
                    msg_rsltcode: (0 if sent), created_at: time)
  end
end
fill(AppLog) do
  app_log_types = AppLogType.all.to_a
  60.times { AppLog.create!(app_log_type: app_log_types.sample(random: RANDOM), user: users.sample(random: RANDOM), log_value: RANDOM.rand(1..100), created_at: past(30)) }
end
fill(RapnsApp) { RapnsApp.create!(key: 'ad_manage_test', environment: 'sandbox', certificate: 'TEST ONLY - 실제 인증서가 아님') }
fill(RapnsNotification) do
  20.times do |i|
    time = past(30)
    failed = (i % 5).zero?
    RapnsNotification.create!(app: 'ad_manage_test', device_token: format('%064x', i + 1), alert: "테스트 푸시 #{i + 1}", badge: 1, created_at: time,
                              delivered: !failed, delivered_at: (time unless failed), failed: failed, failed_at: (time if failed),
                              error_code: (8 if failed), error_description: ('Invalid token' if failed))
  end
end
fill(RapnsFeedback) { 3.times { |i| RapnsFeedback.create!(app: 'ad_manage_test', device_token: format('%064x', i + 1), failed_at: past(30)) } }

# 회원별 포인트 집계는 위에서 만든 포인트 기록과 맞춘다
fill(UserPointCounter) do
  columns = { 1 => :deposit_start, 2 => :deposit_recommend_user, 3 => :deposit_recommender, 4 => :deposit_survey, 5 => :use_game,
              6 => :deposit_game, 7 => :use_money, 8 => :deposit_call, 9 => :deposit_app_download }
  sums = Point.group(:user_id, :point_type_id).sum(:amount)
  users.each do |user|
    UserPointCounter.create!(id: user.id, **columns.to_h { |type, column| [column, sums.fetch([user.id, type], 0).abs] })
  end
end

# ---------- 테스트 데이터 다국어 ----------
Notice.where("title LIKE ?", "%번째 공지사항입니다").find_each do |notice|
  n = notice.title.to_i
  translate notice, :title, en: "Notice No. #{n}", ja: "#{n}件目のお知らせです", zh: "第#{n}条公告"
  translate notice.notice_content, :content, en: "This is notice No. #{n}.\nCheck the line break too.",
                                             ja: "#{n}件目のお知らせの内容です。\n改行も確認してください。", zh: "这是第#{n}条公告的内容。\n也请确认换行。"
end

[
  ['포인트는 어떻게 모으나요?', ['How do I earn points?', 'Watch ads or install apps to earn points.'],
   ['ポイントはどうやって貯めますか？', '広告を見たりアプリをインストールするとポイントが貯まります。'], ['如何赚取积分？', '观看广告或安装应用即可获得积分。']],
  ['현금으로 바꿀 수 있나요?', ['Can I exchange points for cash?', 'You can request a cash-out from 1,000 points.'],
   ['現金に換えられますか？', '1,000ポイントから換金を申請できます。'], ['可以兑换成现金吗？', '满1,000积分即可申请提现。']],
  ['비밀번호를 잊어버렸어요', ['I forgot my password', 'Please contact customer support.'],
   ['パスワードを忘れました', 'カスタマーセンターにお問い合わせください。'], ['忘记密码了', '请联系客服中心。']],
  ['출석체크는 언제 초기화되나요?', ['When does attendance reset?', 'It resets every day at midnight.'],
   ['出席チェックはいつリセットされますか？', '毎日0時にリセットされます。'], ['签到什么时候重置？', '每天0点重置。']],
  ['룰렛은 하루에 몇 번 할 수 있나요?', ['How many times a day can I spin the roulette?', 'There is no limit as long as you have points.'],
   ['ルーレットは1日に何回できますか？', 'ポイントがあれば回数制限はありません。'], ['转盘每天可以玩几次？', '只要有积分就没有次数限制。']]
].each do |title, en, ja, zh|
  faq = Faq.find_by(title: title)
  translate faq, :title, en: en[0], ja: ja[0], zh: zh[0]
  translate faq&.faq_content, :content, en: en[1], ja: ja[1], zh: zh[1]
end

{
  'test product' => ['Test product', 'テスト商品', '测试商品'],
  '커피 교환권' => ['Coffee voucher', 'コーヒー引換券', '咖啡兑换券'],
  '편의점 5천원권' => ['Convenience store 5,000 won voucher', 'コンビニ5千ウォン券', '便利店5千韩元券'],
  '영화 관람권' => ['Movie ticket', '映画鑑賞券', '电影票'],
  '다음 달 판매 예정 상품' => ['Coming next month', '来月発売予定の商品', '下月上架商品'],
  '중지된 상품' => ['Discontinued product', '販売停止の商品', '已停售商品']
}.each do |title, (en, ja, zh)|
  good = StoreGood.find_by(title: title)
  translate good, :title, en: en, ja: ja, zh: zh
  translate good, :description_short, en: "#{en} - in short", ja: "#{ja}の一言説明", zh: "#{zh}简介"
  translate good, :description, en: "#{en} - details", ja: "#{ja}の詳しい説明", zh: "#{zh}详细说明"
end

{
  '봄맞이 할인 배너' => ['Spring sale banner', '春のセールバナー', '春季折扣横幅'],
  '신규 가입 전화 이벤트' => ['New member call event', '新規登録電話イベント', '新会员电话活动'],
  '주말 특가 전면광고' => ['Weekend special full-screen ad', '週末特価の全面広告', '周末特价全屏广告'],
  '게임 앱 설치 광고' => ['Game app install ad', 'ゲームアプリのインストール広告', '游戏应用安装广告'],
  '끝난 겨울 세일' => ['Winter sale (ended)', '終了した冬のセール', '已结束的冬季促销'],
  '다음 달 시작하는 광고' => ['Ad starting next month', '来月開始の広告', '下月开始的广告'],
  '검수 중인 광고' => ['Ad under review', '審査中の広告', '审核中的广告'],
  '중지된 광고' => ['Stopped ad', '停止中の広告', '已停止的广告']
}.each do |title, (en, ja, zh)|
  ad = Ad.find_by(title: title)
  translate ad, :title, en: en, ja: ja, zh: zh
  translate ad, :description, en: "About: #{en}", ja: "#{ja}の説明", zh: "#{zh}说明"
end

translate_titles RoulettePresent, {
  '연속꽝 보상' => ['Losing-streak bonus', '連続はずれ特典', '连续未中奖励'],
  '커피 교환권' => ['Coffee voucher', 'コーヒー引換券', '咖啡兑换券']
}
translate_titles AttendanceEvent, {
  '이번 달 출석체크' => ["This month's attendance", '今月の出席チェック', '本月签到'],
  '지난 출석체크' => ['Past attendance', '過去の出席チェック', '以往签到']
}
translate_titles AttendanceEventPrize, {
  '7일 연속 출석' => ['7-day streak', '7日連続出席', '连续签到7天'],
  '14일 연속 출석' => ['14-day streak', '14日連続出席', '连续签到14天'],
  '개근상' => ['Perfect attendance', '皆勤賞', '全勤奖']
}

print_seed_result '기본 데이터와 테스트 데이터를 확인했습니다.'

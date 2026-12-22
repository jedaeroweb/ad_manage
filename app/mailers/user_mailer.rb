class UserMailer < ApplicationMailer
  layout false

  # 링크는 작업 기록(로그)에 남지 않게 보낼 때 만든다
  def password_reset(user)
    @user = user
    @url = edit_password_reset_url(token: user.generate_token_for(:password_reset))
    # 개발용 메일 파일은 본문이 인코딩되어 있어 링크를 로그에도 남긴다
    logger.info "[비밀번호 재설정] #{@url}" if Rails.env.development?
    mail to: user.email, subject: "[#{t(:service_name)}] #{t('front.mail.subject')}"
  end
end

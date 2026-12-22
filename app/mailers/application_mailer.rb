class ApplicationMailer < ActionMailer::Base
  default from: ENV.fetch("MAILER_SENDER", "admin@jedaeroweb.co.kr")
  layout "mailer"
end

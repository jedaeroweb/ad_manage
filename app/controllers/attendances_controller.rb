class AttendancesController < ApplicationController
  allow_unauthenticated_access except: :create
  before_action :set_event

  def show
    @days = @event && authenticated? ? mine.where(today: Date.current.all_month).pluck(:today) : []
    @streak = @event && authenticated? ? streak : 0
    @prizes = @event ? AttendanceEventPrize.where(attendance_event_id: @event.id, flag: true).includes(:translations).order(:count) : []
  end

  def create
    return redirect_to(attendance_path, alert: t(:attendance_closed)) unless @event

    # 회원을 잠가 두 번 눌러도 하루 한 번만 남는다
    created = Current.user.with_lock do
      next if mine.exists?(today: Date.current)

      Attendance.create!(attendance_event: @event, user: Current.user, today: Date.current, count: streak + 1, flag: true)
    end
    redirect_to attendance_path, created ? { notice: t(:attendance_checked, count: created.count) } : { alert: t(:attendance_already) }
  end

  private

  def set_event
    @event = AttendanceEvent.where(flag: true).order(id: :desc).first
  end

  def mine
    Attendance.where(attendance_event_id: @event.id, user_id: Current.user.id)
  end

  # 오늘 또는 어제까지 이어진 연속 출석 일수
  def streak
    last = mine.order(today: :desc).first
    last && last.today >= Date.yesterday ? last.count.to_i : 0
  end
end

class CreateAttendanceEvents < ActiveRecord::Migration[7.1]
  def change
    create_table :attendance_events do |t|
      t.string :title, null: false, limit: 60
      t.string :photo, limit: 255
      t.boolean :flag
      t.timestamps
    end
  end
end

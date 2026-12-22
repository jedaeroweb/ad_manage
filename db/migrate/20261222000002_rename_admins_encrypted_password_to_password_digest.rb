# Devise 대신 has_secure_password 를 쓴다. 이미 저장된 bcrypt 값은 그대로 두고
# 다음 로그인 때 새 방식으로 다시 저장한다 (Admin#authenticate_password)
class RenameAdminsEncryptedPasswordToPasswordDigest < ActiveRecord::Migration[8.1]
  def change
    rename_column :admins, :encrypted_password, :password_digest
  end
end

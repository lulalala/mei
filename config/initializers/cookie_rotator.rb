# Rails 7.0 derives cookie keys with SHA256 instead of SHA1
# (config.active_support.key_generator_hash_digest_class). Without this,
# every session cookie issued before the upgrade becomes unreadable:
# open forms would fail their CSRF check once after deploy.
# Safe to remove once old cookies have expired.
Rails.application.config.action_dispatch.cookies_rotations.tap do |cookies|
  old_key_generator = ActiveSupport::KeyGenerator.new(
    Setting.dig(:rails, :secret_key_base),
    iterations: 1000,
    hash_digest_class: OpenSSL::Digest::SHA1
  )

  action_dispatch = Rails.application.config.action_dispatch
  key_len = ActiveSupport::MessageEncryptor.key_len

  cookies.rotate :encrypted, old_key_generator.generate_key(action_dispatch.authenticated_encrypted_cookie_salt, key_len)
  cookies.rotate :signed, old_key_generator.generate_key(action_dispatch.signed_cookie_salt)
end

require 'rails_helper'

# Rails 7.0 switched the cookie key derivation from SHA1 to SHA256.
# config/initializers/cookie_rotator.rb keeps cookies issued earlier readable.
RSpec.describe 'Cookie key rotation' do
  let(:data) { { 'session_id' => 'abc123', 'visited' => 'yes' } }
  let(:secret) { Setting.dig(:rails, :secret_key_base) }

  def key_generator(digest)
    ActiveSupport::KeyGenerator.new(secret, iterations: 1000, hash_digest_class: digest)
  end

  # Cookie header value as written by an app using the given key generator.
  def cookie_header(key_generator)
    env = Rails.application.env_config.merge('action_dispatch.key_generator' => key_generator)
    response = ActionDispatch::Response.new
    jar = ActionDispatch::Request.new(env).cookie_jar
    jar.encrypted['_mei_session'] = { value: data }
    jar.write(response)
    Array(response.get_header('set-cookie')).join("\n")[/_mei_session=[^;\n]+/]
  end

  # What the running app reads from a request carrying that cookie.
  def read_encrypted(header)
    env = Rails.application.env_config.merge('HTTP_COOKIE' => header)
    ActionDispatch::Request.new(env).cookie_jar.encrypted['_mei_session']
  end

  it 'reads a cookie written with the current (SHA256) key generator' do
    expect(read_encrypted(cookie_header(key_generator(OpenSSL::Digest::SHA256)))).to eq(data)
  end

  it 'still reads a cookie written with the pre-7.0 (SHA1) key generator' do
    expect(read_encrypted(cookie_header(key_generator(OpenSSL::Digest::SHA1)))).to eq(data)
  end

  it 'does not read a cookie signed with some other secret' do
    other = ActiveSupport::KeyGenerator.new('another secret', iterations: 1000, hash_digest_class: OpenSSL::Digest::SHA1)
    expect(read_encrypted(cookie_header(other))).to be_nil
  end
end

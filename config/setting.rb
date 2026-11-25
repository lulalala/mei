require 'settei/loaders/simple_loader'
require 'settei/base'
require 'settei/extensions/host_url'

if defined? Rails
  rails_env = Rails.env
end

# Settei reads the file with YAML.load, which since Psych 4 refuses the aliases
# and symbols this app's settings use (see config/app_config.yml.example).
# The settings file is trusted deploy configuration, so allow just those two.
class SettingLoader < Settei::Loaders::SimpleLoader
  def as_hash
    ensure_loaded!

    YAML.safe_load(@yaml, permitted_classes: [Symbol], aliases: true)
  end
end

loader = SettingLoader.new(
  dir: File.join(File.dirname(__FILE__), "environments")
)
Setting = Settei::Base.new(loader.load(rails_env).as_hash)
Setting.extend Settei::Extensions::HostUrl

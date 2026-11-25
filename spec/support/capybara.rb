require 'capybara/rspec'

# Drivers are downloaded by Selenium Manager (selenium-webdriver >= 4.11).
# BROWSER=firefox runs the browser specs in Firefox instead of Chrome.

# Capybara (3.39 and 3.40) resets Chrome with
# Storage.clearDataForOrigin(origin: '*'), which current Chrome rejects
# ("* is not a valid URL"). Clear cookies instead.
module ChromeResetShim
  private

  def execute_cdp(cmd, params = {})
    if cmd == 'Storage.clearDataForOrigin' && params[:origin] == '*'
      super('Network.clearBrowserCookies')
    else
      super
    end
  end
end
Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetShim)

Capybara.register_driver :headless_chrome do |app|
  options = Selenium::WebDriver::Chrome::Options.new
  options.add_argument('--headless=new')
  options.add_argument('--window-size=1400,1000')
  options.add_argument('--no-sandbox') if ENV['CI']
  Capybara::Selenium::Driver.new(app, browser: :chrome, options: options)
end

Capybara.register_driver :headless_firefox do |app|
  options = Selenium::WebDriver::Firefox::Options.new
  options.add_argument('-headless')
  options.add_argument('--width=1400')
  options.add_argument('--height=1000')
  Capybara::Selenium::Driver.new(app, browser: :firefox, options: options)
end

Capybara.javascript_driver = ENV['BROWSER'].to_s == 'firefox' ? :headless_firefox : :headless_chrome
Capybara.server = :puma, { Silent: true }

# Feature specs run with a real browser against the app. Rails shares the
# DB connection across threads for transactional tests, so factories work.
RSpec.configure do |config|
  # The test environment disables CSRF protection; browser specs turn it on so
  # the ajax posts and uploads must send valid tokens, as in production.
  config.around(:each, js: true) do |example|
    original = ActionController::Base.allow_forgery_protection
    ActionController::Base.allow_forgery_protection = true
    begin
      example.run
    ensure
      ActionController::Base.allow_forgery_protection = original
    end
  end

  config.after(:each, js: true) do |example|
    if example.exception
      page.save_screenshot(Rails.root.join('tmp', "failed_#{example.full_description.parameterize}.png"))
    end
  end
end

module ReloadHelpers
  # The page reloads after a successful post; Chrome can raise this while the
  # old document is being replaced. Retry until the new one answers.
  def after_reload
    tries = 0
    begin
      yield
    rescue Selenium::WebDriver::Error::UnknownError => e
      raise unless e.message.include?('does not belong to the document') && (tries += 1) < 5
      sleep 0.2
      retry
    end
  end
end
RSpec.configure { |config| config.include ReloadHelpers, type: :feature }

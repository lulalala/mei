require 'capybara/rspec'

# Optional: path to a chromedriver matching the installed Chrome.
Selenium::WebDriver::Chrome::Service.driver_path = ENV['CHROMEDRIVER_PATH'] if ENV['CHROMEDRIVER_PATH']

# Capybara 3.39 resets Chrome with Storage.clearDataForOrigin(origin: '*'),
# which current Chrome rejects ("* is not a valid URL"). Clear cookies instead.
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

Capybara.javascript_driver = :headless_chrome
Capybara.server = :puma, { Silent: true }

# Feature specs run with a real browser against the app. Rails shares the
# DB connection across threads for transactional tests, so factories work.
RSpec.configure do |config|
  config.after(:each, js: true) do |example|
    if example.exception
      page.save_screenshot(Rails.root.join('tmp', "failed_#{example.full_description.parameterize}.png"))
    end
  end
end

# Replaces auto_html's :simple_format filter, which calls ActionView::Base.new
# (deprecated in Rails 6.0, removed in 6.1). Uses the application helpers
# instead; same arguments and output as the original.
AutoHtml.add_filter(:simple_format).with({}) do |text, _html_options|
  ApplicationController.helpers.simple_format(text, {}, sanitize: false)
end

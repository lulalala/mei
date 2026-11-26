# Each .sass file listed here is compiled to a .css of the same name in
# app/assets/builds, where the Sprockets manifest (application.css) requires
# it as before. List files explicitly: compiling the whole directory would also
# "compile" application.css itself and shadow it with an empty copy.
Rails.application.config.dartsass.builds =
  %w[normalize general topics posts reply pagination].to_h { |name| ["#{name}.sass", "#{name}.css"] }

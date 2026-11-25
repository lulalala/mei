# Serve jQuery 3 (jquery-rails' default is the 1.x line, jQuery 1.12.4).
# The layout's jquery_include_tag then loads jQuery 3 from the CDN in
# production and falls back to the gem's local jquery3.js (offline in
# development and test).
Jquery::Rails::Cdn.major_version = 3

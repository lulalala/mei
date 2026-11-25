require 'rails_helper'
require 'auto_html'
require 'auto_html/filters/simple_format_override'

describe 'auto_html simple_format filter' do
  include AutoHtml

  it 'wraps paragraphs and turns single newlines into <br />' do
    result = auto_html("one\ntwo\n\nthree") { simple_format }
    expect(result).to eq("<p>one\n<br />two</p>\n\n<p>three</p>")
  end

  it 'does not sanitize markup produced by earlier filters' do
    result = auto_html("a <quote>b</quote>") { simple_format }
    expect(result).to include('<quote>b</quote>')
  end
end

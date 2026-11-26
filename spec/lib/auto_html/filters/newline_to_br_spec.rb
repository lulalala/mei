require 'rails_helper'
require 'auto_html'
require 'auto_html/filters/newline_to_br'

describe 'auto_html newline_to_br filter' do
  it "convert > into quotes" do
    source = <<-SOURCE
foo
bar
SOURCE

    result = AutoHtml::NewlineToBr.new.call(source)
    result.should == <<-OUTPUT
foo<br/>
bar<br/>
OUTPUT
  end
end

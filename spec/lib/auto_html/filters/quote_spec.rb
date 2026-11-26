require 'rails_helper'
require 'auto_html'
require 'auto_html/filters/quote'

describe 'auto_html quote filter' do
  it "convert > into quotes" do
    source = <<-SOURCE
> One
>two
three
four
SOURCE

    result = AutoHtml::Quote.new.call(source)
    result.should == <<-OUTPUT
<quote>> One</quote>
<quote>>two</quote>
three
four
OUTPUT
  end
end

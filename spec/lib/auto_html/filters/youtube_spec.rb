require 'rails_helper'
require 'auto_html/filters/youtube'

describe AutoHtml::Youtube do
  def embed(id)
    %{<div class="video youtube"><iframe width="420" height="315" src="//www.youtube.com/embed/#{id}" frameborder="0" allowfullscreen></iframe></div>}
  end

  it 'embeds a youtube.com link' do
    expect(described_class.new.call('https://www.youtube.com/watch?v=dQw4w9WgXcQ')).to eq(embed('dQw4w9WgXcQ'))
  end

  it 'embeds a youtu.be link in the middle of a text' do
    expect(described_class.new.call('see https://youtu.be/dQw4w9WgXcQ now')).to eq("see #{embed('dQw4w9WgXcQ')} now")
  end
end

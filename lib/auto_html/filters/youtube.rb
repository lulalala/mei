module AutoHtml
  class Youtube
    REGEX = %r{(https?://)?(www.)?(youtube\.com/watch\?v=|youtu\.be/|youtube\.com/watch\?feature=player_embedded&v=)([A-Za-z0-9_-]*)(&\S+)?(\?\S+)?}

    def call(text)
      text.gsub(REGEX) do
        %{<div class="video youtube"><iframe width="420" height="315" src="//www.youtube.com/embed/#{$4}" frameborder="0" allowfullscreen></iframe></div>}
      end
    end
  end
end

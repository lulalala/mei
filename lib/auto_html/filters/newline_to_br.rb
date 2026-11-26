module AutoHtml
  class NewlineToBr
    def call(text)
      text.gsub(/(?:\n\r?|\r\n?)/, "<br/>\n")
    end
  end
end

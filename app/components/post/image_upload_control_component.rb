class Post::ImageUploadControlComponent < ApplicationComponent
  # @param form [ActionView::Helpers::FormBuilder]
  def initialize(form:)
    @form = form
  end
end

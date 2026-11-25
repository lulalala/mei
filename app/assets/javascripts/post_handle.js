// A class that correspond to each post element in the document.
// Filter can be registered, which will be run against each post element.
class PostHandle {
  // container: post element
  constructor(container) {
    this.container = container;
    const $container = $(this.container);
    for (const filter of this.constructor.filters) {
      filter($container);
    }
  }

  // filter: Function, accepts an argument which is the post container wrapped in jQuery object
  static register(filter) {
    this.filters.push(filter);
  }

  // search through document for posts and initialize with a handle
  static apply() {
    $('article.post').each(function (index, postEl) {
      const $postEl = $(postEl);
      if (!$postEl.data('handle')) {
        $postEl.data('handle', new PostHandle(postEl));
      }
    });
  }
}
PostHandle.filters = [];

window.PostHandle = PostHandle;

$(function () {
  PostHandle.apply();
});

// Click a post's thumbnail to show the full image in place; click again to collapse.
$(document).on('click', 'article.post a.img', function (e) {
  e.preventDefault();

  const a = $(this);
  const fullImageUrl = this.href;

  a.parents('article.post').addClass('full');
  $('<img>', { src: fullImageUrl, class: 'full' }).insertAfter(a);
  a.hide();
});

$(document).on('click', 'article.post img.full', function (e) {
  e.preventDefault();

  const img = $(this);
  const a = img.prev();

  img.remove();
  a.show();
});

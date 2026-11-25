// "view all" link of a topic with omitted posts: fetch and show the hidden posts.
$(document).on('click', '[data-behavior=view-omitted]', function (e) {
  e.preventDefault();

  const $target = $(e.target);
  const url = `${$target.attr('href')}/omitted`;

  $.ajax({ url: url, method: 'GET', dataType: 'html' }).done(function (msg) {
    $target.parent().replaceWith(msg);
    PostHandle.apply();
  });
});

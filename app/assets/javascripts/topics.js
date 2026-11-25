// Posting from the topic/reply form is an ajax request (data-remote, json).
$(function () {
  const $document = $(document);

  $document.on('ajax:before', 'form#new_post', function () {
    $('form img.loading').show();
  });
  $document.on('ajax:error', 'form#new_post', function () {
    $('form img.loading').hide();
  });
  $document.on('ajax:success', 'form#new_post', function (event, data) {
    if (data['success']) {
      location.reload();
    } else {
      $('form img.loading').hide();
    }
  });
});

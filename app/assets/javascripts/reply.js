//= require image_upload

// The reply form is loaded by ajax below a topic and reused while the reader
// replies to several posts of the same topic.
(function () {
  let replyContainer = null;
  let currentTopicId = null;

  $(function () {
    $('.topic').on('click', '.actions .reply', function (e) {
      e.preventDefault();

      const topicId = $(e.delegateTarget).data('id');
      const pos = $(e.target).parents('.post').data('pos');

      replyContainer = $('#reply-container');
      replyContainer.show();

      if (replyContainer.length) {
        const textArea = replyContainer.find('textarea');
        if (currentTopicId === topicId) {
          if (pos === 1) {
            textArea.trigger('focus');
          } else {
            insertRef(textArea, pos);
          }
        } else if (textArea.val() === '' || confirm('You are about to switch thread which would cause currently unsaved reply to be cleared. Continue?')) {
          // clear current form
          replyContainer.remove();
          replyContainer = []; // empty
        }
      }

      // load form if none exists
      if (!replyContainer.length) {
        loadReplyForm(prepareUrl(e.target.getAttribute('href')), topicId, pos);
      }
    });
  });

  // quote reference to post in textarea
  function insertRef(textarea, ref) {
    let t = textarea.val();
    if (t.length > 0) {
      t = t + "\n";
    }
    t = t + `> ${ref}\n`;
    textarea.val(t).trigger('focus');
    textarea[0].scrollTop = textarea[0].scrollHeight;
  }

  function loadReplyForm(url, topicId, pos) {
    $.get(url, { topic_id: topicId }).done(function (html) {
      $('body>footer').before("<div id='reply-container'>" + html + '</div>');
      if (pos !== 1) {
        insertRef($('#reply-container').find('textarea'), pos);
      }
      currentTopicId = topicId;

      new ImageUpload($('#reply-container form'));

      prepareHideLink();
    });
  }

  function prepareHideLink() {
    const replyContainer = $('#reply-container');
    replyContainer.find('.actions a.hide-link').on('click', function () {
      replyContainer.hide();
    });
  }

  function prepareUrl(path) {
    return path.replace(/topics.*/, 'posts/new');
  }
})();

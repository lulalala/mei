// Image upload control
//
// Wires a post form's file input to blueimp fileupload: files chosen or dropped
// on the .file-section are uploaded right away, and the form is held back from
// submitting until all uploads are done.
class ImageUpload {
  // form must be a jQuery object
  constructor(form) {
    this.form = form;
    this.uploaded = 0;
    this.failed = 0;
    this.waitingForUpload = false;
    this.statusLabel = null; // jQuery object

    this.submitForm = this.submitForm.bind(this);
    this.updateStatus = this.updateStatus.bind(this);

    this.setupFileInputField();
    this.setupForm();
    $(document).on('dragenter', function () {
      $('.file-section').addClass('drag-over');
    });
  }

  getInput() {
    return this.form.find('input[data-behavior~="upload"]');
  }

  setupFileInputField() {
    const input = this.getInput();

    this.statusLabel = $('<div class="status"></div>').insertAfter(input);

    input.fileupload({
      dataType: 'json',
      paramName: 'images[]',
      dropZone: this.form.find('.file-section')
    }).bind('fileuploaddone', (e, data) => {
      for (const file of data.result.images) {
        if (file.id !== null) {
          $(`<input type='hidden' name='post[image_ids][]' value='${file.id}' />`).insertAfter(this.statusLabel);
          this.uploaded += 1;
        } else {
          this.failed += 1;
        }
      }
    }).bind(
      'fileuploadadd', this.updateStatus
    ).bind(
      'fileuploadalways', this.updateStatus
    ).bind(
      'fileuploadstop', this.updateStatus
    ).bind(
      'fileuploadstop', this.submitForm
    );
  }

  setupForm() {
    this.form.on('ajax:beforeSend', () => {
      if (this.getInput().fileupload('active') > 0) {
        this.waitingForUpload = true;
        return false;
      }
    });
  }

  submitForm() {
    if (this.waitingForUpload && this.getInput().fileupload('active') === 0) {
      this.waitingForUpload = false;
      this.form.submit();
    }
  }

  updateStatus() {
    this.statusLabel.html(`${this.getInput().fileupload('active')} uploading, ${this.uploaded} uploaded, ${this.failed} failed`);
  }
}
window.ImageUpload = ImageUpload;

$(function () {
  $('form').each(function () {
    new ImageUpload($(this));
  });
});

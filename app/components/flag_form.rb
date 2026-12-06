# frozen_string_literal: true

module Components
  # The note a learner sends to flag a word, and after sending, what came of
  # it: thanks, or why it wasn't taken. `fields` are the hidden fields that
  # say which word: a card's id, or a Read-tab word's sentence and token,
  # which the word sets when clicked, since its popover is shared. A card's
  # also carry the answers it showed, nested under `answers`.
  class FlagForm < Components::Base
    attr_accessor :id, :url, :fields, :message

    def initialize(id:, url:, fields:, message: nil)
      super()
      self.id = id
      self.url = url
      self.fields = fields
      self.message = message
    end

    def view_template
      form_with(url:, id:, class: "flag-form", data: { turbo: true }) do |form|
        render_fields(form, fields)
        p(class: "flag-popover__title") { "Report a problem" }
        render_note(form)
        p(class: "flag-form__message") { message }
        form.submit("Send for review", class: button_class(:compact, :primary))
      end
    end

    private

    # Nested fields go by name alone: only the top-level ones need an id.
    def render_fields(form, fields, prefix = nil)
      fields.each do |key, value|
        name = prefix ? "#{prefix}[#{key}]" : key
        case value
        when Hash then render_fields(form, value, name)
        when Array
          value.each { form.hidden_field("#{name}[]", value: it, id: nil) }
        else form.hidden_field(name, value:, id: (nil if prefix))
        end
      end
    end

    # Each popover has a form, so each note needs an id of its own.
    def render_note(form)
      note_id = "#{id}-note"
      form.label(:note, "What looks wrong?", for: note_id, class: "form-label")
      form.text_area(
        :note,
        id: note_id,
        required: true,
        maxlength: Flag::NOTE_LENGTH,
        rows: 3,
        class: "form-input",
      )
    end
  end
end

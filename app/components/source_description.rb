# frozen_string_literal: true

module Components
  # A source's description, when it has one: what the work is, and how this
  # copy differs from the printed one.
  class SourceDescription < Components::Base
    attr_accessor :source, :attributes

    def initialize(source:, **attributes)
      super()
      self.source = source
      self.attributes = attributes
    end

    def render? = source.description.present?

    def view_template
      p(**attributes) { source.description }
    end
  end
end

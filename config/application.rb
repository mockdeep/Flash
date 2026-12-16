# frozen_string_literal: true

require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Flash
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults(8.1)

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: ["assets", "tasks"])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")

    config.session_store(:cookie_store, expire_after: 1.year)
    config.active_record.belongs_to_required_by_default = false

    url_options = { host: ENV.fetch("HOST") }

    Rails.application.routes.default_url_options = url_options
    config.action_mailer.default_url_options = url_options

    config.active_job.queue_adapter = :solid_queue
    config.solid_queue.clear_finished_jobs_after = 14.days

    # The dashboard is mounted behind AdminConstraint in config/routes.rb, so
    # it doesn't need HTTP basic auth.
    config.mission_control.jobs.http_basic_auth_enabled = false

    # Turned on in production. See config/environments/production.rb.
    config.x.service_worker = false

    extra_paths = [Rails.root.join("lib/route_constraints")]
    config.autoload_paths += extra_paths
    config.eager_load_paths += extra_paths
  end
end

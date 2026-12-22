# frozen_string_literal: true

require_relative "boot"

require "rails"
# Pick the frameworks you want:
require "active_model/railtie"
require "active_job/railtie"
require "active_record/railtie"
# require "active_storage/engine"
require "action_controller/railtie"
require "action_mailer/railtie"
# require "action_mailbox/engine"
# require "action_text/engine"
require "action_view/railtie"
require "action_cable/engine"
require "rails/test_unit/railtie"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module MinesweeperAlliance # rubocop:disable Style/ClassAndModuleChildren
  # MinesweeperAlliance::Application represents this Rails app.
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults(8.1)

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    #
    # Ignore lib/puma: custom Puma plugins live at lib/puma/plugin/*.rb so
    # `plugin :name` can `require "puma/plugin/name"`. If Zeitwerk managed that
    # tree it would define Puma::Plugin as a Module and collide with the real
    # Puma::Plugin class from the gem.
    #
    # Ignore lib/solid_queue_connection.rb: the initializer requires it before
    # Solid Queue forks. Leaving it on the autoload path clashes with that
    # explicit require.
    #
    # Ignore lib/stub.rb: test-only method stubbing helper, required from
    # test_helper. Keep it off the app autoload path so production never loads
    # it.
    config.autoload_lib(ignore: %w[
      assets
      tasks
      templates
      puma
      solid_queue_connection.rb
      stub.rb
    ])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.

    config.time_zone = "Central Time (US & Canada)"
    config.eager_load_paths += [
      Rails.root.join("app/views"),
      Rails.root.join("app/models/transactions"),
    ]

    config.active_record.schema_format = :sql

    # Scanners send Client-IP and X-Forwarded-For that disagree. Rails
    # raises ActionDispatch::RemoteIp::IpSpoofAttackError while building
    # the request log line, which is outside the exception app, so the
    # client gets a 500 and Honeybadger records it.
    # https://app.honeybadger.io/projects/129535/faults/131560971
    #
    # Kamal appends the connecting address to X-Forwarded-For. Rails
    # already treats the private Docker range as a trusted proxy, so the
    # client address still comes from that header.
    config.action_dispatch.ip_spoofing_check = false

    ############################################################################

    Say.info("DEBUG MODE") if (config.debug = ENV["DEBUG"] == "1")

    config.x.notify.reraise =
      ActiveModel::Type::Boolean.new.cast(ENV.fetch("RERAISE_ON_NOTIFY", false))
  end
end

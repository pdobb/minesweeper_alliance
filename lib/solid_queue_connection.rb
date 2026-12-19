# frozen_string_literal: true

# Solid Queue polls Postgres from a forked process. A refused connection
# escapes that loop, the process dies, and Honeybadger's at_exit hook reports
# it. exit! would have skipped that hook; the exception is raised before then.
#
# Rails labels any libpq error whose text includes the configured username as
# a bad password. The username minesweeper_alliance is a prefix of the host
# minesweeper_alliance-postgres and of every database name, so a refused
# connection that mentions the host is recorded as DatabaseConnectionError.
#
# This wrap is intentional divergence from Solid Queue's own recovery model.
# From 1.7.0, the supervisor survives a DB blip and replaces crashed workers
# (https://github.com/rails/solid_queue/pull/781, closing
# https://github.com/rails/solid_queue/issues/512). Workers are still expected
# to crash on a lost connection and be replaced. That still hits Honeybadger
# via at_exit. Here we keep the poll loop alive and let deregister finish so
# a short outage does not report as an application error.
#
# https://app.honeybadger.io/projects/W57QnCGV/faults/135226605
# https://app.honeybadger.io/projects/W57QnCGV/faults/136249902
module SolidQueueConnection
  LOST_CONNECTION_ERRORS = [
    ActiveRecord::ConnectionNotEstablished,
    ActiveRecord::ConnectionFailed,
  ].freeze
  private_constant :LOST_CONNECTION_ERRORS

  def self.apply
    prepend_once(SolidQueue::Worker, Poll)
    prepend_once(SolidQueue::Dispatcher, Poll)
    prepend_once(SolidQueue::Processes::Base, Deregister)
    include_once(SolidQueue::Processes::Base, LostConnection)
  end

  def self.release_connections(handler: ActiveRecord::Base.connection_handler)
    handler.clear_all_connections!
  end

  def self.prepend_once(klass, mod)
    return if klass.ancestors.include?(mod)

    klass.prepend(mod)
  end
  private_class_method :prepend_once

  def self.include_once(klass, mod)
    return if klass.ancestors.include?(mod)

    klass.include(mod)
  end
  private_class_method :include_once

  # Wraps Worker#poll and Dispatcher#poll. A lost connection returns the
  # polling interval so the loop sleeps and tries again. ConnectionNotDefined
  # is a missing database configuration, so it still raises.
  module Poll
    def poll
      super
    rescue *LOST_CONNECTION_ERRORS => ex
      raise if ex.is_a?(ActiveRecord::ConnectionNotDefined)

      on_connection_error(ex)
      polling_interval
    end
  end

  # Wraps process deregister, which runs while a process is stopping. Raising
  # here skips exit!, so Honeybadger reports the shutdown as a crash.
  module Deregister
    def deregister(...)
      super
    rescue *LOST_CONNECTION_ERRORS => ex
      raise if ex.is_a?(ActiveRecord::ConnectionNotDefined)

      on_connection_error(ex)
      nil
    end
  end

  # Drops broken connections so the next poll opens a new one.
  module LostConnection
    private

    def on_connection_error(_error)
      SolidQueueConnection.release_connections
    end
  end
end

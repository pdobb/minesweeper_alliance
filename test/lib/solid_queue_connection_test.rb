# frozen_string_literal: true

require "test_helper"

class SolidQueueConnectionTest < ActiveSupport::TestCase
  describe ".apply" do
    subject { SolidQueueConnection }

    it "wraps Solid Queue polling and deregister" do
      subject.apply

      _(SolidQueue::Worker.ancestors).must_include(SolidQueueConnection::Poll)
      _(SolidQueue::Dispatcher.ancestors).must_include(SolidQueueConnection::Poll)
      _(SolidQueue::Processes::Base.ancestors).must_include(
        SolidQueueConnection::Deregister,
      )
      _(SolidQueue::Processes::Base.ancestors).must_include(
        SolidQueueConnection::LostConnection,
      )
    end
  end

  describe ".release_connections" do
    let(:calls) { [] }
    let(:handler) { HandlerDouble.new(calls:) }

    subject { SolidQueueConnection }

    it "disconnects every pool on the handler" do
      subject.release_connections(handler:)

      _(calls).must_equal([:clear_all_connections])
    end
  end

  describe "#poll" do
    let(:error) { nil }
    let(:poll_result) { "TEST" }

    subject { PollHost.new(error:, poll_result:) }

    it "returns the poll result" do
      _(subject.poll).must_equal("TEST")
      _(subject.connection_errors).must_be_empty
    end

    given "the database refuses the connection" do
      let(:error) {
        ActiveRecord::ConnectionNotEstablished.new("connection refused")
      }

      it "returns the polling interval and records the error" do
        _(subject.poll).must_equal(0.1)

        _(subject.connection_errors.map(&:message)).must_equal(
          ["connection refused"],
        )
      end
    end

    given "Rails reports the lost connection as a username error" do
      let(:error) {
        ActiveRecord::DatabaseConnectionError.new("username: TEST")
      }

      it "returns the polling interval" do
        _(subject.poll).must_equal(0.1)
        _(subject.connection_errors.length).must_equal(1)
      end
    end

    given "the database configuration is missing" do
      let(:error) { ActiveRecord::ConnectionNotDefined.new("missing") }

      it "raises ConnectionNotDefined" do
        _(-> { subject.poll }).must_raise(ActiveRecord::ConnectionNotDefined)
      end
    end

    given "poll raises an unrelated error" do
      let(:error) { RuntimeError.new("TEST") }

      it "raises that error" do
        _(-> { subject.poll }).must_raise(RuntimeError)
      end
    end
  end

  describe "#deregister" do
    let(:error) { nil }

    subject { DeregisterHost.new(error:) }

    it "deregisters" do
      _(subject.deregister).must_equal(:deregistered)
      _(subject.connection_errors).must_be_empty
    end

    given "the database refuses the connection" do
      let(:error) {
        ActiveRecord::ConnectionNotEstablished.new("connection refused")
      }

      it "returns nil and records the error" do
        _(subject.deregister).must_be_nil
        _(subject.connection_errors.map(&:message)).must_equal(
          ["connection refused"],
        )
      end
    end

    given "the database configuration is missing" do
      let(:error) { ActiveRecord::ConnectionNotDefined.new("missing") }

      it "raises ConnectionNotDefined" do
        _(-> { subject.deregister }).must_raise(
          ActiveRecord::ConnectionNotDefined,
        )
      end
    end
  end

  # SolidQueueConnectionTest::HandlerDouble
  HandlerDouble =
    Data.define(:calls) {
      def clear_all_connections!
        calls << :clear_all_connections
      end
    }
  private_constant :HandlerDouble

  # SolidQueueConnectionTest::PollHost
  class PollHost
    prepend SolidQueueConnection::Poll

    attr_reader :connection_errors

    def initialize(error:, poll_result:)
      @error = error
      @poll_result = poll_result
      @connection_errors = []
    end

    def poll
      raise(@error) if @error

      @poll_result
    end

    def polling_interval = 0.1

    def on_connection_error(error)
      connection_errors << error
    end
  end
  private_constant :PollHost

  # SolidQueueConnectionTest::DeregisterHost
  class DeregisterHost
    prepend SolidQueueConnection::Deregister

    attr_reader :connection_errors

    def initialize(error:)
      @error = error
      @connection_errors = []
    end

    def deregister
      raise(@error) if @error

      :deregistered
    end

    def on_connection_error(error)
      connection_errors << error
    end
  end
  private_constant :DeregisterHost
end

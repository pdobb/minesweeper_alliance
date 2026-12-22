# frozen_string_literal: true

require "test_helper"

class StubTest < ActiveSupport::TestCase
  let(:object) { ObjectDouble.new }

  describe ".call" do
    subject { Stub }

    it "replaces the method with the block" do
      subject.(object, method: :value) { 9 }

      _(object.value).must_equal(9)
    end

    it "raises when no block is given" do
      _(-> {
        subject.(object, method: :value)
      }).must_raise(ArgumentError)
    end
  end

  describe "#call" do
    subject { Stub.new(object, method: :value) { 9 } }

    it "replaces the method with the block" do
      subject.call

      _(object.value).must_equal(9)
    end

    it "updates the block when the same method is stubbed again" do
      subject.call
      Stub.new(object, method: :value) { 99 }.call

      _(object.value).must_equal(99)
    end

    given "a method that takes an argument" do
      subject {
        Stub.new(object, method: :echo) { |call| call.args.first.to_s }
      }

      it "passes a Call to the block" do
        subject.call

        _(object.echo(9)).must_equal("9")
      end
    end

    given "a method that takes keyword arguments" do
      subject {
        Stub.new(object, method: :greet) { |call|
          call.kwargs.fetch(:name)
        }
      }

      it "exposes keyword arguments on the Call" do
        subject.call

        _(object.greet(name: "TEST")).must_equal("TEST")
      end
    end

    given "a block that calls through" do
      subject {
        Stub.new(object, method: :value) { |call|
          "#{call.dispatch}!"
        }
      }

      it "calls the original method via Call#dispatch" do
        subject.call

        _(object.value).must_equal("VALUE!")
      end
    end

    given "an unknown method" do
      subject { Stub.new(object, method: :unknown) { 9 } }

      it "raises ArgumentError" do
        _(-> { subject.call }).must_raise(ArgumentError)
      end
    end
  end

  describe ".clear" do
    subject { Stub }

    it "restores the original method" do
      subject.(object, method: :value) { 9 }
      subject.clear

      _(object.value).must_equal("VALUE")
    end
  end

  # StubTest::ObjectDouble
  ObjectDouble =
    Class.new {
      def value = "VALUE"
      def echo(argument) = argument
      def greet(name:) = "Hello, #{name}"
    }
  private_constant :ObjectDouble
end

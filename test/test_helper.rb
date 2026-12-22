# frozen_string_literal: true

ENV["RAILS_ENV"] ||= "test"
ENV["MT_NO_EXPECTATIONS"] = "true"

require_relative "../config/environment"
require "rails/test_help"
require "minitest/spec"
require "minitest/reporters"
require "much-stub"
require "support/parallelize"
require "support/assertions"
require "support/validation_error"
require "stub"

Minitest::Test.make_my_diffs_pretty!

Minitest::Reporters.use!(
  Minitest::Reporters::ProgressReporter.new(color: true),
)

class ActiveSupport::TestCase
  extend Minitest::Spec::DSL

  after { MuchStub.unstub! }

  # Run tests in parallel with specified workers
  parallelize(workers: :number_of_processors)

  # Setup all fixtures in test/fixtures/*.yml for all tests in alphabetical
  # order.
  fixtures :all

  # Add more helper methods to be used by all tests here...
end

def given(description, ...) = describe("GIVEN #{description}", ...)
def context(...) = describe(...)

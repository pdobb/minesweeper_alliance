# frozen_string_literal: true

# Borrowed from minitest-rails:
# https://github.com/minitest/minitest-rails/blob/v8.1.0/lib/minitest/rails/parallelize.rb
#
# Nested Spec `describe` blocks create Class objects that are not
# assigned to a Ruby constant. Rails parallelize ships those classes
# over DRb, which wraps an anonymous class in a DRbObject and cannot
# run it. Assign each generated class a stable constant so workers can
# load it.
#
# SpecTests is the placeholder module those constants land in.
# minitest-rails uses Minitest::Rails::SpecTests for the same purpose.

module SpecTests
  def self.assign(cls, block)
    const_set(constant_name_for(cls, block), cls)
    cls
  end

  def self.constant_name_for(cls, block)
    name = "Test__#{sanitize(cls.name)}"
    name += source_location_suffix(block)
    name += "_1" while const_defined?(name)
    name
  end
  private_class_method :constant_name_for

  def self.source_location_suffix(block)
    return "" unless block.source_location

    source_path, line_num = block.source_location
    source_path =
      Pathname.new(File.expand_path(source_path))
        .relative_path_from(Rails.root).to_s
    "__#{sanitize(source_path)}__#{line_num}"
  end
  private_class_method :source_location_suffix

  def self.sanitize(value)
    value.to_s.split(/\W/).reject(&:empty?).join("_")
  end
  private_class_method :sanitize
end

module Kernel
  alias describe_before_spec_constant_fix describe
  private :describe_before_spec_constant_fix

  def describe(*, &block)
    cls = describe_before_spec_constant_fix(*, &block)
    SpecTests.assign(cls, block)
  end
end

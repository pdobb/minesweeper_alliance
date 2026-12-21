# frozen_string_literal: true

require "test_helper"

class ParallelizeTest < ActiveSupport::TestCase
  describe ".assign" do
    subject { SpecTests }

    it "assigns the class a constant DRb can dump" do
      cls = Class.new(ActiveSupport::TestCase)

      assigned = subject.assign(cls, -> {})
      real_name = real_constant_name(assigned)

      _(assigned).must_be_same_as(cls)
      _(real_name).must_match(/\ASpecTests::Test__/)
      _(Marshal.load(Marshal.dump(assigned))).must_be_same_as(cls)
    end
  end

  describe "Kernel#describe" do
    it "assigns this nested spec class a constant DRb can dump" do
      real_name = real_constant_name(self.class)

      _(real_name).must_match(/\ASpecTests::Test__/)
      _(Marshal.load(Marshal.dump(self.class))).must_be_same_as(self.class)
    end

    given "a nested given" do
      it "assigns the given class a constant DRb can dump" do
        real_name = real_constant_name(self.class)

        _(real_name).must_match(/\ASpecTests::Test__/)
        _(Marshal.load(Marshal.dump(self.class))).must_be_same_as(self.class)
      end
    end
  end

  private

  # Spec DSL overrides Class#name with the example path. DRb/Marshal use
  # the real constant path from Module#name.
  def real_constant_name(cls)
    Module.instance_method(:name).bind_call(cls)
  end
end

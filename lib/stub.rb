# frozen_string_literal: true

# Stubs calls to the given `object`.`method` to return the result of the given
# block, until {.clear} is called.
#
# @example
#   object = Object.new
#   Stub.(object, method: :to_s) { "VALUE1" }
#   object.to_s # => "VALUE1"
#
# @example Record that the method was called
#   object = Object.new
#   Stub.(object, method: :touch) { @touch_called = true }
#   @touch_called # => false
#   object.touch
#   @touch_called # => true
#
# @example The block receives a {Stub::Call} object
#   Stub.(service, method: :call) { |call|
#     puts(call.args)
#     puts(call.kwargs)
#     puts(call.dispatch )
#   }
#
#   service.call("TEST", kwarg1: "VALUE1")
#   # => ["TEST"]
#   # => { kwarg1: "VALUE1" }
#   # => "RESULT"
#
# :reek:TooManyInstanceVariables, :reek:TooManyMethods
class Stub
  def self.call(...) = new(...).call

  def self.clear
    registry.each_value(&:clear)
    registry.clear
  end

  def self.registry = @registry ||= {}
  private_class_method :registry

  def initialize(object, method:, &block)
    raise(ArgumentError, "Stub requires a block") unless block

    @object = object
    @method_name = method.to_sym
    @block = block
    @metaclass = object.singleton_class
    @original_name = :"__stub_#{object.__id__}_#{@method_name}"
  end

  def call
    if (existing_stub = registry[key])
      existing_stub.block = block
      return existing_stub
    end

    apply
    register

    self
  end

  def clear
    @metaclass.undef_method(method_name)
    @metaclass.alias_method(method_name, original_name)
    @metaclass.undef_method(original_name)
  end

  # :reek:Attribute
  attr_accessor :block

  attr_reader :object,
              :method_name

  def original_method = object.method(original_name)

  private

  attr_reader :metaclass,
              :original_name

  def register
    registry[key] = self
  end

  def key = [object.__id__, method_name]

  def registry
    self.class.instance_variable_get(:@registry) ||
      self.class.instance_variable_set(:@registry, {})
  end

  def apply
    ensure_method_exists
    define_inherited_method
    alias_original_method
    define_stub_method
  end

  def alias_original_method
    metaclass.alias_method(original_name, method_name)
  end

  # :reek:ManualDispatch
  def ensure_method_exists
    return if object.respond_to?(method_name, true)

    raise(
      ArgumentError,
      "#{object.inspect} does not respond to `#{method_name}`",
    )
  end

  def define_inherited_method
    return if object.methods.map(&:to_s).include?(method_name.to_s)

    metaclass.define_method(method_name) do |*args, **kwargs, &blk|
      super(*args, **kwargs, &blk)
    end
  end

  def define_stub_method
    stub = self

    metaclass.define_method(method_name) do |*args, **kwargs, &given_block|
      stub.block.call(
        Call.new(stub:, args:, kwargs:, block: given_block),
      )
    end
  end

  # Stub::Call is yielded to the replacement block for each stubbed invocation.
  # It captures the `args`, `kwargs`, and `block` passed to the stubbed method.
  # {#dispatch} runs the original method with those same arguments.
  #
  # rubocop:disable-next Layout/ClassStructure, Layout/MultilineAssignmentLayout
  # rubocop:disable-next Style/BlockDelimiters
  Call = Data.define(:stub, :args, :kwargs, :block) do
    def object = stub.object
    def method_name = stub.method_name
    def dispatch = stub.original_method.call(*args, **kwargs, &block)
  end
  public_constant :Call
end

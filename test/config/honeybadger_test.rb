# frozen_string_literal: true

require "test_helper"

class HoneybadgerTest < ActiveSupport::TestCase
  describe "#ignored_classes" do
    subject { Honeybadger.config }

    it "keeps the default ignored Rails exceptions" do
      _(subject.ignored_classes).must_include("ActionController::RoutingError")
    end

    it "ignores multipart requests that never reach the app" do
      _(subject.ignored_classes).must_include(
        "Rack::Multipart::BoundaryTooLongError",
      )
      _(subject.ignored_classes).must_include(
        "Rack::Multipart::MultipartPartLimitError",
      )
      _(subject.ignored_classes).must_include(
        "Rack::Multipart::MultipartTotalPartLimitError",
      )
    end
  end

  describe ".dockerignore" do
    let(:lines) {
      Rails.root.join(".dockerignore").read.lines.map(&:strip)
    }

    it "ignores only local env overrides" do
      _(lines).must_include("/.env*.local")
      _(lines).wont_include("/.env*")
      _(lines).wont_include("!/.env")
    end
  end
end

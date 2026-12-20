# frozen_string_literal: true

require "test_helper"

class Home::ShowTest < ActiveSupport::TestCase
  describe "#container" do
    subject { Home::Show.new(current_game:) }

    given "no current game" do
      let(:current_game) { nil }

      it "returns Games::New::Container" do
        _(subject.container).must_be_instance_of(Games::New::Container)
      end
    end

    given "a standing-by game" do
      let(:current_game) { games(:standing_by1) }

      it "returns Games::Current::Container" do
        _(subject.container).must_be_instance_of(Games::Current::Container)
      end
    end

    given "a just-ended game" do
      let(:current_game) { games(:win1) }

      it "returns Games::JustEnded::Container" do
        _(subject.container).must_be_instance_of(Games::JustEnded::Container)
      end
    end
  end
end

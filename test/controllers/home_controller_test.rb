# frozen_string_literal: true

require "test_helper"

class HomeControllerTest < ActionDispatch::IntegrationTest
  describe "#show" do
    given "no current game" do
      before do
        Stub.(Game::Current::Find, method: :call) { nil }
      end

      it "renders the new-game container" do
        get(root_path)

        _(response.status).must_equal(200)
        _(response.body).must_include("md:mt-24 space-y-16")
      end
    end

    given "a standing-by game" do
      before do
        Stub.(Game::Current::Find, method: :call) { games(:standing_by1) }
      end

      it "renders the current-game container" do
        get(root_path)

        _(response.status).must_equal(200)
        _(response.body).must_include(%(id="current_game_container"))
      end
    end

    given "a just-ended game" do
      before do
        Stub.(Game::Current::Find, method: :call) { games(:win1) }
      end

      it "renders the just-ended-game container" do
        get(root_path)

        _(response.status).must_equal(200)
        _(response.body).must_include(%(aria-label="Engagement Date"))
      end
    end
  end
end

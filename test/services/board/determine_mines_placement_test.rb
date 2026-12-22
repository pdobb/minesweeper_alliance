# frozen_string_literal: true

require "test_helper"

class Board::DetermineMinesPlacementTest < ActiveSupport::TestCase
  let(:standing_by1_board) { boards(:standing_by1_board) }

  describe ".call" do
    let(:board1) { standing_by1_board }

    subject { Board::DetermineMinesPlacement }

    given "a Pattern board" do
      before do
        Stub.(board1, method: :settings) {
          Board::Settings.pattern("Test Pattern 1")
        }
        Stub.(Board::PlaceMines, method: :call) { @place_mines = true }
      end

      it "calls Board::PlaceMines" do
        subject.call(board: board1, seed_cell: nil)

        _(@place_mines).must_equal(true)
      end
    end

    given "a non-Pattern board" do
      before do
        Stub.(Board::RandomlyPlaceMines, method: :call) { @randomly_place_mines = true }
      end

      it "calls Board::RandomlyPlaceMines" do
        subject.call(board: board1, seed_cell: nil)

        _(@randomly_place_mines).must_equal(true)
      end
    end
  end
end

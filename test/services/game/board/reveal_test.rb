# frozen_string_literal: true

require "test_helper"

class Game::Board::RevealTest < ActiveSupport::TestCase
  CurrentContextDouble = Class.new(Struct.new(:game, :board, :cell, :user))
  private_constant :CurrentContextDouble

  let(:context1) {
    CurrentContextDouble.new(
      game: standing_by1,
      board: standing_by1_board,
      cell: standing_by1_board_cell1,
      user: user2,
    )
  }

  let(:standing_by1) { games(:standing_by1) }
  let(:standing_by1_board) { boards(:standing_by1_board) }
  let(:standing_by1_board_cell1) { cells(:standing_by1_board_cell1) }
  let(:user2) { users(:user2) }

  describe "#call" do
    before do
      Stub.(Board::RandomlyPlaceMines, method: :call) { @mines_placed = true }
      Stub.(Game::Board::RecursiveReveal, method: :call) {
        @neighbors_revealed = true
        []
      }
      Stub.(Cell, method: :upsert_all) { @cells_upserted = true }
      Stub.(Board::CheckForVictory, method: :call) { @victory_checked = true }
    end

    given "an unrevealed Cell" do
      subject { Game::Board::Reveal.new(context: context1) }

      it "orchestrates Game state checks and Cell reveal as expected, "\
         "and returns self" do
        result =
          _(-> { subject.call }).must_change_all([
            ["standing_by1.started_at"],
            ["standing_by1.status", { to: Game.status_sweep_in_progress }],
            ["standing_by1_board_cell1.reload.revealed", { to: true }],
            [
              -> {
                CellRevealTransaction.exists_between?(
                  user: user2, cell: standing_by1_board_cell1,
                )
              },
              { to: true },
            ],
            [
              -> {
                ParticipantTransaction.find_between!(
                  user: user2, game: standing_by1,
                )
                  .active?
              },
              { to: true },
            ],
          ])

        _(result).must_be_same_as(subject)
        _(@mines_placed).must_equal(true)
        _(@neighbors_revealed).must_equal(true)
        _(@cells_upserted).must_equal(true)
        _(@victory_checked).must_equal(true)
      end
    end

    given "a previously revealed Cell" do
      before do
        Cell::Reveal.(standing_by1_board_cell1)
      end

      subject { Game::Board::Reveal.new(context: context1) }

      it "doesn't orchestrate any changes, and returns self" do
        result =
          _(-> { subject.call }).wont_change_all([
            ["standing_by1.started_at"],
            ["standing_by1.status"],
            ["standing_by1_board_cell1.revealed"],
            [
              -> {
                CellRevealTransaction.exists_between?(
                  user: user2, cell: standing_by1_board_cell1,
                )
              },
            ],
            [
              -> {
                ParticipantTransaction.find_between!(
                  user: user2, game: standing_by1,
                )
                  .active?
              },
            ],
          ])

        _(result).must_be_same_as(subject)
        _(@mines_placed).must_be_nil
        _(@neighbors_revealed).must_be_nil
        _(@cells_upserted).must_be_nil
        _(@victory_checked).must_be_nil
      end
    end
  end
end

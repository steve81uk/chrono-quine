defmodule BranchTest do
  use ExUnit.Case

  test "repeating sequence shows repeats" do
    seq = List.duplicate(["a", "b"], 20) |> List.flatten()
    s = Hypotheses.Scorer.score(seq, 2)
    assert s.repeat > 0.5
  end

  test "short sequence is safe" do
    assert Hypotheses.Scorer.score(["a"], 3).z == 0.0
  end
end

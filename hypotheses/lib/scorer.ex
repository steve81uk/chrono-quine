defmodule Hypotheses.Scorer do
  @moduledoc "Scores one hypothesis: do k-grams repeat more than in a shuffled null?"

  def score(seq, k) when length(seq) >= k do
    real = repeat_ratio(seq, k)
    nulls = for _ <- 1..50, do: repeat_ratio(Enum.shuffle(seq), k)
    mean = Enum.sum(nulls) / 50
    var = Enum.sum(Enum.map(nulls, fn x -> (x - mean) * (x - mean) end)) / 50
    sd = :math.sqrt(var)
    z = if sd < 1.0e-9, do: 0.0, else: (real - mean) / sd
    %{k: k, repeat: Float.round(real, 4), z: Float.round(z, 2)}
  end

  def score(_seq, k), do: %{k: k, repeat: 0.0, z: 0.0}

  defp repeat_ratio(seq, k) do
    grams = Enum.chunk_every(seq, k, 1, :discard)
    total = length(grams)
    uniq = grams |> Enum.uniq() |> length()
    1.0 - uniq / total
  end
end

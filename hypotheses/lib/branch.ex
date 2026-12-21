defmodule Hypotheses.Branch do
  @moduledoc "Runs hypothesis branches (k-gram windows 1..6) in parallel and keeps the top 3."

  def run(path) do
    seq =
      case File.read(path) do
        {:ok, t} -> String.split(t)
        _ -> []
      end

    1..6
    |> Task.async_stream(fn k -> Hypotheses.Scorer.score(seq, k) end,
      max_concurrency: System.schedulers_online(),
      timeout: 20_000
    )
    |> Enum.map(fn {:ok, r} -> r end)
    |> Enum.sort_by(fn h -> h.z end, :desc)
    |> Enum.take(3)
  end

  def report(path) do
    run(path)
    |> Enum.each(fn h -> IO.puts("hyp k=#{h.k} repeat=#{h.repeat} z=#{h.z}") end)
  end
end

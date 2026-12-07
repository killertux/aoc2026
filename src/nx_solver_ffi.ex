defmodule NxSolverFfi do
  @spec solve(list(list(float())), list(float())) ::
          {:ok, list(float())} | {:error, String.t()}
  def solve(a_rows, b_list) do
    Nx.default_backend(EXLA.Backend)

    try do
      a = Nx.tensor(a_rows, type: :f64)
      b = Nx.tensor(b_list, type: :f64)

      solution =
        Nx.LinAlg.solve(a, b)
        |> Nx.to_flat_list()

      {:ok, solution}
    rescue
      e -> {:error, Exception.message(e)}
    end
  end

  @spec solve(list(list(float())), list(float())) ::
          {:ok, list(float())} | {:error, String.t()}
  def partial_solve(a_rows, b_list) do
    Nx.default_backend(EXLA.Backend)

    try do
      a = Nx.tensor(a_rows, type: :f64)
      b = Nx.tensor(b_list, type: :f64)

      solution =
        Nx.LinAlg.pinv(a) |> Nx.dot(b) |> Nx.to_flat_list()

      {:ok, solution}
    rescue
      e -> {:error, Exception.message(e)}
    end
  end
end

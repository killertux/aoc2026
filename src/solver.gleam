@external(erlang, "Elixir.NxSolverFfi", "solve")
pub fn solve_linear(
  a: List(List(Float)),
  b: List(Float),
) -> Result(List(Float), String)

@external(erlang, "Elixir.NxSolverFfi", "partial_solve")
pub fn solve_parital_linear(
  a: List(List(Float)),
  b: List(Float),
) -> Result(List(Float), String)

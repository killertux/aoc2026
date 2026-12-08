import gleam/float
import gleam/int
import gleam/io
import gleam/result
import gleam/string
import simplifile
import util

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day8/example1.txt"),
    part1("src/day8/input1.txt"),
    // part2("src/day8/example1.txt"),
    part2("src/day8/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use password_parameters <- result.try(parse_password_parameters(filename))
  let password =
    execute_algorithm(
      password_parameters.seed,
      password_parameters.start,
      password_parameters.length,
      1,
      string.length(password_parameters.seed),
    )
  io.println("Day 8 - Part 1: " <> password)
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use password_parameters <- result.try(parse_password_parameters(filename))

  use #(_, final_step) <- result.try(
    util.solve_quadratic_equation(
      1.0,
      1.0,
      float.negate(int.to_float(
        {
          password_parameters.start
          + 100_000_000_000_000
          + password_parameters.length
          - string.length(password_parameters.seed)
        }
        * 2,
      )),
    )
    |> result.replace_error("Imaginary number found"),
  )
  let final_step = float.round(float.ceiling(final_step))

  let entire_expansion =
    execute_algorithm(
      password_parameters.seed,
      1,
      2 * final_step,
      1,
      string.length(password_parameters.seed),
    )
  use #(_, password_start) <- result.try(
    util.solve_quadratic_equation(
      1.0,
      1.0,
      float.negate(int.to_float(
        {
          password_parameters.start
          + 100_000_000_000_000
          - string.length(password_parameters.seed)
        }
        * 2,
      )),
    )
    |> result.replace_error("Imaginary number found"),
  )
  let penultimate_step = float.truncate(password_start)
  let start_pos =
    string.length(password_parameters.seed)
    + penultimate_step
    * { penultimate_step + 1 }
    / 2

  let final_step_expansion =
    string.slice(entire_expansion, final_step - 1, final_step)
    |> string.reverse
  let password =
    string.slice(
      final_step_expansion,
      password_parameters.start + 100_000_000_000_000 - start_pos - 1,
      password_parameters.length,
    )

  io.println("Day 8 - Part 2: " <> password)
  Ok(Nil)
}

fn execute_algorithm(
  state: String,
  start: Int,
  length: Int,
  step: Int,
  current_size: Int,
) -> String {
  case current_size >= start + length {
    True -> string.slice(state, start - 1, length)
    False -> {
      let part = string.slice(state, step - 1, step) |> string.reverse()
      let new_state = state <> part
      execute_algorithm(new_state, start, length, step + 1, current_size + step)
    }
  }
}

fn parse_password_parameters(
  filename: String,
) -> Result(PasswordParameters, String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  case string.split(data, "\n") {
    [seed_part, start_part, length_part, ""] -> {
      use #(_, seed) <- result.try(
        string.split_once(seed_part, "Seed: ")
        |> result.replace_error("Failed to read " <> seed_part),
      )
      use #(_, start) <- result.try(
        string.split_once(start_part, "Password start: ")
        |> result.replace_error("Failed to read " <> start_part),
      )
      use start <- result.try(
        int.parse(start) |> result.replace_error("Invalid number " <> start),
      )
      use #(_, length) <- result.try(
        string.split_once(length_part, "Password length: ")
        |> result.replace_error("Failed to read " <> length_part),
      )
      use length <- result.try(
        int.parse(length) |> result.replace_error("Invalid number " <> length),
      )

      Ok(PasswordParameters(seed, start, length))
    }
    _ -> Error("Invalid password parameters " <> data)
  }
}

type PasswordParameters {
  PasswordParameters(seed: String, start: Int, length: Int)
}

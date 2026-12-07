import gleam/dict
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import simplifile
import solver

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day7/example1.txt"),
    part1("src/day7/input1.txt"),
    // part2("src/day7/example1.txt"),
    part2("src/day7/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use instructions <- result.try(parse_instructions(filename))
  use shovel_pos <- result.try(resolve_location("SHOVEL", instructions))

  io.println(
    "Day 7 - Part 1: "
    <> int.to_string(shovel_pos.0)
    <> ","
    <> int.to_string(shovel_pos.1),
  )
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use instructions <- result.try(parse_instructions(filename))

  let variables =
    list.append(
      dict.keys(instructions),
      dict.values(instructions)
        |> list.flat_map(fn(instructions) { get_variables(instructions) }),
    )
    |> list.unique()
    |> list.sort(string.compare)
    |> list.index_map(fn(variable, index) { #(variable, index) })
    |> dict.from_list
  let assert [ax, bx] =
    list.flat_map(dict.to_list(instructions), fn(instructions_with_id) {
      let id_pos =
        dict.get(variables, instructions_with_id.0) |> result.unwrap(0)
      list.map(instructions_with_id.1, fn(instruction) {
        case instruction {
          Exact(x, _) -> [
            int.range(0, dict.size(variables), [], fn(acc, i) {
              case i == id_pos {
                True -> [1.0, ..acc]
                False -> [0.0, ..acc]
              }
            })
              |> list.reverse(),
            [int.to_float(x)],
          ]
          Relative(x, _, from) -> {
            let from_pos = dict.get(variables, from) |> result.unwrap(0)
            [
              int.range(0, dict.size(variables), [], fn(acc, i) {
                case i == id_pos, i == from_pos {
                  True, _ -> [1.0, ..acc]
                  _, True -> [-1.0, ..acc]
                  _, _ -> [0.0, ..acc]
                }
              })
                |> list.reverse(),

              [int.to_float(x)],
            ]
          }
          Between(a, b) -> {
            let a_pos = dict.get(variables, a) |> result.unwrap(0)
            let b_pos = dict.get(variables, b) |> result.unwrap(0)
            [
              int.range(0, dict.size(variables), [], fn(acc, i) {
                case i == id_pos, i == a_pos, i == b_pos {
                  True, _, _ -> [-2.0, ..acc]
                  _, True, _ -> [1.0, ..acc]
                  _, _, True -> [1.0, ..acc]
                  _, _, _ -> [0.0, ..acc]
                }
              })
                |> list.reverse(),
              [0.0],
            ]
          }
        }
      })
    })
    |> list.transpose()
  let bx = list.flatten(bx)
  let assert [ay, by] =
    list.flat_map(dict.to_list(instructions), fn(instructions_with_id) {
      let id_pos =
        dict.get(variables, instructions_with_id.0) |> result.unwrap(0)
      list.map(instructions_with_id.1, fn(instruction) {
        case instruction {
          Exact(_, y) -> [
            int.range(0, dict.size(variables), [], fn(acc, i) {
              case i == id_pos {
                True -> [1.0, ..acc]
                False -> [0.0, ..acc]
              }
            })
              |> list.reverse(),
            [int.to_float(y)],
          ]
          Relative(_, y, from) -> {
            let from_pos = dict.get(variables, from) |> result.unwrap(0)
            [
              int.range(0, dict.size(variables), [], fn(acc, i) {
                case i == id_pos, i == from_pos {
                  True, _ -> [1.0, ..acc]
                  _, True -> [-1.0, ..acc]
                  _, _ -> [0.0, ..acc]
                }
              })
                |> list.reverse(),

              [int.to_float(y)],
            ]
          }
          Between(a, b) -> {
            let a_pos = dict.get(variables, a) |> result.unwrap(0)
            let b_pos = dict.get(variables, b) |> result.unwrap(0)
            [
              int.range(0, dict.size(variables), [], fn(acc, i) {
                case i == id_pos, i == a_pos, i == b_pos {
                  True, _, _ -> [-2.0, ..acc]
                  _, True, _ -> [1.0, ..acc]
                  _, _, True -> [1.0, ..acc]
                  _, _, _ -> [0.0, ..acc]
                }
              })
                |> list.reverse(),
              [0.0],
            ]
          }
        }
      })
    })
    |> list.transpose()
  let by = list.flatten(by)

  use solution_x <- result.try(solver.solve_parital_linear(ax, bx))
  use solution_y <- result.try(solver.solve_parital_linear(ay, by))

  let pos_x = dict.get(variables, "X") |> result.unwrap(0)
  use solution <- result.try(
    list.zip(solution_x, solution_y)
    |> list.index_map(fn(pos, i) { #(pos, i) })
    |> list.find_map(fn(pos_with_index) {
      case pos_with_index.1 == pos_x {
        True ->
          Ok(#(float.round(pos_with_index.0.0), float.round(pos_with_index.0.1)))
        False -> Error(Nil)
      }
    })
    |> result.replace_error("Failed to find the solution"),
  )

  io.println(
    "Day 7 - Part 2: "
    <> int.to_string(solution.0)
    <> ","
    <> int.to_string(solution.1),
  )
  Ok(Nil)
}

fn get_variables(instructions: List(Instruction)) -> List(String) {
  list.flat_map(instructions, fn(instruction) {
    case instruction {
      Relative(_, _, from) -> [from]
      Between(a, b) -> [a, b]
      _ -> []
    }
  })
}

fn resolve_location(
  id: String,
  instructions: dict.Dict(String, List(Instruction)),
) -> Result(#(Int, Int), String) {
  use list_instructions <- result.try(
    dict.get(instructions, id) |> result.replace_error("Failed to find " <> id),
  )
  list.find_map(list_instructions, fn(instruction) {
    case instruction {
      Exact(x, y) -> Ok(#(x, y))
      Relative(offset_x, offset_y, from) -> {
        use pos <- result.try(resolve_location(from, instructions))
        Ok(#(pos.0 + offset_x, pos.1 + offset_y))
      }
      Between(a, b) -> {
        use pos_a <- result.try(resolve_location(a, instructions))
        use pos_b <- result.try(resolve_location(b, instructions))
        Ok(#({ pos_a.0 + pos_b.0 } / 2, { pos_a.1 + pos_b.1 } / 2))
      }
    }
  })
  |> result.replace_error("Failed to find a valid instruction")
}

fn parse_instructions(
  filename: String,
) -> Result(dict.Dict(String, List(Instruction)), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  string.split(data, "\n")
  |> list.filter(fn(line) { !string.is_empty(line) })
  |> list.try_map(fn(line) {
    use #(id, rest) <- result.try(
      string.split_once(line, " is ")
      |> result.replace_error("Failed to read " <> line),
    )
    case string.split_once(rest, "at ") {
      Ok(#(_, rest)) -> {
        use #(x, y) <- result.try(
          string.split_once(rest, ",")
          |> result.replace_error("Failed to read " <> rest),
        )
        use x <- result.try(
          int.parse(x) |> result.replace_error("Invalid number " <> x),
        )
        use y <- result.try(
          int.parse(y) |> result.replace_error("Invalid number " <> y),
        )
        Ok(#(id, Exact(x, y)))
      }
      Error(_) ->
        case string.split_once(rest, " from ") {
          Ok(#(coordinates, from)) -> {
            use #(x, y) <- result.try(
              string.split_once(coordinates, ",")
              |> result.replace_error("Failed to read " <> coordinates),
            )
            use x <- result.try(
              int.parse(x) |> result.replace_error("Invalid number " <> x),
            )
            use y <- result.try(
              int.parse(y) |> result.replace_error("Invalid number " <> y),
            )
            Ok(#(id, Relative(x, y, from)))
          }
          Error(_) ->
            case string.split_once(rest, "between ") {
              Error(_) -> Error("Invalid instruction " <> line)
              Ok(#(_, rest)) -> {
                use #(a, b) <- result.try(
                  string.split_once(rest, " and ")
                  |> result.replace_error("Missing AND at " <> rest),
                )
                Ok(#(id, Between(a, b)))
              }
            }
        }
    }
  })
  |> result.map(fn(list) {
    list.fold(list, dict.new(), fn(acc, instruction) {
      dict.upsert(acc, instruction.0, fn(value) {
        case value {
          option.None -> [instruction.1]
          option.Some(values) -> [instruction.1, ..values]
        }
      })
    })
  })
}

type Instruction {
  Exact(x: Int, y: Int)
  Relative(x_offset: Int, y_offset: Int, from: String)
  Between(a: String, b: String)
}

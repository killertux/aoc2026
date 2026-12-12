import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/order
import gleam/result
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day11/example1.txt"),
    part1("src/day11/input1.txt"),
    // part2("src/day11/example1.txt"),
    part2("src/day11/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use instructions <- result.try(parse_instructions(filename))
  let result = execute_machine(2026, instructions)
  io.println("Day 11 - Part 1: " <> int.to_string(result))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use instructions <- result.try(parse_instructions(filename))
  use result <- result.try(
    execute_with_ranges(instructions, [
      #(-9_223_372_036_854_775_808, 9_223_372_036_854_775_807, 1),
    ])
    |> list.find_map(fn(range) {
      case range.0 >= 2026 && range.1 <= 2026 {
        True -> Ok(range.2)
        False -> Error(Nil)
      }
    })
    |> result.replace_error("Failed to find"),
  )

  io.println("Day 11 - Part 2: " <> int.to_string(result))
  Ok(Nil)
}

fn execute_with_ranges(
  instructions: List(Instruction),
  ranges: List(#(Int, Int, Int)),
) -> List(#(Int, Int, Int)) {
  case instructions {
    [] -> ranges
    [instruction, ..rest] -> {
      let ranges = case instruction {
        Add(x, option.None) ->
          list.map(ranges, fn(range) { #(range.0 + x, range.1 + x, range.2) })
        Sub(x, option.None) ->
          list.map(ranges, fn(range) { #(x - range.1, x - range.0, range.2) })
        Add(x, option.Some(GreaterThan(y))) ->
          list.flat_map(ranges, fn(range) {
            case range.0 > y, range.1 > y {
              True, True -> [#(range.0 + x, range.1 + x, range.2)]
              False, True -> [
                #(range.0, y, range.2),
                #(y + 1 + x, range.1 + x, range.2),
              ]
              _, _ -> [#(range.0, range.1, range.2)]
            }
          })
        Add(x, option.Some(LessThan(y))) ->
          list.flat_map(ranges, fn(range) {
            case range.0 < y, range.1 < y {
              True, True -> [#(range.0 + x, range.1 + x, range.2)]
              True, False -> [
                #(range.0 + x, y - 1 + x, range.2),
                #(y, range.1, range.2),
              ]
              _, _ -> [#(range.0, range.1, range.2)]
            }
          })
        Sub(x, option.Some(GreaterThan(y))) ->
          list.flat_map(ranges, fn(range) {
            case range.0 > y, range.1 > y {
              True, True -> [#(x - range.1, x - range.0, range.2)]
              False, True -> [
                #(range.0, y, range.2),
                #(x - range.1, x - y - 1, range.2),
              ]
              _, _ -> [#(range.0, range.1, range.2)]
            }
          })
        Sub(x, option.Some(LessThan(y))) ->
          list.flat_map(ranges, fn(range) {
            case range.0 < y, range.1 < y {
              True, True -> [#(x - range.1, x - range.0, range.2)]
              True, False -> [
                #(x - y + 1, x - range.0, range.2),
                #(y, range.1, range.2),
              ]
              _, _ -> [#(range.0, range.1, range.2)]
            }
          })
      }

      execute_with_ranges(
        rest,
        list.sort(ranges, fn(a, b) {
          case int.compare(a.0, b.0) {
            order.Eq -> int.compare(a.1, b.1)
            other -> other
          }
        })
          |> merge_ranges(),
      )
    }
  }
}

fn merge_ranges(ranges: List(#(Int, Int, Int))) -> List(#(Int, Int, Int)) {
  case ranges {
    [] -> []
    [a] -> [a]
    [a, b, ..rest] ->
      case b.0 <= a.1 {
        True ->
          case b.1 <= a.1 {
            True ->
              merge_ranges(
                [
                  #(a.0, b.0 - 1, a.2),
                  #(b.0, b.1, a.2 + b.2),
                  #(b.1 + 1, a.1, a.2),
                  ..rest
                ]
                |> list.filter(fn(range) { range.0 <= range.1 }),
              )
            False ->
              merge_ranges(
                [
                  #(a.0, b.0 - 1, a.2),
                  #(b.0, a.1, a.2 + b.2),
                  #(a.1 + 1, b.1, b.2),
                  ..rest
                ]
                |> list.filter(fn(range) { range.0 <= range.1 }),
              )
          }
        False -> [a, ..merge_ranges([b, ..rest])]
      }
  }
}

// fn execute_in_reverse(acc: Int, instructions: List(Instruction)) -> Int {
//   case instructions {
//     [] -> 1
//     [instruction, ..rest] -> {
//       let #(new_acc, conditional) = case instruction {
//         Add(x, conditional) -> #(acc - x, conditional)
//         Sub(x, conditional) -> #(x - acc, conditional)
//       }
//       case conditional {
//         option.None -> execute_in_reverse(new_acc, rest)
//         option.Some(GreaterThan(y)) -> {
//           {
//             case new_acc > y {
//               True -> execute_in_reverse(new_acc, rest)
//               False -> 0
//             }
//           }
//           + {
//             case acc <= y {
//               True -> execute_in_reverse(acc, rest)
//               False -> 0
//             }
//           }
//         }
//         option.Some(LessThan(y)) -> {
//           {
//             case new_acc < y {
//               True -> execute_in_reverse(new_acc, rest)
//               False -> 0
//             }
//           }
//           + {
//             case acc >= y {
//               True -> execute_in_reverse(acc, rest)
//               False -> 0
//             }
//           }
//         }
//       }
//     }
//   }
// }

fn execute_machine(acc: Int, instructions: List(Instruction)) -> Int {
  list.fold(instructions, acc, fn(acc, instruction) {
    echo instruction
    echo case instruction {
      Add(x, conditional) ->
        case conditional {
          option.None -> acc + x
          option.Some(GreaterThan(y)) ->
            case acc > y {
              True -> acc + x
              False -> acc
            }
          option.Some(LessThan(y)) ->
            case acc < y {
              True -> acc + x
              False -> acc
            }
        }
      Sub(x, conditional) ->
        case conditional {
          option.None -> x - acc
          option.Some(GreaterThan(y)) ->
            case acc > y {
              True -> x - acc
              False -> acc
            }
          option.Some(LessThan(y)) ->
            case acc < y {
              True -> x - acc
              False -> acc
            }
        }
    }
  })
}

fn parse_instructions(filename: String) -> Result(List(Instruction), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )

  string.split(data, "\n")
  |> list.filter(fn(line) { !string.is_empty(line) })
  |> list.try_map(fn(line) {
    use #(_, rest) <- result.try(
      string.split_once(line, " = ")
      |> result.replace_error("Failed to read line " <> line),
    )
    let assert [a, op, b, ..rest] = string.split(rest, " ")
    use conditional <- result.try(case rest {
      [] -> Ok(option.None)
      ["if", "acc", ">", y] ->
        int.parse(y)
        |> result.replace_error("Failed to read " <> y)
        |> result.map(fn(y) { option.Some(GreaterThan(y)) })
      ["if", "acc", "<", y] ->
        int.parse(y)
        |> result.replace_error("Failed to read " <> y)
        |> result.map(fn(y) { option.Some(LessThan(y)) })
      _ -> Error("Invalid conditional")
    })
    case op {
      "+" if a == "acc" ->
        int.parse(b)
        |> result.replace_error("Failed to read " <> b)
        |> result.map(fn(x) { Add(x, conditional) })
      "-" if b == "acc" ->
        int.parse(a)
        |> result.replace_error("Failed to read " <> a)
        |> result.map(fn(x) { Sub(x, conditional) })
      other -> Error("Invalid operator " <> other)
    }
  })
}

type Conditional {
  GreaterThan(y: Int)
  LessThan(y: Int)
}

type Instruction {
  Add(x: Int, conditional: option.Option(Conditional))
  Sub(x: Int, conditional: option.Option(Conditional))
}

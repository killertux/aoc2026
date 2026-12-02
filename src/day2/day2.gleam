import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/order
import gleam/result
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day2/example1.txt"),
    // part1("src/day2/example2.txt"),
    // part1("src/day2/example3.txt"),
    // part1("src/day2/example4.txt"),
    part1("src/day2/input1.txt"),
    // part2("src/day2/example5.txt"),
    // part2("src/day2/example6.txt"),
    // part2("src/day2/example7.txt"),
    // part2("src/day2/example8.txt"),
    part2("src/day2/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use instructions <- result.try(parse_instructions(filename))
  let result =
    list.fold(instructions, #(0, Red), fn(acc, instruction) {
      #(acc.0 + distance(instruction, acc.1), instruction)
    })
  io.println("Day 2 - Part 1: " <> int.to_string(result.0))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use instructions <- result.try(parse_instructions(filename))
  let instructions =
    list.sort(instructions, fn(a, b) {
      case a, b {
        Red, _ -> order.Lt
        Violet, Red -> order.Gt
        Violet, _ -> order.Lt
        Blue, Red -> order.Gt
        Blue, Violet -> order.Gt
        Blue, _ -> order.Lt
        Green, Red -> order.Gt
        Green, Violet -> order.Gt
        Green, Blue -> order.Gt
        Green, _ -> order.Lt
        Yellow, Red -> order.Gt
        Yellow, Violet -> order.Gt
        Yellow, Blue -> order.Gt
        Yellow, Green -> order.Gt
        Yellow, _ -> order.Lt
        _, _ -> order.Gt
      }
    })

  let result =
    list.fold(instructions, #(0, Red), fn(acc, instruction) {
      #(acc.0 + distance(instruction, acc.1), instruction)
    })
  io.println("Day 2 - Part 2: " <> int.to_string(result.0))
  Ok(Nil)
}

fn parse_instructions(filename: String) -> Result(List(Waypoint), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  string.trim(data)
  |> string.to_graphemes()
  |> list.try_map(fn(s) {
    case s {
      "r" -> Ok(Red)
      "o" -> Ok(Orange)
      "y" -> Ok(Yellow)
      "g" -> Ok(Green)
      "b" -> Ok(Blue)
      "v" -> Ok(Violet)
      other -> Error("Invalid waypoint " <> other)
    }
  })
}

fn distance(a: Waypoint, b: Waypoint) -> Int {
  let waypoints =
    dict.from_list([
      #(Red, 0),
      #(Orange, 1),
      #(Yellow, 2),
      #(Green, 3),
      #(Blue, 4),
      #(Violet, 5),
    ])
  let dist =
    { dict.get(waypoints, a) |> result.unwrap(0) }
    - { dict.get(waypoints, b) |> result.unwrap(0) }
  case dist <= 0 {
    True -> 6 + dist
    False -> dist
  }
}

type Waypoint {
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
}

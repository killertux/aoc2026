import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/set
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day5/example1.txt"),
    part1("src/day5/input1.txt"),
    // part2("src/day5/example1.txt"),
    part2("src/day5/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use buttons <- result.try(parse_buttons(filename))

  let result =
    possible_buttons(buttons)
    |> list.map(fn(buttons) { execute_buttons(buttons, "0") })
    |> list.unique()
    |> list.fold(0, fn(acc, result) {
      acc + { int.parse(result) |> result.unwrap(0) }
    })

  io.println("Day 5 - Part 1: " <> int.to_string(result))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use buttons <- result.try(parse_buttons(filename))

  let found_numbers = explore_buttons(buttons, "0", set.new())

  io.println(
    "Day 5 - Part 2: "
    <> int.to_string(
      found_numbers
      |> set.to_list()
      |> list.fold(0, fn(acc, display) {
        acc + { int.parse(display) |> result.unwrap(0) }
      }),
    ),
  )
  Ok(Nil)
}

fn explore_buttons(
  buttons: List(Button),
  display: String,
  found_displays: set.Set(String),
) -> set.Set(String) {
  list.fold(buttons, found_displays, fn(found_displays, button) {
    let new_display = execute_button(button, display)
    case string.length(new_display) > 4 {
      True -> found_displays
      False ->
        case set.contains(found_displays, new_display) {
          True -> found_displays
          False ->
            explore_buttons(
              buttons,
              new_display,
              set.insert(found_displays, new_display),
            )
        }
    }
  })
}

fn possible_buttons(buttons: List(Button)) -> List(List(Button)) {
  let buttons = [NoOp, ..buttons]
  internal_possible_buttons(buttons, [], 3)
}

fn internal_possible_buttons(
  buttons: List(Button),
  acc: List(List(Button)),
  size: Int,
) -> List(List(Button)) {
  case size == 0 {
    True -> acc
    False ->
      internal_possible_buttons(
        buttons,
        list.map(buttons, fn(button) {
          case acc {
            [] -> [[button]]
            values -> list.map(values, fn(v) { [button, ..v] })
          }
        })
          |> list.flatten,
        size - 1,
      )
  }
}

fn execute_buttons(buttons: List(Button), display: String) -> String {
  case buttons {
    [] -> display
    [button, ..rest] -> {
      let new_display = execute_button(button, display)
      case string.length(new_display) > 4 {
        True -> execute_buttons(rest, display)
        False -> execute_buttons(rest, new_display)
      }
    }
  }
}

fn execute_button(button: Button, display: String) -> String {
  case button {
    Number(n) ->
      case display {
        "0" -> int.to_string(n)
        _ -> display <> int.to_string(n)
      }
    Multiply(n) -> int.to_string({ int.parse(display) |> result.unwrap(0) } * n)

    Divide(n) -> int.to_string({ int.parse(display) |> result.unwrap(0) } / n)
    Replace(search, replace) ->
      string.replace(display, int.to_string(search), int.to_string(replace))
    Octal ->
      int.parse(display)
      |> result.unwrap(0)
      |> int.to_base_string(8)
      |> result.unwrap("0")
    Backspace ->
      case string.length(display) {
        1 -> "0"
        _ -> string.drop_end(display, 1)
      }
    NoOp -> display
  }
}

fn parse_buttons(filename: String) -> Result(List(Button), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  string.split(string.trim(data), " ")
  |> list.try_map(fn(part) {
    let part = string.remove_suffix(part, "]")
    let part = string.remove_prefix(part, "[")
    case part {
      "bksp" -> Ok(Backspace)
      "oct" -> Ok(Octal)
      x -> {
        case string.split_once(x, "*") {
          Ok(#(_, v)) ->
            int.parse(v)
            |> result.replace_error("Failed to parse " <> v)
            |> result.map(fn(v) { Multiply(v) })
          Error(_) ->
            case string.split_once(x, "/") {
              Ok(#(_, v)) ->
                int.parse(v)
                |> result.replace_error("Failed to parse " <> v)
                |> result.map(fn(v) { Divide(v) })
              Error(_) ->
                case string.split_once(x, "->") {
                  Ok(#(v1, v2)) ->
                    result.all([int.parse(v1), int.parse(v2)])
                    |> result.replace_error(
                      "Failed to parse either " <> v1 <> " or " <> v2,
                    )
                    |> result.map(fn(v) {
                      let assert [v1, v2] = v
                      Replace(v1, v2)
                    })
                  Error(_) ->
                    int.parse(x)
                    |> result.replace_error("Failed to parse " <> x)
                    |> result.map(fn(v) { Number(v) })
                }
            }
        }
      }
    }
  })
}

type Button {
  Number(Int)
  Multiply(Int)
  Divide(Int)
  Replace(Int, Int)
  Octal
  Backspace
  NoOp
}

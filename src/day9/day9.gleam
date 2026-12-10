import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/result
import gleam/set
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day9/example2.txt"),
    part1("src/day9/input1.txt"),
    // part2("src/day9/example1.txt"),
    // part2("src/day9/example2.txt"),
    part2("src/day9/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use board <- result.try(parse_board(filename))
  use board <- result.try(
    deduct_traces(board) |> result.replace_error("Failed to deduct traces"),
  )
  let time = time_to_print(board)
  // print_board(board)
  //
  io.println("Day 9 - Part 1: " <> int.to_string(time))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use board <- result.try(parse_board(filename))
  use board <- result.try(
    fill_board(board)
    |> result.replace_error("Failed to find a valid board"),
  )
  let time = time_to_print(board)
  // print_board(board)
  //
  io.println("Day 9 - Part 2: " <> int.to_string(time))
  Ok(Nil)
}

fn time_to_print(board: dict.Dict(#(Int, Int), Tile)) -> Int {
  dict.to_list(board)
  |> list.filter_map(fn(tile) {
    case tile.1 {
      Obstruction -> Error(Nil)
      DamagedTrace -> Error(Nil)
      VerticalTrace -> Ok(#(tile.0, 2))
      HorizontalTrace -> Ok(#(tile.0, 3))
      SouthEastTrace -> Ok(#(tile.0, 5))
      SouthWestTrace -> Ok(#(tile.0, 7))
      NorthEastTrace -> Ok(#(tile.0, 11))
      NorthWestTrace -> Ok(#(tile.0, 13))
    }
  })
  |> list.fold(0, fn(acc, base_time) {
    acc + { base_time.1 * { 1 + base_time.0.1 + 1000 * base_time.0.0 } }
  })
}

fn fill_board(
  board: dict.Dict(#(Int, Int), Tile),
) -> Result(dict.Dict(#(Int, Int), Tile), Nil) {
  case deduct_traces(board) {
    Ok(board) ->
      case
        dict.to_list(board) |> list.find(fn(tile) { tile.1 == DamagedTrace })
      {
        Error(_) ->
          case is_full_cycle(#(0, 0), board, set.new()) {
            True -> Ok(board)
            False -> Error(Nil)
          }
        Ok(tile) -> {
          get_possible_traces(board, tile.0)
          |> list.find_map(fn(p_trace) {
            fill_board(dict.insert(board, tile.0, p_trace))
          })
        }
      }
    Error(option.None) -> Error(Nil)
    Error(option.Some(board)) -> Ok(board)
  }
}

fn not_visited_neighbours(
  pos: #(Int, Int),
  trace: Tile,
  visited: set.Set(#(Int, Int)),
) -> List(#(Int, Int)) {
  case neighbours_to_connect(pos, trace) {
    Ok(#(a, b)) ->
      [a, b] |> list.filter(fn(pos) { !set.contains(visited, pos) })
    Error(_) -> []
  }
}

fn neighbours_to_connect(
  pos: #(Int, Int),
  trace: Tile,
) -> Result(#(#(Int, Int), #(Int, Int)), Nil) {
  case trace {
    Obstruction -> Error(Nil)
    DamagedTrace -> Error(Nil)
    HorizontalTrace -> Ok(#(#(pos.0 - 1, pos.1), #(pos.0 + 1, pos.1)))
    VerticalTrace -> Ok(#(#(pos.0, pos.1 - 1), #(pos.0, pos.1 + 1)))
    NorthEastTrace -> Ok(#(#(pos.0, pos.1 - 1), #(pos.0 + 1, pos.1)))
    NorthWestTrace -> Ok(#(#(pos.0, pos.1 - 1), #(pos.0 - 1, pos.1)))
    SouthEastTrace -> Ok(#(#(pos.0, pos.1 + 1), #(pos.0 + 1, pos.1)))
    SouthWestTrace -> Ok(#(#(pos.0, pos.1 + 1), #(pos.0 - 1, pos.1)))
  }
}

fn deduct_traces(
  board: dict.Dict(#(Int, Int), Tile),
) -> Result(
  dict.Dict(#(Int, Int), Tile),
  option.Option(dict.Dict(#(Int, Int), Tile)),
) {
  case find_stretches(board) {
    Ok(stretches) -> {
      use #(board, mutated) <- result.try(
        dict.to_list(board)
        |> list.filter(fn(tile) { tile.1 == DamagedTrace })
        |> list.try_fold(#(board, False), fn(acc, tile) {
          let possible_traces = get_possible_traces(acc.0, tile.0)
          let filtered_possible_traces =
            possible_traces
            |> list.filter(fn(trace) {
              !closes_loop(stretches, board, tile.0, trace)
            })
          let possible_traces = case list.length(filtered_possible_traces) {
            0 -> {
              let local = [
                tile.0,
                #(tile.0.0 - 1, tile.0.1),
                #(tile.0.0 + 1, tile.0.1),
                #(tile.0.0, tile.0.1 - 1),
                #(tile.0.0, tile.0.1 + 1),
              ]
              case
                dict.to_list(board)
                |> list.filter(fn(tile) { tile.1 == DamagedTrace })
                |> list.filter(fn(tile) { !list.contains(local, tile.0) })
                |> list.length()
                == 0
              {
                True -> possible_traces
                False -> filtered_possible_traces
              }
            }
            _ -> filtered_possible_traces
          }
          case possible_traces {
            [trace] -> {
              Ok(#(dict.insert(acc.0, tile.0, trace), True))
            }
            [] -> Error(option.None)
            _ -> Ok(acc)
          }
        }),
      )
      case mutated {
        True -> deduct_traces(board)
        False -> Ok(board)
      }
    }
    Error(_) ->
      case is_full_cycle(#(0, 0), board, set.new()) {
        True -> Error(option.Some(board))
        False -> Error(option.None)
      }
  }
}

fn closes_loop(stretches, board, pos, trace) -> Bool {
  let assert Ok(#(a, b)) = neighbours_to_connect(pos, trace)
  let connected = connected_neighbours(pos, board)
  case list.contains(connected, a), list.contains(connected, b) {
    True, False -> dict.get(stretches, pos) == Ok(b)
    False, True -> dict.get(stretches, pos) == Ok(a)
    False, False -> dict.get(stretches, a) == Ok(b)
    True, True -> False
  }
}

fn is_full_cycle(
  pos: #(Int, Int),
  board: dict.Dict(#(Int, Int), Tile),
  visited: set.Set(#(Int, Int)),
) -> Bool {
  let visited = set.insert(visited, pos)

  case
    not_visited_neighbours(
      pos,
      dict.get(board, pos) |> result.unwrap(Obstruction),
      visited,
    )
    |> list.first()
  {
    Ok(next) -> is_full_cycle(next, board, visited)
    Error(_) ->
      dict.to_list(board)
      |> list.filter(fn(tile) { tile.1 != Obstruction })
      |> list.length()
      == set.size(visited)
  }
}

fn find_stretches(board) -> Result(dict.Dict(#(Int, Int), #(Int, Int)), Nil) {
  dict.to_list(board)
  |> list.try_fold(dict.new(), fn(ends, tile) {
    case neighbours_to_connect(tile.0, tile.1) {
      Error(_) ->
        case connected_neighbours(tile.0, board) {
          [] -> Ok(ends)
          [a] ->
            case dict.get(ends, a) {
              Ok(other) ->
                Ok(
                  ends
                  |> dict.drop([a])
                  |> dict.insert(tile.0, other)
                  |> dict.insert(other, tile.0),
                )
              Error(_) -> Ok(dict.insert(ends, tile.0, tile.0))
            }
          _ -> Ok(ends)
        }
      Ok(#(a, b)) ->
        case dict.get(ends, a), dict.get(ends, b) {
          Ok(other_a), Ok(_) if other_a == b -> Error(Nil)
          Ok(other_a), Ok(other_b) ->
            Ok(
              ends
              |> dict.drop([a, b])
              |> dict.insert(other_a, other_b)
              |> dict.insert(other_b, other_a),
            )
          Ok(other), Error(_) ->
            Ok(
              ends
              |> dict.drop([a])
              |> dict.insert(tile.0, other)
              |> dict.insert(other, tile.0),
            )
          Error(_), Ok(other) ->
            Ok(
              ends
              |> dict.drop([b])
              |> dict.insert(tile.0, other)
              |> dict.insert(other, tile.0),
            )
          Error(_), Error(_) -> Ok(dict.insert(ends, tile.0, tile.0))
        }
    }
  })
}

fn connected_neighbours(
  pos: #(Int, Int),
  board: dict.Dict(#(Int, Int), Tile),
) -> List(#(Int, Int)) {
  [
    case dict.get(board, #(pos.0, pos.1 - 1)) {
      Ok(VerticalTrace) | Ok(SouthEastTrace) | Ok(SouthWestTrace) ->
        Ok(#(pos.0, pos.1 - 1))
      _ -> Error(Nil)
    },
    case dict.get(board, #(pos.0, pos.1 + 1)) {
      Ok(VerticalTrace) | Ok(NorthEastTrace) | Ok(NorthWestTrace) ->
        Ok(#(pos.0, pos.1 + 1))
      _ -> Error(Nil)
    },
    case dict.get(board, #(pos.0 - 1, pos.1)) {
      Ok(HorizontalTrace) | Ok(SouthEastTrace) | Ok(NorthEastTrace) ->
        Ok(#(pos.0 - 1, pos.1))
      _ -> Error(Nil)
    },
    case dict.get(board, #(pos.0 + 1, pos.1)) {
      Ok(HorizontalTrace) | Ok(SouthWestTrace) | Ok(NorthWestTrace) ->
        Ok(#(pos.0 + 1, pos.1))
      _ -> Error(Nil)
    },
  ]
  |> list.filter_map(fn(x) { x })
}

fn get_possible_traces(
  board: dict.Dict(#(Int, Int), Tile),
  pos: #(Int, Int),
) -> List(Tile) {
  let top = dict.get(board, #(pos.0, pos.1 - 1))
  let top_is_obstructed = case top {
    Error(_) -> True
    Ok(Obstruction) -> True
    Ok(HorizontalTrace) -> True
    Ok(NorthEastTrace) -> True
    Ok(NorthWestTrace) -> True
    Ok(_) -> False
  }
  let top_is_connected = case top {
    Ok(VerticalTrace) -> True
    Ok(SouthEastTrace) -> True
    Ok(SouthWestTrace) -> True
    _ -> False
  }
  let down = dict.get(board, #(pos.0, pos.1 + 1))
  let down_is_obstructed = case down {
    Error(_) -> True
    Ok(Obstruction) -> True
    Ok(HorizontalTrace) -> True
    Ok(SouthEastTrace) -> True
    Ok(SouthWestTrace) -> True
    Ok(_) -> False
  }
  let down_is_connected = case down {
    Ok(VerticalTrace) -> True
    Ok(NorthEastTrace) -> True
    Ok(NorthWestTrace) -> True
    _ -> False
  }
  let left = dict.get(board, #(pos.0 - 1, pos.1))
  let left_is_obstructed = case left {
    Error(_) -> True
    Ok(Obstruction) -> True
    Ok(VerticalTrace) -> True
    Ok(NorthWestTrace) -> True
    Ok(SouthWestTrace) -> True
    Ok(_) -> False
  }
  let left_is_connected = case left {
    Ok(HorizontalTrace) -> True
    Ok(NorthEastTrace) -> True
    Ok(SouthEastTrace) -> True
    _ -> False
  }
  let right = dict.get(board, #(pos.0 + 1, pos.1))
  let right_is_obstructed = case right {
    Error(_) -> True
    Ok(Obstruction) -> True
    Ok(VerticalTrace) -> True
    Ok(NorthEastTrace) -> True
    Ok(SouthEastTrace) -> True
    Ok(_) -> False
  }
  let right_is_connected = case right {
    Ok(HorizontalTrace) -> True
    Ok(NorthWestTrace) -> True
    Ok(SouthWestTrace) -> True
    _ -> False
  }

  let possible_traces =
    [
      HorizontalTrace,
      VerticalTrace,
      NorthEastTrace,
      NorthWestTrace,
      SouthEastTrace,
      SouthWestTrace,
    ]
    |> list.filter(fn(possible_trace) {
      case top_is_connected, top_is_obstructed {
        True, _ ->
          list.contains(
            [VerticalTrace, NorthEastTrace, NorthWestTrace],
            possible_trace,
          )
        _, True ->
          !list.contains(
            [VerticalTrace, NorthEastTrace, NorthWestTrace],
            possible_trace,
          )
        _, _ -> True
      }
    })
    |> list.filter(fn(possible_trace) {
      case down_is_connected, down_is_obstructed {
        True, _ ->
          list.contains(
            [VerticalTrace, SouthEastTrace, SouthWestTrace],
            possible_trace,
          )
        _, True ->
          !list.contains(
            [VerticalTrace, SouthEastTrace, SouthWestTrace],
            possible_trace,
          )
        _, _ -> True
      }
    })
    |> list.filter(fn(possible_trace) {
      case left_is_connected, left_is_obstructed {
        True, _ ->
          list.contains(
            [HorizontalTrace, NorthWestTrace, SouthWestTrace],
            possible_trace,
          )
        _, True ->
          !list.contains(
            [HorizontalTrace, NorthWestTrace, SouthWestTrace],
            possible_trace,
          )
        _, _ -> True
      }
    })
    |> list.filter(fn(possible_trace) {
      case right_is_connected, right_is_obstructed {
        True, _ ->
          list.contains(
            [HorizontalTrace, NorthEastTrace, SouthEastTrace],
            possible_trace,
          )
        _, True ->
          !list.contains(
            [HorizontalTrace, NorthEastTrace, SouthEastTrace],
            possible_trace,
          )
        _, _ -> True
      }
    })
  possible_traces
}

fn parse_board(
  filename: String,
) -> Result(dict.Dict(#(Int, Int), Tile), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  string.split(data, "\n")
  |> list.filter(fn(line) { !string.is_empty(line) })
  |> list.index_map(fn(line, y) {
    string.to_graphemes(line)
    |> list.index_map(fn(tile, x) {
      case tile {
        "#" -> Ok(#(#(x, y), Obstruction))
        "." -> Ok(#(#(x, y), DamagedTrace))
        "|" -> Ok(#(#(x, y), VerticalTrace))
        "-" -> Ok(#(#(x, y), HorizontalTrace))
        "F" -> Ok(#(#(x, y), SouthEastTrace))
        "7" -> Ok(#(#(x, y), SouthWestTrace))
        "L" -> Ok(#(#(x, y), NorthEastTrace))
        "J" -> Ok(#(#(x, y), NorthWestTrace))
        other -> Error("Invalid tile " <> other)
      }
    })
  })
  |> list.flatten()
  |> list.try_map(fn(x) { x })
  |> result.map(fn(list) { dict.from_list(list) })
}

type Tile {
  Obstruction
  DamagedTrace
  VerticalTrace
  HorizontalTrace
  NorthEastTrace
  NorthWestTrace
  SouthEastTrace
  SouthWestTrace
}
// fn print_board(board: dict.Dict(#(Int, Int), Tile)) -> Nil {
//   let positions = dict.keys(board)
//   let max_x = list.fold(positions, 0, fn(acc, pos) { int.max(acc, pos.0) })
//   let max_y = list.fold(positions, 0, fn(acc, pos) { int.max(acc, pos.1) })
//   int.range(from: 0, to: max_y + 1, with: "", run: fn(output, y) {
//     let row =
//       int.range(from: 0, to: max_x + 1, with: "", run: fn(row, x) {
//         case dict.get(board, #(x, y)) {
//           Ok(tile) -> row <> tile_to_string(tile)
//           Error(_) -> row <> " "
//         }
//       })
//     output <> row <> "\n"
//   })
//   |> io.print()
// }
//
// fn tile_to_string(tile: Tile) -> String {
//   case tile {
//     Obstruction -> "#"
//     DamagedTrace -> "."
//     VerticalTrace -> "|"
//     HorizontalTrace -> "-"
//     SouthEastTrace -> "F"
//     SouthWestTrace -> "7"
//     NorthEastTrace -> "L"
//     NorthWestTrace -> "J"
//   }
// }

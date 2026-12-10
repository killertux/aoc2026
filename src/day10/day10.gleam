import gleam/dict
import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/set
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day10/example1.txt"),
    part1("src/day10/input1.txt"),
    // part2("src/day10/example1.txt"),
    part2("src/day10/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use regions <- result.try(parse_regions(filename))
  let result =
    list.map(regions, fn(region) {
      let shetlers =
        set.to_list(region.sheleters) |> list.map(fn(p) { #(p, 0) })
      let distances =
        distance_to_shelters(
          set.to_list(region.sheleters) |> list.map(fn(p) { #(p, 0) }),
          region.paths,
          dict.from_list(shetlers),
        )
      list.map(set.to_list(region.robots), fn(robot) {
        dict.get(distances, robot) |> result.unwrap(0)
      })
      |> list.fold(0, fn(acc, d) { acc + d })
    })
    |> list.fold(1, fn(acc, n) { acc * n })
  io.println("Day 10 - Part 1: " <> int.to_string(result))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use regions <- result.try(parse_regions(filename))
  let result =
    list.map(regions, fn(region) {
      let robots = set.to_list(region.robots)
      let shetlers =
        set.to_list(region.sheleters) |> list.map(fn(p) { #(p, 0) })
      let distances =
        distance_to_shelters(
          set.to_list(region.sheleters) |> list.map(fn(p) { #(p, 0) }),
          region.paths,
          dict.from_list(shetlers),
        )

      fastest_path(
        [Node(robots, g: 0, h: 0, f: 0)],
        set.new(),
        region.paths,
        distances,
      )
      |> result.unwrap(0)
    })
    |> list.fold(1, fn(acc, n) { acc * n })
  io.println("Day 10 - Part 2: " <> int.to_string(result))
  Ok(Nil)
}

type Node {
  Node(positions: List(#(Int, Int)), g: Int, h: Int, f: Int)
}

fn fastest_path(
  open: List(Node),
  closed: set.Set(List(#(Int, Int))),
  paths: set.Set(#(Int, Int)),
  distances: dict.Dict(#(Int, Int), Int),
) -> Result(Int, Nil) {
  case
    list.find(open, fn(node) {
      list.all(node.positions, fn(pos) { dict.get(distances, pos) == Ok(0) })
    })
  {
    Ok(node) -> Ok(node.g)
    Error(_) -> {
      case list.sort(open, fn(a, b) { int.compare(a.f, b.f) }) {
        [] -> Error(Nil)
        [current, ..rest_open] -> {
          let closed = set.insert(closed, current.positions)
          let new_nodes =
            [Left, Right, Top, Down]
            |> list.map(fn(move) {
              case move {
                Left ->
                  list.map(current.positions, fn(pos) {
                    let new_pos = #(pos.0 - 1, pos.1)
                    case set.contains(paths, new_pos) {
                      True -> new_pos
                      False -> pos
                    }
                  })
                Right ->
                  list.map(current.positions, fn(pos) {
                    let new_pos = #(pos.0 + 1, pos.1)
                    case set.contains(paths, new_pos) {
                      True -> new_pos
                      False -> pos
                    }
                  })
                Top ->
                  list.map(current.positions, fn(pos) {
                    let new_pos = #(pos.0, pos.1 - 1)
                    case set.contains(paths, new_pos) {
                      True -> new_pos
                      False -> pos
                    }
                  })
                Down ->
                  list.map(current.positions, fn(pos) {
                    let new_pos = #(pos.0, pos.1 + 1)
                    case set.contains(paths, new_pos) {
                      True -> new_pos
                      False -> pos
                    }
                  })
              }
            })
            |> list.filter(fn(p) { !set.contains(closed, p) })
            |> list.map(fn(p) {
              let h =
                list.map(p, fn(p) { dict.get(distances, p) |> result.unwrap(0) })
                |> list.max(int.compare)
                |> result.unwrap(0)
              #(
                p,
                Node(positions: p, g: current.g + 1, h: h, f: current.g + 1 + h),
              )
            })
            |> dict.from_list()

          let #(open, new_nodes) =
            list.fold(rest_open, #([], new_nodes), fn(acc, node) {
              case dict.get(acc.1, node.positions) {
                Ok(new_node) ->
                  case new_node.f < node.f {
                    True -> #(
                      [new_node, ..acc.0],
                      dict.drop(acc.1, [node.positions]),
                    )
                    False -> #(
                      [node, ..acc.0],
                      dict.drop(acc.1, [node.positions]),
                    )
                  }
                Error(_) -> #([node, ..acc.0], acc.1)
              }
            })
          let open =
            list.append(
              open,
              dict.to_list(new_nodes) |> list.map(fn(node) { node.1 }),
            )
          fastest_path(open, closed, paths, distances)
        }
      }
    }
  }
}

fn distance_to_shelters(
  frontier: List(#(#(Int, Int), Int)),
  paths: set.Set(#(Int, Int)),
  known: dict.Dict(#(Int, Int), Int),
) -> dict.Dict(#(Int, Int), Int) {
  case frontier {
    [] -> known
    [current, ..rest_frontier] -> {
      let new_options =
        [Left, Right, Top, Down]
        |> list.map(fn(move) {
          case move {
            Left -> #(#(current.0.0 - 1, current.0.1), current.1 + 1)
            Right -> #(#(current.0.0 + 1, current.0.1), current.1 + 1)
            Top -> #(#(current.0.0, current.0.1 - 1), current.1 + 1)
            Down -> #(#(current.0.0, current.0.1 + 1), current.1 + 1)
          }
        })
        |> list.filter(fn(p) { set.contains(paths, p.0) })
        |> list.filter(fn(p) { dict.get(known, p.0) |> result.is_error() })
      let known =
        list.fold(new_options, known, fn(known, p) {
          dict.insert(known, p.0, p.1)
        })
      let frontier = list.append(rest_frontier, new_options)
      distance_to_shelters(frontier, paths, known)
    }
  }
  // case set.contains(sheleters, pos) {
  //   True -> Ok(path)
  //   False -> {
  //     [Left, Right, Top, Down]
  //     |> list.map(fn(move) {
  //       case move {
  //         Left -> #(Left, #(pos.0 - 1, pos.1))
  //         Right -> #(Right, #(pos.0 + 1, pos.1))
  //         Top -> #(Top, #(pos.0, pos.1 - 1))
  //         Down -> #(Down, #(pos.0, pos.1 + 1))
  //       }
  //     })
  //     |> list.filter(fn(p_move) { set.contains(paths, p_move.1) })
  //     |> list.filter_map(fn(p_move) {
  //       find_robot_path(p_move.1, set.delete(paths, p_move.1), sheleters, [
  //         p_move.0,
  //         ..path
  //       ])
  //     })
  //     |> list.max(fn(p_a, p_b) {
  //       int.compare(list.length(p_b), list.length(p_a))
  //     })
  //   }
  // }
}

fn parse_regions(filename: String) -> Result(List(Region), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )

  Ok(
    string.split(data, "\n\n")
    |> list.map(fn(r) {
      let #(paths, robots, shelters) =
        string.split(r, "\n")
        |> list.index_map(fn(line, y) {
          string.to_graphemes(line)
          |> list.index_map(fn(c, x) {
            case c {
              "." -> Ok(#(Path, #(x, y)))
              "@" -> Ok(#(Robot, #(x, y)))
              "S" -> Ok(#(Shelter, #(x, y)))
              _ -> Error(Nil)
            }
          })
        })
        |> list.flatten()
        |> list.filter_map(fn(x) { x })
        |> list.fold(#([], [], []), fn(acc, current) {
          case current.0 {
            Path -> #([current.1, ..acc.0], acc.1, acc.2)
            Robot -> #([current.1, ..acc.0], [current.1, ..acc.1], acc.2)
            Shelter -> #([current.1, ..acc.0], acc.1, [current.1, ..acc.2])
          }
        })
      Region(
        robots: set.from_list(robots),
        sheleters: set.from_list(shelters),
        paths: set.from_list(paths),
      )
    }),
  )
}

type TileType {
  Robot
  Path
  Shelter
}

type Region {
  Region(
    robots: set.Set(#(Int, Int)),
    sheleters: set.Set(#(Int, Int)),
    paths: set.Set(#(Int, Int)),
  )
}

type Move {
  Left
  Right
  Top
  Down
}

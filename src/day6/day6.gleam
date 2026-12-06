import gleam/dict
import gleam/float
import gleam/int
import gleam/io
import gleam/list
import gleam/option
import gleam/result
import gleam/string
import simplifile
import util

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day6/example1.txt"),
    part1("src/day6/input1.txt"),
    // part2(
    //   "src/day6/example1.txt",
    //   dict.from_list([#(1, #(11, 20)), #(2, #(10, 22)), #(3, #(12, 20))]),
    //   7,
    // ),
    part2(
      "src/day6/input1.txt",
      dict.from_list([#(1, #(47, 30)), #(2, #(29, 59)), #(3, #(56, 35))]),
      2026,
    ),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use light_graph <- result.try(parse_lights(filename))
  let result =
    dict.keys(light_graph)
    |> list.map(fn(id) { #(id, average_distance(light_graph, id)) })
    |> list.max(fn(a, b) { float.compare(b.1, a.1) })
    |> result.unwrap(#(0, 0.0))

  io.println("Day 6 - Part 1: " <> int.to_string(result.0))
  Ok(Nil)
}

fn part2(
  filename: String,
  anchors: dict.Dict(Int, #(Int, Int)),
  desired_pos_id: Int,
) -> Result(Nil, String) {
  use light_graph <- result.try(parse_lights(filename))

  let node1_pos = dict.get(anchors, 1) |> result.unwrap(#(0, 0))
  use positions <- result.try(
    find_positions(light_graph, [1], dict.from_list([#(1, node1_pos)]), anchors)
    |> result.replace_error("Failed to find a organization that works"),
  )

  let pos = dict.get(positions, desired_pos_id) |> result.unwrap(#(0, 0))

  io.println(
    "Day 6 - Part 2: " <> int.to_string(pos.0) <> "," <> int.to_string(pos.1),
  )
  Ok(Nil)
}

fn find_positions(
  light_graph: dict.Dict(Int, List(Int)),
  queue: List(Int),
  positions: dict.Dict(Int, #(Int, Int)),
  anchors: dict.Dict(Int, #(Int, Int)),
) -> Result(dict.Dict(Int, #(Int, Int)), Nil) {
  case queue {
    [] -> Ok(positions)
    [current, ..rest] -> {
      let is_valid_anchor = case dict.get(anchors, current) {
        Ok(pos) -> {
          let current_pos =
            dict.get(positions, current)
            |> result.unwrap(#(0, 0))
          case current_pos == pos {
            True -> True
            False -> False
          }
        }
        Error(_) -> True
      }
      case is_valid_anchor {
        True -> {
          let positions_map =
            dict.to_list(positions)
            |> list.map(fn(p) { #(p.1, p.0) })
            |> dict.from_list
          let current_position =
            dict.get(positions, current) |> result.unwrap(#(0, 0))
          let neighbours = dict.get(light_graph, current) |> result.unwrap([])

          let unvistied_neighbours =
            list.filter(neighbours, fn(n) { !dict.has_key(positions, n) })
          let visited_neighbours =
            list.filter(neighbours, fn(n) { dict.has_key(positions, n) })
          let possible_positions = [
            #(current_position.0 - 1, current_position.1),
            #(current_position.0 + 1, current_position.1),
            #(current_position.0, current_position.1 - 1),
            #(current_position.0, current_position.1 + 1),
          ]

          let valid_neighbours =
            visited_neighbours
            |> list.all(fn(id) {
              let position = dict.get(positions, id) |> result.unwrap(#(0, 0))
              list.contains(possible_positions, position)
            })
          let possible_positions =
            possible_positions
            |> list.filter(fn(pos) { !dict.has_key(positions_map, pos) })
          case
            list.length(possible_positions) >= list.length(unvistied_neighbours)
            && valid_neighbours
          {
            False -> Error(Nil)
            True -> {
              util.permutations_of_size(
                possible_positions,
                list.length(unvistied_neighbours),
              )
              |> list.find_map(fn(combination) {
                let positions =
                  list.zip(combination, unvistied_neighbours)
                  |> list.fold(positions, fn(positions, comb) {
                    dict.insert(positions, comb.1, comb.0)
                  })
                find_positions(
                  light_graph,
                  list.append(rest, unvistied_neighbours),
                  positions,
                  anchors,
                )
              })
            }
          }
        }
        False -> Error(Nil)
      }
    }
  }
}

fn average_distance(light_graph: dict.Dict(Int, List(Int)), id: Int) -> Float {
  let distances =
    calculate_distances(light_graph, [id], dict.from_list([#(id, 0)]))
  int.to_float(list.fold(dict.values(distances), 0, fn(acc, v) { acc + v }))
  /. int.to_float(dict.size(distances))
}

fn calculate_distances(
  light_graph: dict.Dict(Int, List(Int)),
  queue: List(Int),
  distances: dict.Dict(Int, Int),
) -> dict.Dict(Int, Int) {
  case queue {
    [] -> distances
    [current, ..rest] -> {
      let current_distance = dict.get(distances, current) |> result.unwrap(0)
      let neighbours = dict.get(light_graph, current) |> result.unwrap([])
      let unvisited_neighbours =
        list.filter(neighbours, fn(neighbour) {
          !dict.has_key(distances, neighbour)
        })
      let distances =
        unvisited_neighbours
        |> list.fold(distances, fn(distances, neighbour) {
          dict.insert(distances, neighbour, current_distance + 1)
        })
      calculate_distances(
        light_graph,
        list.append(rest, unvisited_neighbours),
        distances,
      )
    }
  }
}

fn parse_lights(filename: String) -> Result(dict.Dict(Int, List(Int)), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  use entries <- result.try(
    string.split(data, "\n")
    |> list.filter(fn(line) { !string.is_empty(line) })
    |> list.try_map(fn(line) {
      use #(id, connected_part) <- result.try(
        string.split_once(line, "-")
        |> result.replace_error("Failed to read line" <> line),
      )
      use id <- result.try(
        int.parse(id) |> result.replace_error("Failed to read id " <> id),
      )
      use connected_ids <- result.try(
        string.split(connected_part, ",")
        |> list.try_map(fn(id) {
          int.parse(id) |> result.replace_error("Failed to read id " <> id)
        }),
      )
      Ok(#(id, connected_ids))
    }),
  )
  list.fold(entries, dict.new(), fn(map, entry) {
    let updated_map =
      dict.upsert(map, entry.0, fn(value) {
        case value {
          option.None -> entry.1
          option.Some(values) -> list.append(values, entry.1) |> list.unique()
        }
      })
    list.fold(entry.1, updated_map, fn(map, id) {
      dict.upsert(map, id, fn(value) {
        case value {
          option.None -> [entry.0]
          option.Some(values) -> [entry.0, ..values]
        }
      })
    })
  })
  |> Ok
}

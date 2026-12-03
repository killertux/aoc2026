import gleam/int
import gleam/io
import gleam/list
import gleam/order
import gleam/result
import gleam/set
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    // part1("src/day3/example1.txt"),
    // part1("src/day3/example2.txt"),
    // part1("src/day3/example3.txt"),
    // part1("src/day3/example4.txt"),
    // part1("src/day3/example5.txt"),
    part1("src/day3/input1.txt"),
    // part2("src/day3/example6.txt"),
    // part2("src/day3/example7.txt"),
    // part2("src/day3/example8.txt"),
    // part2("src/day3/example9.txt"),
    part2("src/day3/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use map <- result.try(parse_map(filename))
  let result =
    int.range(0, map.width, 0, fn(acc, x) {
      int.range(0, map.height, acc, fn(acc, y) {
        case set.contains(map.trees, Pos(x, y)) {
          True ->
            int.range(1, map.width - x, acc, fn(acc, size) {
              case is_square_part_1(map.trees, Pos(x, y), size) {
                True -> acc + 1
                False -> acc
              }
            })
          False -> acc
        }
      })
    })

  io.println("Day 3 - Part 1: " <> int.to_string(result))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use map <- result.try(parse_map(filename))
  let result =
    int.range(0, map.width, set.new(), fn(acc, x) {
      int.range(0, map.height, acc, fn(acc, y) {
        case set.contains(map.trees, Pos(x, y)) {
          True -> find_squares(map.trees, Pos(x, y), acc)
          False -> acc
        }
      })
    })

  io.println(
    "Day 3 - Part 2: " <> int.to_string(set.to_list(result) |> list.length()),
  )
  Ok(Nil)
}

fn find_squares(
  trees: set.Set(Pos),
  p1: Pos,
  squares: set.Set(List(Pos)),
) -> set.Set(List(Pos)) {
  set.filter(trees, fn(p2) { p2.x >= p1.x && p2.y >= p1.y && p1 != p2 })
  |> set.to_list()
  |> list.map(fn(p2) {
    let theta1 = p2.x - p1.x
    let theta2 = p2.y - p1.y
    let p3 = Pos(p2.x - theta2, p2.y + theta1)
    let p4 = Pos(p3.x - theta1, p3.y - theta2)
    #(p1, p2, p3, p4)
  })
  |> list.filter(fn(square) {
    let #(p1, p2, p3, p4) = square
    case set.contains(trees, p3) && set.contains(trees, p4) {
      True -> !set.contains(squares, sorted_points([p1, p2, p3, p4]))
      False -> False
    }
  })
  |> list.fold(squares, fn(acc, square) {
    let #(p1, p2, p3, p4) = square
    set.insert(acc, sorted_points([p1, p2, p3, p4]))
  })
}

fn sorted_points(points: List(Pos)) -> List(Pos) {
  list.sort(points, fn(a, b) {
    case int.compare(a.x, b.x) {
      order.Eq -> int.compare(a.y, b.y)
      o -> o
    }
  })
}

fn is_square_part_1(trees: set.Set(Pos), start: Pos, size: Int) -> Bool {
  case
    set.contains(trees, Pos(start.x + size, start.y)),
    set.contains(trees, Pos(start.x + size, start.y + size)),
    set.contains(trees, Pos(start.x, start.y + size))
  {
    True, True, True -> True
    _, _, _ -> False
  }
}

fn parse_map(filename: String) -> Result(Map, String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  let trees =
    string.split(data, "\n")
    |> list.filter(fn(line) { !string.is_empty(line) })
    |> list.index_map(fn(line, y) {
      string.to_graphemes(line)
      |> list.index_map(fn(c, x) {
        case c {
          "#" -> Ok(Pos(x, y))
          _ -> Error(Nil)
        }
      })
    })
    |> list.flatten()
    |> list.filter_map(fn(x) { x })
    |> set.from_list

  let width =
    set.to_list(trees)
    |> list.max(fn(a, b) { int.compare(a.x, b.x) })
    |> result.unwrap(Pos(0, 0))
  let height =
    set.to_list(trees)
    |> list.max(fn(a, b) { int.compare(a.y, b.y) })
    |> result.unwrap(Pos(0, 0))
  Ok(Map(trees, width.x + 1, height.y + 1))
}

type Pos {
  Pos(x: Int, y: Int)
}

type Map {
  Map(trees: set.Set(Pos), width: Int, height: Int)
}

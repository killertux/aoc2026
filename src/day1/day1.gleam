import gleam/dict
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
    // part1("src/day1/example1.txt"),
    part1("src/day1/input1.txt"),
    // part2("src/day1/example1.txt"),
    part2("src/day1/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use ids <- result.try(parse_ids(filename))
  let result = sort_and_multiply_three(ids, fn(a, b) { int.compare(b, a) })

  io.println("Day 1 - Part 1: " <> int.to_string(result))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use ids <- result.try(parse_ids(filename))
  let result = sort_and_multiply_three(ids, fn(a, b) { int.compare(a, b) })

  io.println("Day 1 - Part 2: " <> int.to_string(result))
  Ok(Nil)
}

fn sort_and_multiply_three(
  ids: List(Int),
  cmp: fn(Int, Int) -> order.Order,
) -> Int {
  list.fold(ids, dict.new(), fn(map, id) {
    dict.upsert(map, id, fn(value) {
      case value {
        option.None -> 1
        option.Some(v) -> v + 1
      }
    })
  })
  |> dict.to_list()
  |> list.sort(fn(a, b) { cmp(a.1, b.1) })
  |> list.take(3)
  |> list.fold(1, fn(acc, v) { acc * v.0 })
}

fn parse_ids(filename: String) -> Result(List(Int), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  string.split(data, "\n")
  |> list.filter(fn(line) { !string.is_empty(line) })
  |> list.map(fn(line) {
    int.parse(line) |> result.replace_error("Failed to parse " <> line)
  })
  |> result.all()
}

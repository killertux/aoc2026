import gleam/int
import gleam/io
import gleam/list
import gleam/result
import gleam/string
import simplifile

pub fn solve() -> Result(Nil, String) {
  result.all([
    part1("src/day4/example1.txt"),
    part1("src/day4/input1.txt"),
    part2("src/day4/example2.txt"),
    part2("src/day4/input1.txt"),
  ])
  |> result.replace(Nil)
}

fn part1(filename: String) -> Result(Nil, String) {
  use barcodes <- result.try(parse_barcodes(filename))
  let result =
    list.map(barcodes, fn(barcode) {
      find_minimum_instruction(barcode, 1) |> list.length
    })
    |> list.reduce(fn(acc, n) { acc + n })
    |> result.unwrap(0)

  io.println("Day 4 - Part 1: " <> int.to_string(result))
  Ok(Nil)
}

fn part2(filename: String) -> Result(Nil, String) {
  use barcodes <- result.try(parse_barcodes(filename))
  let barcode =
    list.fold(barcodes, [], fn(acc, barcode) { list.append(acc, barcode.codes) })
    |> Barcode
  let result = find_minimum_instruction(barcode, 1) |> list.length

  io.println("Day 4 - Part 2: " <> int.to_string(result))
  Ok(Nil)
}

fn find_minimum_instruction(barcode: Barcode, size: Int) -> List(Color) {
  let chunks = list.sized_chunk(barcode.codes, size)
  let candidate = list.first(chunks) |> result.unwrap([])

  case
    list.try_fold(chunks, candidate, fn(candidate, chunk) {
      let candidate =
        list.zip(candidate, extend(chunk, list.length(candidate)))
        |> list.map(fn(colors) {
          case colors.0 {
            Unreadable -> colors.1
            _ -> colors.0
          }
        })
      case is_possible(candidate, chunk) {
        True -> Ok(candidate)
        False -> Error(Nil)
      }
    })
  {
    Ok(candidate) -> candidate
    Error(_) -> find_minimum_instruction(barcode, size + 1)
  }
}

fn extend(chunk: List(Color), size: Int) -> List(Color) {
  let chunk_size = list.length(chunk)
  let suffix = list.repeat(Unreadable, size - chunk_size)

  list.append(chunk, suffix)
}

fn is_possible(a: List(Color), b: List(Color)) -> Bool {
  list.zip(a, b)
  |> list.all(fn(colors) {
    let #(a, b) = colors
    case a, b {
      Unreadable, _ -> True
      _, Unreadable -> True
      a, b if a == b -> True
      _, _ -> False
    }
  })
}

fn parse_barcodes(filename: String) -> Result(List(Barcode), String) {
  use data <- result.try(
    simplifile.read(filename)
    |> result.map_error(fn(error) { simplifile.describe_error(error) }),
  )
  string.split(data, "\n")
  |> list.filter(fn(line) { !string.is_empty(line) })
  |> list.try_map(fn(line) {
    string.to_graphemes(line)
    |> list.try_map(fn(g) {
      case g {
        "r" -> Ok(Red)
        "o" -> Ok(Orange)
        "y" -> Ok(Yellow)
        "g" -> Ok(Green)
        "b" -> Ok(Blue)
        "v" -> Ok(Violet)
        "?" -> Ok(Unreadable)
        c -> Error("Invalid color " <> c)
      }
    })
    |> result.map(fn(barcode) { Barcode(barcode) })
  })
}

type Color {
  Red
  Orange
  Yellow
  Green
  Blue
  Violet
  Unreadable
}

type Barcode {
  Barcode(codes: List(Color))
}

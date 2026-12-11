import day1/day1
import day10/day10
import day11/day11
import day2/day2
import day3/day3
import day4/day4
import day5/day5
import day6/day6
import day7/day7
import day8/day8
import day9/day9
import gleam/io
import gleam/result

pub fn main() -> Nil {
  case
    result.all([
      day1.solve(),
      day2.solve(),
      day3.solve(),
      day4.solve(),
      day5.solve(),
      day6.solve(),
      day7.solve(),
      day8.solve(),
      day9.solve(),
      day10.solve(),
      day11.solve(),
    ])
  {
    Ok(_) -> io.println("Everything solved!")
    Error(error) -> io.println("Oh no!!! " <> error)
  }
}

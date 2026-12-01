import day1/day1
import gleam/io
import gleam/result

pub fn main() -> Nil {
  case result.all([day1.solve()]) {
    Ok(_) -> io.println("Everything solved!")
    Error(error) -> io.println("Oh no!!! " <> error)
  }
}

import gleam/int
import gleam/list

pub fn dbg(val: t) -> t {
  echo val
  val
}

pub fn mdc(a: Int, b: Int) -> Int {
  case b == 0 {
    True -> int.absolute_value(a)
    False -> {
      let t = b
      let b = a % b
      let a = t
      mdc(a, b)
    }
  }
}

pub fn mmc(a: Int, b: Int) -> Int {
  case a == 0 || b == 0 {
    True -> 0
    False -> {
      int.absolute_value(a * { b / mdc(a, b) })
    }
  }
}

pub fn permutations_up_to(items: List(a), max_size: Int) -> List(List(a)) {
  case max_size <= 0 {
    True -> [[]]
    False -> {
      let longer_perms =
        select_each(items)
        |> list.flat_map(fn(selection) {
          let #(picked, remaining) = selection
          permutations_up_to(remaining, max_size - 1)
          |> list.map(fn(rest) { [picked, ..rest] })
        })

      [[], ..longer_perms]
    }
  }
}

fn select_each(items: List(a)) -> List(#(a, List(a))) {
  case items {
    [] -> []
    [head, ..tail] -> {
      let current = #(head, tail)
      let from_tail =
        select_each(tail)
        |> list.map(fn(pair) {
          let #(picked, rest) = pair
          #(picked, [head, ..rest])
        })

      [current, ..from_tail]
    }
  }
}

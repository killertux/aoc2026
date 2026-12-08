import gleam/float
import gleam/int
import gleam/list
import gleam/result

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

pub fn permutations_of_size(items: List(a), size: Int) -> List(List(a)) {
  case size {
    n if n < 0 -> []
    0 -> [[]]
    _ -> {
      select_each(items)
      |> list.flat_map(fn(selection) {
        let #(picked, remaining) = selection
        permutations_of_size(remaining, size - 1)
        |> list.map(fn(rest) { [picked, ..rest] })
      })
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

pub fn is_clockwise(points: List(#(Int, Int))) -> Bool {
  case points {
    [] -> True
    [head, ..] ->
      internal_is_clockwise(list.reverse([head, ..list.reverse(points)]), 0)
  }
}

fn internal_is_clockwise(points: List(#(Int, Int)), sum: Int) -> Bool {
  case points {
    [] -> sum > 0
    [_] -> sum > 0
    [a, b, ..rest] ->
      internal_is_clockwise(
        [b, ..rest],
        sum + { { b.0 - a.0 } * { b.1 + a.1 } },
      )
  }
}

pub fn solve_2x2(
  a1: Float,
  b1: Float,
  c1: Float,
  a2: Float,
  b2: Float,
  c2: Float,
) -> Result(#(Float, Float), Nil) {
  let det = a1 *. b2 -. b1 *. a2

  case det == 0.0 {
    True -> Error(Nil)
    False -> {
      let det_x = c1 *. b2 -. b1 *. c2
      let det_y = a1 *. c2 -. c1 *. a2
      Ok(#(det_x /. det, det_y /. det))
    }
  }
}

pub fn solve_quadratic_equation(
  a: Float,
  b: Float,
  c: Float,
) -> Result(#(Float, Float), Nil) {
  let theta = b *. b -. { 4.0 *. a *. c }
  use sqrt_theta <- result.try(float.square_root(theta))
  let x1 = { float.negate(b) -. sqrt_theta } /. { 2.0 *. a }
  let x2 = { float.negate(b) +. sqrt_theta } /. { 2.0 *. a }
  Ok(#(float.min(x1, x2), float.max(x1, x2)))
}

import Carbon
import Cocoa

let letters = Array("ASDFGHJKLQWERTYUIOPZXCVBNM")
let keys = [
  0, 1, 2, 3, 5, 4, 38, 40, 37, 12, 13, 14, 15, 17, 16, 32, 34, 31, 35, 6, 7, 8, 9, 11, 45, 46,
]
func labels(_ n: Int) -> [String] {
  // Expand the first letters into groups. A prefix never triggers a click.
  let alphabet = Array("SADFJKLEWCMPGHRTYUIOQZXVBN").map(String.init)
  var count = 14
  while count < 26 && n > 4 + (count - 4) * count { count += 1 }
  let pool = Array(alphabet.prefix(count))
  if n <= count { return Array(pool.prefix(n)) }
  let groups = min(count - 4, (n - count + count - 2) / (count - 1))
  var result = Array(pool.dropFirst(groups))
  var pairs = pool.prefix(groups).flatMap { a in pool.map { a + $0 } }
  var i = 0
  while result.count + pairs.count - i < n {
    let base = pairs[i]
    i += 1
    pairs += pool.map { base + $0 }
  }
  result += pairs.dropFirst(i).prefix(n - result.count)
  return result
}

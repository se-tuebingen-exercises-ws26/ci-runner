package abs
import stainless.annotation.extern
import stainless.lang.*

def abs(n: BigInt): BigInt = {
  if (n < 0) { -n } else { n }
} ensuring { r => r >= 0 }

def sgn(n: BigInt): BigInt = {
  if (n > 0) {
    1
  } else if (n == 0) {
    0
  } else {
    -1
  }
}

@extern
@main
def main() = {
  println((abs(-12), sgn(-12)))
  println((abs(42), sgn(42)))
  println((abs(0), sgn(0)))
}
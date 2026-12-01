///|
fn big_max(a : BigInt, b : BigInt) -> BigInt {
  if a > b { a } else { b }
}

///|
fn big_min(a : BigInt, b : BigInt) -> BigInt {
  if a < b { a } else { b }
}

///|
/// Evaluate a cost function on the sizes of its arguments. Unused arguments
/// are zero; the shapes mirror `costFunctions.ts`.
pub fn cost_at(spec : CostSpec, x : BigInt, y : BigInt, z : BigInt) -> BigInt {
  match spec {
    FixedCost(c) => c
    Linear1(q, s) => q + x * s
    Linear2InX(q, s) => q + x * s
    Linear2InY(q, s) => q + y * s
    Linear2InBothAdd(q, s) => q + (x + y) * s
    Linear2InBothSub(q, s, minimum) => q + big_max(minimum, x - y) * s
    Linear2InBothMult(q, s) => q + x * y * s
    Linear2InMin(q, s) => q + big_min(x, y) * s
    Linear2InMax(q, s) => q + big_max(x, y) * s
    LinearOnEqualXY(q, s, constant) => {
      if x == y {
        q + x * s
      } else {
        constant
      }
    }
    Linear3InX(q, s) => q + x * s
    Linear3InY(q, s) => q + y * s
    Linear3InZ(q, s) => q + z * s
    Linear3InYAndZ(q, s1, s2) => q + y * s1 + z * s2
    Linear3InMaxYZ(q, s) => q + big_max(y, z) * s
    Quadratic3InZ(x0, x1, x2) => x0 + x1 * z + x2 * z * z
    Quadratic2InY(x0, x1, x2) => x0 + x1 * y + x2 * y * y
    ConstYOrLinearZ(q, s) => {
      if y == 0N {
        q + s * z
      } else {
        y
      }
    }
    ConstMinOrQuadratic2InXY(constant, minimum, c00, c01, c02, c10, c11, c20) => {
      if x < y {
        constant
      } else {
        let real = c00 + c10 * x + c01 * y + c20 * x * x + c11 * x * y + c02 * y * y
        big_max(minimum, real)
      }
    }
    Quadratic1(x0, x1, x2) => x0 + x1 * x + x2 * x * x
    WithInteraction(c00, c10, c01, c11) => c00 + c10 * x + c01 * y + c11 * x * y
    ExpModCost(c00, c11, c12) => {
      let yz = y * z
      let base = c00 + c11 * yz + c12 * yz * z
      if x > z {
        base + base / 2N
      } else {
        base
      }
    }
  }
}


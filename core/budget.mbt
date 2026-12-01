///|
/// The largest 64-bit signed integer, the cap on every cost and on `spent`.
pub fn i64_max() -> BigInt {
  9223372036854775807N
}

///|
/// Execution budget in the same shape as the TypeScript `ExBudget`: cpu and
/// memory are unbounded BigInts; `unlimited` is `I64_MAX` for both.
pub struct ExBudget {
  mut cpu : BigInt
  mut mem : BigInt
}

///|
pub fn ExBudget::new(cpu : BigInt, mem : BigInt) -> ExBudget {
  { cpu, mem, }
}

///|
pub fn ExBudget::unlimited() -> ExBudget {
  { cpu: i64_max(), mem: i64_max(), }
}

///|
pub fn ExBudget::zero() -> ExBudget {
  { cpu: 0N, mem: 0N, }
}

///|
pub fn ExBudget::clone(self : ExBudget) -> ExBudget {
  { cpu: self.cpu, mem: self.mem, }
}

///|
pub fn ExBudget::cpu(self : ExBudget) -> BigInt {
  self.cpu
}

///|
pub fn ExBudget::mem(self : ExBudget) -> BigInt {
  self.mem
}

///|
pub fn ExBudget::add(self : ExBudget, other : ExBudget) -> Unit {
  self.cpu = self.cpu + other.cpu
  self.mem = self.mem + other.mem
}

///|
pub fn ExBudget::sub(self : ExBudget, other : ExBudget) -> Unit {
  self.cpu = self.cpu - other.cpu
  self.mem = self.mem - other.mem
}

///|
/// What was spent between two readings. Costs are 64-bit signed integers that
/// stop growing at the largest one, so the result is capped at `I64_MAX`
/// (negative values are left as they are, exactly as in the TypeScript version).
pub fn ExBudget::spent(before : ExBudget, after : ExBudget) -> ExBudget {
  let cpu = before.cpu - after.cpu
  let mem = before.mem - after.mem
  let max = i64_max()
  {
    cpu: if cpu > max {
      max
    } else {
      cpu
    },
    mem: if mem > max {
      max
    } else {
      mem
    },
  }
}

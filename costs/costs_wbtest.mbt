///|
test "machine cost defaults" {
  let costs = default_machine_costs()
  inspect(costs.startup().cpu(), content="100")
  inspect(costs.startup().mem(), content="100")
  inspect(costs.steps()[0].cpu(), content="16000")
  inspect(costs.steps()[0].mem(), content="100")
}

///|
test "cost shapes" {
  inspect(cost_at(FixedCost(7N), 0N, 0N, 0N), content="7")
  inspect(cost_at(Linear2InMax(2N, 3N), 4N, 1N, 0N), content="14")
  inspect(cost_at(Linear2InMin(2N, 3N), 4N, 1N, 0N), content="5")
  inspect(cost_at(Quadratic2InY(1N, 2N, 3N), 0N, 4N, 0N), content="57")
}

///|
test "builtin cost lookup" {
  let tag = match @uplc.builtin_tag_from_string("addInteger") {
    Some(t) => t
    None => fail("addInteger tag missing")
  }
  let costs = builtin_costs(tag)
  match costs.cpu {
    Linear2InMax(q, s) => {
      inspect(q, content="100788")
      inspect(s, content="420")
    }
    _ => fail("unexpected AddInteger cpu cost shape")
  }
  match costs.mem {
    Linear2InMax(q, s) => {
      inspect(q, content="1")
      inspect(s, content="1")
    }
    _ => fail("unexpected AddInteger mem cost shape")
  }
}


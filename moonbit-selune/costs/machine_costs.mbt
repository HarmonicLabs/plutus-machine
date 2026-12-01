///|
/// Machine step costs. Generated from `cardano-costmodels-ts` V3 defaults;
/// V4 inherits the same `cek*` values.
pub struct MachineCosts {
  startup : @core.ExBudget
  steps : Array[@core.ExBudget]
}

///|
pub fn MachineCosts::startup(self : MachineCosts) -> @core.ExBudget {
  self.startup
}

///|
pub fn MachineCosts::steps(self : MachineCosts) -> Array[@core.ExBudget] {
  self.steps
}

///|
pub fn default_machine_costs() -> MachineCosts {
  {
    startup: @core.ExBudget::new(100N, 100N),
    steps: [
      @core.ExBudget::new(16000N, 100N), // Var
      @core.ExBudget::new(16000N, 100N), // Delay
      @core.ExBudget::new(16000N, 100N), // Lambda
      @core.ExBudget::new(16000N, 100N), // Apply
      @core.ExBudget::new(16000N, 100N), // Const
      @core.ExBudget::new(16000N, 100N), // Force
      @core.ExBudget::new(16000N, 100N), // Error
      @core.ExBudget::new(16000N, 100N), // Builtin
      @core.ExBudget::new(16000N, 100N), // Constr
      @core.ExBudget::new(16000N, 100N), // Case
    ],
  }
}


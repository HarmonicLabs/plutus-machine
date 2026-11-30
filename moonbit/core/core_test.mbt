///|
test "port version" {
  inspect(@core.port_version(), content="0.1.0")
}

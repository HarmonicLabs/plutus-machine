///|
priv struct CborReader {
  data : Bytes
  mut pos : Int
}

///|
fn CborReader::new(data : Bytes) -> CborReader {
  { data: data, pos: 0 }
}

///|
fn CborReader::read_byte(self : CborReader) -> Int raise UplcError {
  if self.pos >= self.data.length() {
    raise UplcError("cbor: unexpected end of input")
  }
  let b = self.data[self.pos].to_int()
  self.pos = self.pos + 1
  b
}

///|
fn CborReader::read_n(self : CborReader, n : Int) -> Bytes raise UplcError {
  if self.pos + n > self.data.length() {
    raise UplcError("cbor: unexpected end of input")
  }
  let out = self.data[self.pos:self.pos + n].to_owned()
  self.pos = self.pos + n
  out
}

///|
/// Additional information for a major type: length or tag number.
fn CborReader::read_info(self : CborReader, info : Int) -> (Int, BigInt) raise UplcError {
  if info < 24 {
    (info, BigInt::from_int(info))
  } else if info == 24 {
    (24, BigInt::from_int(self.read_byte()))
  } else if info == 25 {
    let bytes = self.read_n(2)
    let n = (bytes[0].to_int() << 8) | bytes[1].to_int()
    (25, BigInt::from_int(n))
  } else if info == 26 {
    let bytes = self.read_n(4)
    let mut n = 0
    for i in 0..<4 {
      n = (n << 8) | bytes[i].to_int()
    }
    (26, BigInt::from_int(n))
  } else if info == 27 {
    let bytes = self.read_n(8)
    let mut n = 0N
    for i in 0..<8 {
      n = (n << 8) | BigInt::from_int(bytes[i].to_int())
    }
    (27, n)
  } else if info == 31 {
    (31, 0N)
  } else {
    raise UplcError("cbor: reserved additional information \{info}")
  }
}

///|
fn CborReader::read_indefinite_bytes(self : CborReader) -> Bytes raise UplcError {
  let chunks : Array[Bytes] = []
  while true {
    let head = self.read_byte()
    if head == 0xff {
      break
    }
    let major = head >> 5
    let info = head & 0x1f
    if major != 2 {
      raise UplcError("cbor: indefinite byte string chunk is not a byte string")
    }
    let (_, len) = self.read_info(info)
    chunks.push(self.read_n(len.to_int()))
  }
  let mut out = Bytes::make(0, b'\x00')
  if chunks.length() > 0 {
    out = chunks[0]
    for i in 1..<chunks.length() {
      out = out + chunks[i]
    }
  }
  out
}

///|
fn CborReader::read_data(self : CborReader) -> @data.Data raise UplcError {
  let head = self.read_byte()
  let major = head >> 5
  let info = head & 0x1f
  match major {
    0 => {
      let (_, n) = self.read_info(info)
      @data.data_i(n)
    }
    1 => {
      let (_, n) = self.read_info(info)
      @data.data_i(-1N - n)
    }
    2 => {
      let bytes = if info == 31 {
        self.read_indefinite_bytes()
      } else {
        let (_, len) = self.read_info(info)
        self.read_n(len.to_int())
      }
      @data.data_b(bytes)
    }
    4 => {
      let values : Array[@data.Data] = []
      if info == 31 {
        while true {
          if self.pos < self.data.length() && self.data[self.pos].to_int() == 0xff {
            self.pos = self.pos + 1
            break
          }
          values.push(self.read_data())
        }
      } else {
        let (_, len) = self.read_info(info)
        for _ in 0..<len.to_int() {
          values.push(self.read_data())
        }
      }
      @data.data_list(values)
    }
    5 => {
      let entries : Array[(@data.Data, @data.Data)] = []
      if info == 31 {
        while true {
          if self.pos < self.data.length() && self.data[self.pos].to_int() == 0xff {
            self.pos = self.pos + 1
            break
          }
          let key = self.read_data()
          let value = self.read_data()
          entries.push((key, value))
        }
      } else {
        let (_, len) = self.read_info(info)
        for _ in 0..<len.to_int() {
          let key = self.read_data()
          let value = self.read_data()
          entries.push((key, value))
        }
      }
      @data.data_map(entries)
    }
    6 => {
      let (_, tag) = self.read_info(info)
      let inner = self.read_data()
      if tag >= 121N && tag <= 127N {
        match inner {
          @data.Data::List(fields) => @data.data_constr(tag - 121N, fields)
          _ => raise UplcError("cbor: constr tag without a field array")
        }
      } else if tag >= 1280N && tag <= 1400N {
        match inner {
          @data.Data::List(fields) => @data.data_constr(tag - 1273N, fields)
          _ => raise UplcError("cbor: constr tag without a field array")
        }
      } else if tag == 102N {
        match inner {
          @data.Data::List(parts) => {
            if parts.length() != 2 {
              raise UplcError("cbor: tag 102 needs [index, fields]")
            }
            let index = match parts[0] {
              @data.Data::I(n) => n
              _ => raise UplcError("cbor: tag 102 index is not an integer")
            }
            match parts[1] {
              @data.Data::List(fields) => @data.data_constr(index, fields)
              _ => raise UplcError("cbor: tag 102 fields are not an array")
            }
          }
          _ => raise UplcError("cbor: tag 102 payload is not an array")
        }
      } else {
        // Unknown tags are treated as their contents, matching plutus-data.
        inner
      }
    }
    _ => raise UplcError("cbor: major type \{major} is not Data")
  }
}

///|
/// Decode a Plutus `Data` value from its canonical CBOR bytes.
pub fn data_from_cbor(bytes : Bytes) -> @data.Data raise UplcError {
  let reader = CborReader::new(bytes)
  let data = reader.read_data()
  if reader.pos != bytes.length() {
    raise UplcError("cbor: trailing bytes after Data")
  }
  data
}

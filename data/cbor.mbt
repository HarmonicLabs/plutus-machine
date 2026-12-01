///|
pub suberror DataCborError {
  DataCborError(String)
}

///|
fn cbor_push_byte(out : Array[Byte], b : Int32) -> Unit {
  out.push(b.to_byte())
}

///|
fn cbor_push_bytes(out : Array[Byte], bs : Bytes) -> Unit {
  for b in bs {
    out.push(b)
  }
}

///|
fn cbor_push_head(
  out : Array[Byte],
  major : Int32,
  n : BigInt,
) -> Unit raise DataCborError {
  let prefix = major << 5
  if n < 24N {
    cbor_push_byte(out, prefix | n.to_int())
  } else if n < 256N {
    cbor_push_byte(out, prefix | 24)
    cbor_push_byte(out, n.to_int())
  } else if n < 65536N {
    cbor_push_byte(out, prefix | 25)
    cbor_push_byte(out, (n / 256N).to_int())
    cbor_push_byte(out, (n % 256N).to_int())
  } else if n < 4294967296N {
    cbor_push_byte(out, prefix | 26)
    cbor_push_byte(out, (n / 16777216N).to_int())
    cbor_push_byte(out, (n / 65536N % 256N).to_int())
    cbor_push_byte(out, (n / 256N % 256N).to_int())
    cbor_push_byte(out, (n % 256N).to_int())
  } else if n < 18446744073709551616N {
    cbor_push_byte(out, prefix | 27)
    let mut shift = 56
    while shift >= 0 {
      let div = 1N << shift
      cbor_push_byte(out, (n / div % 256N).to_int())
      shift = shift - 8
    }
  } else {
    raise DataCborError("cbor: integer head exceeds 64 bits")
  }
}

///|
fn bigint_be_bytes(n : BigInt) -> Bytes {
  if n <= 0N {
    return Bytes::make(0, b'\x00')
  }
  let rev : Array[Byte] = []
  let mut v = n
  while v > 0N {
    rev.push((v % 256N).to_int().to_byte())
    v = v / 256N
  }
  let out = FixedArray::make(rev.length(), b'\x00')
  for i in 0..<rev.length() {
    out[i] = rev[rev.length() - 1 - i]
  }
  Bytes::from_array(out[:])
}

///|
fn cbor_push_uint(out : Array[Byte], n : BigInt) -> Unit raise DataCborError {
  if n >= 0N && n < 18446744073709551616N {
    cbor_push_head(out, 0, n)
  } else if n < 0N && n >= -18446744073709551616N {
    cbor_push_head(out, 1, -1N - n)
  } else {
    let negative = n < 0N
    let magnitude = if negative { -1N - n } else { n }
    cbor_push_head(out, 6, if negative { 3N } else { 2N })
    let bytes = bigint_be_bytes(magnitude)
    cbor_push_head(out, 2, BigInt::from_int(bytes.length()))
    cbor_push_bytes(out, bytes)
  }
}

///|
fn cbor_push_array(
  out : Array[Byte],
  items : Array[Data],
  indefinite_if_nonempty : Bool,
) -> Unit raise DataCborError {
  if indefinite_if_nonempty && items.length() > 0 {
    cbor_push_byte(out, 0x9f)
    for item in items {
      cbor_push_data(out, item)
    }
    cbor_push_byte(out, 0xff)
  } else {
    cbor_push_head(out, 4, BigInt::from_int(items.length()))
    for item in items {
      cbor_push_data(out, item)
    }
  }
}

///|
fn cbor_push_data(out : Array[Byte], data : Data) -> Unit raise DataCborError {
  match data {
    Data::I(n) => cbor_push_uint(out, n)
    Data::B(bs) =>
      if bs.length() <= 64 {
        cbor_push_head(out, 2, BigInt::from_int(bs.length()))
        cbor_push_bytes(out, bs)
      } else {
        cbor_push_byte(out, 0x5f)
        let mut offset = 0
        while offset < bs.length() {
          let chunk_len = if bs.length() - offset > 64 {
            64
          } else {
            bs.length() - offset
          }
          cbor_push_head(out, 2, BigInt::from_int(chunk_len))
          cbor_push_bytes(out, bs[offset:offset + chunk_len].to_owned())
          offset = offset + chunk_len
        }
        cbor_push_byte(out, 0xff)
      }
    Data::List(items) => cbor_push_array(out, items, true)
    Data::Map(entries) =>
      if entries.length() > 0 {
        cbor_push_byte(out, 0xbf)
        for (key, value) in entries {
          cbor_push_data(out, key)
          cbor_push_data(out, value)
        }
        cbor_push_byte(out, 0xff)
      } else {
        cbor_push_head(out, 5, 0N)
      }
    Data::Constr(index, fields) =>
      if index < 0N {
        raise DataCborError("cbor: negative constructor index")
      } else if index < 7N {
        cbor_push_head(out, 6, 121N + index)
        cbor_push_array(out, fields, true)
      } else if index < 128N {
        cbor_push_head(out, 6, 1273N + index)
        cbor_push_array(out, fields, true)
      } else {
        cbor_push_head(out, 6, 102N)
        cbor_push_head(out, 4, 2N)
        cbor_push_uint(out, index)
        cbor_push_array(out, fields, true)
      }
  }
}

///|
/// Encode a Plutus `Data` value as canonical CBOR.
pub fn data_to_cbor(data : Data) -> Bytes raise DataCborError {
  let out : Array[Byte] = []
  cbor_push_data(out, data)
  Bytes::from_array(out[:])
}

///|
priv struct CborReader {
  data : Bytes
  mut pos : Int32
}

///|
fn CborReader::new(data : Bytes) -> CborReader {
  { data, pos: 0, }
}

///|
fn CborReader::read_byte(self : CborReader) -> Int32 raise DataCborError {
  if self.pos >= self.data.length() {
    raise DataCborError("cbor: unexpected end of input")
  }
  let b = self.data[self.pos].to_int()
  self.pos = self.pos + 1
  b
}

///|
fn CborReader::read_n(
  self : CborReader,
  n : Int32,
) -> Bytes raise DataCborError {
  if self.pos + n > self.data.length() {
    raise DataCborError("cbor: unexpected end of input")
  }
  let out = self.data[self.pos:self.pos + n].to_owned()
  self.pos = self.pos + n
  out
}

///|
fn CborReader::read_info(
  self : CborReader,
  info : Int32,
) -> (Int32, BigInt) raise DataCborError {
  if info < 24 {
    (info, BigInt::from_int(info))
  } else if info == 24 {
    (24, BigInt::from_int(self.read_byte()))
  } else if info == 25 {
    let bytes = self.read_n(2)
    (25, BigInt::from_int((bytes[0].to_int() << 8) | bytes[1].to_int()))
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
    raise DataCborError("cbor: reserved additional information \{info}")
  }
}

///|
fn CborReader::read_bytes_value(
  self : CborReader,
  info : Int32,
) -> Bytes raise DataCborError {
  if info == 31 {
    let chunks : Array[Bytes] = []
    while true {
      let head = self.read_byte()
      if head == 0xff {
        break
      }
      let major = head >> 5
      if major != 2 {
        raise DataCborError("cbor: indefinite byte string chunk is not bytes")
      }
      let (_, len) = self.read_info(head & 0x1f)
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
  } else {
    let (_, len) = self.read_info(info)
    self.read_n(len.to_int())
  }
}

///|
fn CborReader::read_data(self : CborReader) -> Data raise DataCborError {
  let head = self.read_byte()
  let major = head >> 5
  let info = head & 0x1f
  match major {
    0 => {
      let (_, n) = self.read_info(info)
      Data::I(n)
    }
    1 => {
      let (_, n) = self.read_info(info)
      Data::I(-1N - n)
    }
    2 => Data::B(self.read_bytes_value(info))
    4 => {
      let values : Array[Data] = []
      if info == 31 {
        while true {
          if self.pos < self.data.length() &&
            self.data[self.pos].to_int() == 0xff {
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
      Data::List(values)
    }
    5 => {
      let entries : Array[(Data, Data)] = []
      if info == 31 {
        while true {
          if self.pos < self.data.length() &&
            self.data[self.pos].to_int() == 0xff {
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
      Data::Map(entries)
    }
    6 => {
      let (_, tag) = self.read_info(info)
      if tag == 2N || tag == 3N {
        let payload = self.read_data()
        let magnitude = match payload {
          Data::B(bytes) => {
            let mut n = 0N
            for b in bytes {
              n = (n << 8) | BigInt::from_int(b.to_int())
            }
            n
          }
          _ => raise DataCborError("cbor: bignum payload is not bytes")
        }
        if tag == 2N {
          Data::I(magnitude)
        } else {
          Data::I(-1N - magnitude)
        }
      } else {
        let inner = self.read_data()
        if tag >= 121N && tag <= 127N {
          match inner {
            Data::List(fields) => Data::Constr(tag - 121N, fields)
            _ => raise DataCborError("cbor: constr tag without an array")
          }
        } else if tag >= 1280N && tag <= 1400N {
          match inner {
            Data::List(fields) => Data::Constr(tag - 1273N, fields)
            _ => raise DataCborError("cbor: constr tag without an array")
          }
        } else if tag == 102N {
          match inner {
            Data::List(parts) => {
              if parts.length() != 2 {
                raise DataCborError("cbor: tag 102 needs [index, fields]")
              }
              let index = match parts[0] {
                Data::I(n) => n
                _ =>
                  raise DataCborError("cbor: tag 102 index is not an integer")
              }
              match parts[1] {
                Data::List(fields) => Data::Constr(index, fields)
                _ =>
                  raise DataCborError("cbor: tag 102 fields are not an array")
              }
            }
            _ => raise DataCborError("cbor: tag 102 payload is not an array")
          }
        } else {
          inner
        }
      }
    }
    _ => raise DataCborError("cbor: major type \{major} is not Data")
  }
}

///|
/// Decode a Plutus `Data` value from CBOR bytes.
pub fn data_from_cbor(bytes : Bytes) -> Data raise DataCborError {
  let reader = CborReader::new(bytes)
  let data = reader.read_data()
  if reader.pos != bytes.length() {
    raise DataCborError("cbor: trailing bytes after Data")
  }
  data
}

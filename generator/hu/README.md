# HU generator

Run `python3 generator/hu/generate.py` from the root of main. Python 3 uses only the standard library. The generator reads the declarations in zapi_if_sd_hu and the scalar types in zapi_if_types.

- The ABAP Doc marker `@operation create_hu` or `@operation pack` maps a method to an executor constant. The method name becomes the JSON method name.
- `@result exidv TYPE zapi_if_types=>ty_exidv` defines the typed marker interface, the result property and the reference getter. The returning parameter names the generated result class.
- The typed optional pair `iv_exidv` and `io_exidv` maps to two mutually exclusive fields. The dispatcher rejects references to other batches, future operations or operations without an HU result.
- Other input parameters use the form `VALUE(iv_name) TYPE zapi_if_types=>ty_name`. The client writes the fields in declaration order. The dispatcher reads typed values and calls the public method with named arguments. The ABAP session, operation record, transport and backend remain hand-written.

This first generator targets the two HU operations and one EXIDV result. It parses a restricted signature format. Add support for new result shapes or data types and update the executor before extending this contract. A change to field order or shape requires coordinating both endpoints and updating the protocol version.

## Wire example

The generated endpoints use compact JSON with fixed field order. No whitespace between tokens, arbitrary field ordering or unrecognized fields are supported. Character fields use literal Unicode with escaped quotes and backslashes. Control characters are excluded. Quantities are decimal strings with up to 22 integer and 3 fractional digits. Limits are 1,000 operations and 1,048,576 characters per message.

```json
{"api":"sd_hu/1","operations":[{"method":"create","iv_vhilm":"PAL","iv_werks":"1000"},{"method":"pack_material","io_exidv":{"operation":"1","field":"exidv"},"iv_matnr":"4711","iv_quantity":"10.000","iv_unit":"ST"}]}
```

```json
{"results":[{"exidv":"HU0000000001"},{}]}
```

A failed batch returns a single error object. The client publishes the returned numbers only after validating the entire response.

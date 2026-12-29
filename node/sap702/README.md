# Standard ABAP 7.02 checks

The standard matrix job runs these checks on the assembled installation branch before the Node substitutions. Any failure blocks publication. From a committed checkout run `npm ci --prefix node --ignore-scripts` followed by `bash node/check.sh standard`.

1. Take the [open-abap-core](https://github.com/open-abap/open-abap-core) commit pinned in ../core.rev (or OPEN_ABAP_CORE) as the dependency tree. Never execute that dependency as application code. Model classic MATNR as 18 characters in this copy only.
2. Generate limited ECC Dictionary metadata from contract.json. Run abaplint with the v702 parser, strict external type resolution, 7.02 method chaining, mixed returning, downport detection, DDIC, includes, XML and class consistency, the abapGit file rules, unused declarations, checks after ASSIGN, duplicate implementations, inheritance and the 255-character line limit. No automatic fixes.
3. Inspect parsed static function calls and single-table SELECTs on SAP tables. Check reviewed names, directions, required bindings, simple operands, DDIC structure names, table row types, character lengths and known SQL columns. The contract is written from the caller's perspective. Required bindings also include project requirements such as checking RETURN and obtaining HUKEY. The classic exceptions ERROR_MESSAGE and OTHERS may be mapped on every call.
4. Check a positive fixture and reject nine mutations. The temporary lint fixture and all dependency metadata stay out of both abapGit branches.

## Updating the model

This is a reviewed subset of ECC, not a connected SAP system. Confirm additions against SE11 and SE37 on the intended release and support package. Add data elements, component types and call signatures to contract.json together with new operations. Do not infer the contract from the call being tested. Public cross-checks include [HU header](https://www.sapdatasheet.org/abap/tabl/bapihuhdrproposal.html), [HU item](https://www.sapdatasheet.org/abap/tabl/bapihuitmproposal.html), [create](https://www.sapdatasheet.org/abap/func/bapi_hu_create.html) and [pack](https://www.sapdatasheet.org/abap/func/bapi_hu_pack.html).

The checker deliberately rejects unreviewed calls, dynamic function names, destinations, complex operands and unsupported SQL shapes in this subset. It does not validate all possible ABAP statements, actual system availability, permissions, conversion exits, SAP customizing, buffering or transaction behavior. Activation and integration tests in the target system remain necessary.

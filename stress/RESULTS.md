# Stress results

Written by `stress/compare.py` from the reports in `stress/reports/`. How each area is run, and the command lines, are in `stress/README.md`.

## 1. Type round trips

Each value goes into BioLang and back by every route the SDK has: set then get a variable (`set`), a call of `fn id(x) { x }` (`call`), and evaluating the BioLang literal (`lit`). `=` the same value and type came back, `~` something else came back, `x` it was refused (an error), blank: the case does not exist in that language.

| value | python | r | javascript | dotnet | go | dart | c |
|---|---|---|---|---|---|---|---|
| `int_0` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `int_neg1` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `int_2p31` | set= call= lit= | set= call= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `int_2p53p1` | set= call= lit= |  | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `int_max64` | set= call= lit= |  | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `int_min64` | set= call= |  | set= call= | set= call= | set= call= | set= call= | set= call= |
| `int_2p64` | setx callx |  | setx callx | set~ call~ |  |  | set~ call~ |
| `float_0.1` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `float_neg0` | set= call= lit= | set= call= lit= | set~ call~ lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `float_1e308` | set= call= lit= | set= call= lit= | setx callx lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `float_5e-324` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `float_nan` | set= call= | set= call= | setx callx | set= call= | set= call= | set= call= | set= call= |
| `float_inf` | set= call= | set= call= | setx callx | set= call= | set= call= | set= call= | set= call= |
| `float_neginf` | set= call= | set= call= | setx callx | set= call= | set= call= | set= call= | set= call= |
| `float_whole` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `str_empty` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `str_unicode` | set= call= lit= | set= call= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `str_emoji` | set= call= lit= | set= call= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `str_combining` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `str_nul` | set= call= |  | set= call= | set= call= | set= call= | set= call= | set= call= |
| `str_long` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `bool_true` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `bool_false` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `null` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `list_empty` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `list_nested` | set= call= lit= | set~ call~ | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `list_mixed` | set= call= lit= | set= call= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `map_nested` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `map_unicode_keys` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `map_nonident_keys` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `map_empty` | set= call= lit= |  | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `set` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `tuple` | set= call= | set= call= |  | set= call= | set= call= | set= call= | set= call= |
| `dna` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `rna` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `protein` | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= | set= call= lit= |
| `dna_lower` | set~ call~ | set~ call~ | set= call= lit= | set~ call~ | set~ call~ | set~ call~ | set~ call~ |
| `dna_invalid` | setx callx | setx callx |  | setx callx | setx callx | setx callx | setx callx |
| `dna_1M` | set= call= | set= call= |  | set= call= | set= call= | set= call= | set= call= |
| `table_mixed` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `table_nulls` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `table_0rows` | set= call= | set~ call~ |  | set= call= | set= call= | set= call= | set= call= |
| `table_1col` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `table_unicode_cols` | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= | set= call= |
| `np_int64` | set~ call~ |  |  |  |  |  |  |
| `np_float32` | set~ call~ |  |  |  |  |  |  |
| `np_bool` | set~ call~ |  |  |  |  |  |  |
| `np_array_f64` | set~ call~ |  |  |  |  |  |  |
| `np_array_i32` | set~ call~ |  |  |  |  |  |  |
| `np_array_2d` | set~ call~ |  |  |  |  |  |  |
| `np_nan_array` | set~ call~ |  |  |  |  |  |  |
| `pd_int64` | set~ call~ |  |  |  |  |  |  |
| `pd_nan` | set~ call~ |  |  |  |  |  |  |
| `pd_NA_Int64` | set~ call~ |  |  |  |  |  |  |
| `pd_NA_string` | set~ call~ |  |  |  |  |  |  |
| `pd_datetime` | setx callx |  |  |  |  |  |  |
| `pd_category` | set~ call~ |  |  |  |  |  |  |
| `pd_series` | set~ call~ |  |  |  |  |  |  |
| `bytes` | setx callx |  |  |  |  |  |  |
| `decimal` | setx callx |  |  |  |  |  |  |
| `complex` | setx callx | setx callx |  |  |  |  |  |
| `datetime` | setx callx |  |  |  |  |  |  |
| `int_max_r` |  | set= call= lit= |  |  |  |  |  |
| `int_2p31_literal` |  | lit· |  |  |  |  |  |
| `int_2p53p1_literal` |  | lit· |  |  |  |  |  |
| `int_max64_literal` |  | lit· |  |  |  |  |  |
| `NA_logical` |  | set~ call~ |  |  |  |  |  |
| `NA_integer` |  | set~ call~ |  |  |  |  |  |
| `NA_real` |  | set~ call~ |  |  |  |  |  |
| `NA_character` |  | set~ call~ |  |  |  |  |  |
| `int_vector` |  | set= call= lit= |  |  |  |  |  |
| `dbl_vector` |  | set= call= lit= |  |  |  |  |  |
| `int_vector_NA` |  | set= call= |  |  |  |  |  |
| `dbl_vector_NA` |  | set= call= |  |  |  |  |  |
| `dbl_vector_NaN` |  | set= call= |  |  |  |  |  |
| `chr_vector_NA` |  | set= call= |  |  |  |  |  |
| `lgl_vector_NA` |  | set= call= |  |  |  |  |  |
| `I_one` |  | set~ call~ lit~ |  |  |  |  |  |
| `named_vector` |  | set~ call~ |  |  |  |  |  |
| `map_empty_name` |  | setx callx |  |  |  |  |  |
| `factor` |  | set~ call~ |  |  |  |  |  |
| `factor_NA` |  | set~ call~ |  |  |  |  |  |
| `Date` |  | set~ call~ |  |  |  |  |  |
| `POSIXct` |  | set~ call~ |  |  |  |  |  |
| `matrix` |  | set= call= |  |  |  |  |  |
| `int_matrix` |  | set~ call~ |  |  |  |  |  |
| `table_factor_col` |  | set~ call~ |  |  |  |  |  |
| `table_rownames` |  | set~ call~ |  |  |  |  |  |
| `raw` |  | setx callx |  |  |  |  |  |
| `function` |  | setx callx | setx call~ |  |  |  |  |
| `environment` |  | setx callx |  |  |  |  |  |
| `int_2p53_number` |  |  | setx callx lit~ |  |  |  |  |
| `str_lone_surrogate` |  |  | set~ call~ |  |  |  |  |
| `undefined` |  |  | set~ call~ |  |  |  |  |
| `list_sparse` |  |  | set~ call~ |  |  |  |  |
| `js_Map` |  |  | set= call= |  |  |  |  |
| `typed_f64` |  |  | set~ call~ |  |  |  |  |
| `typed_i32` |  |  | setx callx |  |  |  |  |
| `typed_u8` |  |  | setx callx |  |  |  |  |
| `date` |  |  | setx callx |  |  |  |  |
| `symbol` |  |  | setx callx |  |  |  |  |
| `dotnet_long` |  |  |  | set= call= |  |  |  |
| `dotnet_int` |  |  |  | set= call= |  |  |  |
| `dotnet_int_max` |  |  |  | set= call= |  |  |  |
| `dotnet_short` |  |  |  | set= call= |  |  |  |
| `dotnet_byte` |  |  |  | set= call= |  |  |  |
| `dotnet_uint_max` |  |  |  | set= call= |  |  |  |
| `dotnet_ulong_2p63` |  |  |  | set~ call~ |  |  |  |
| `dotnet_ulong_max` |  |  |  | set~ call~ |  |  |  |
| `dotnet_double_2.0` |  |  |  | set~ call~ |  |  |  |
| `dotnet_double_neg0` |  |  |  | set= call= |  |  |  |
| `dotnet_double_0.1` |  |  |  | set= call= |  |  |  |
| `dotnet_double_1e308` |  |  |  | set= call= |  |  |  |
| `dotnet_double_5e-324` |  |  |  | set= call= |  |  |  |
| `dotnet_double_1e20` |  |  |  | set= call= |  |  |  |
| `dotnet_double_nan` |  |  |  | setx callx |  |  |  |
| `dotnet_double_inf` |  |  |  | setx callx |  |  |  |
| `dotnet_float_0.1` |  |  |  | set= call= |  |  |  |
| `dotnet_float_2` |  |  |  | set~ call~ |  |  |  |
| `dotnet_decimal_1.10` |  |  |  | set= call= |  |  |  |
| `dotnet_decimal_whole` |  |  |  | set~ call~ |  |  |  |
| `dotnet_decimal_max` |  |  |  | set= call= |  |  |  |
| `dotnet_datetime` |  |  |  | set~ call~ |  |  |  |
| `dotnet_dateonly` |  |  |  | set~ call~ |  |  |  |
| `dotnet_guid` |  |  |  | set~ call~ |  |  |  |
| `dotnet_char` |  |  |  | set= call= |  |  |  |
| `dotnet_enum` |  |  |  | set~ call~ |  |  |  |
| `dotnet_bytes` |  |  |  | set~ call~ |  |  |  |
| `dotnet_lone_surrogate` |  |  |  | set~ call~ |  |  |  |
| `dotnet_string_null` |  |  |  | set= call= |  |  |  |
| `dotnet_wirefrom_record` |  |  |  | set= call= |  |  |  |
| `dotnet_wirefrom_anonymous` |  |  |  | set= call= |  |  |  |
| `dotnet_wirefrom_list_double` |  |  |  | set~ call~ |  |  |  |
| `dotnet_wirefrom_double_array` |  |  |  | set~ call~ |  |  |  |
| `dotnet_wirefrom_int_array` |  |  |  | set= call= |  |  |  |
| `dotnet_wirefrom_dictionary` |  |  |  | set= call= |  |  |  |
| `dotnet_wirefrom_dictionary_intkey` |  |  |  | set~ call~ |  |  |  |
| `dotnet_wirefrom_hashset` |  |  |  | set~ call~ |  |  |  |
| `dotnet_wirefrom_valuetuple` |  |  |  | set~ call~ |  |  |  |
| `dotnet_wirefrom_nan` |  |  |  | setx callx |  |  |  |
| `dotnet_wirefrom_list_with_nan` |  |  |  | setx callx |  |  |  |
| `dotnet_wirefrom_nullable` |  |  |  | set= call= |  |  |  |
| `dotnet_dollar_key` |  |  |  | setx callx |  |  |  |
| `dotnet_record_with_dollar_key_only` |  |  |  | set~ call~ |  |  |  |
| `dotnet_misspelt_tag` |  |  |  | setx callx |  |  |  |
| `dotnet_wire_set_child_node` |  |  |  | setx callx |  |  |  |
| `dotnet_matrix` |  |  |  | set= call= |  |  |  |
| `dotnet_matrix_int_data` |  |  |  | set= call= |  |  |  |
| `go_int` |  |  |  |  | set~ call~ |  |  |
| `go_int8` |  |  |  |  | set~ call~ |  |  |
| `go_int16` |  |  |  |  | set~ call~ |  |  |
| `go_int32_max` |  |  |  |  | set~ call~ |  |  |
| `go_uint8` |  |  |  |  | set~ call~ |  |  |
| `go_uint32_max` |  |  |  |  | set~ call~ |  |  |
| `go_uint64_2p63m1` |  |  |  |  | set~ call~ |  |  |
| `go_uint64_2p63` |  |  |  |  | setx callx |  |  |
| `go_uint64_max` |  |  |  |  | setx callx |  |  |
| `go_float32` |  |  |  |  | set~ call~ |  |  |
| `go_float32_whole` |  |  |  |  | set~ call~ |  |  |
| `go_float32_nan` |  |  |  |  | set~ call~ |  |  |
| `go_bytes` |  |  |  |  | set~ call~ |  |  |
| `go_nil_slice` |  |  |  |  | set~ call~ |  |  |
| `go_nil_int_slice` |  |  |  |  | set~ call~ |  |  |
| `go_int_slice` |  |  |  |  | set~ call~ |  |  |
| `go_float_slice` |  |  |  |  | set~ call~ |  |  |
| `go_string_slice` |  |  |  |  | set~ call~ |  |  |
| `go_array` |  |  |  |  | set~ call~ |  |  |
| `go_nil_map` |  |  |  |  | set~ call~ |  |  |
| `go_map_int` |  |  |  |  | set~ call~ |  |  |
| `go_map_intkey` |  |  |  |  | setx callx |  |  |
| `go_map_dollar_key` |  |  |  |  | set= call= |  |  |
| `go_struct` |  |  |  |  | setx callx |  |  |
| `go_struct_ptr` |  |  |  |  | setx callx |  |  |
| `go_ptr_int` |  |  |  |  | set~ call~ |  |  |
| `go_ptr_ptr` |  |  |  |  | set~ call~ |  |  |
| `go_nil_ptr` |  |  |  |  | set~ call~ |  |  |
| `go_time` |  |  |  |  | setx callx |  |  |
| `go_complex` |  |  |  |  | setx callx |  |  |
| `go_chan` |  |  |  |  | setx callx |  |  |
| `go_func` |  |  |  |  | setx callx |  |  |
| `go_self_ref` |  |  |  |  | setx callx |  |  |
| `go_invalid_utf8` |  |  |  |  | set~ call~ |  |  |
| `go_matrix` |  |  |  |  | set= call= |  |  |
| `go_matrix_names` |  |  |  |  | set= call= |  |  |
| `go_table_ragged` |  |  |  |  | setx callx |  |  |
| `go_dna_type_set` |  |  |  |  | set~ call~ |  |  |
| `dart_int_2p62` |  |  |  |  |  | set= call= |  |
| `dart_int_typed_list` |  |  |  |  |  | set= call= |  |
| `dart_double_typed_list` |  |  |  |  |  | set= call= |  |
| `dart_uint8list` |  |  |  |  |  | set~ call~ |  |
| `dart_int32list` |  |  |  |  |  | set~ call~ |  |
| `dart_int64list` |  |  |  |  |  | set~ call~ |  |
| `dart_float64list` |  |  |  |  |  | set~ call~ |  |
| `dart_float32list` |  |  |  |  |  | set~ call~ |  |
| `dart_float64list_nan` |  |  |  |  |  | set~ call~ |  |
| `dart_set_typed` |  |  |  |  |  | set= call= |  |
| `dart_set_of_dna_case` |  |  |  |  |  | set~ call~ |  |
| `dart_map_typed` |  |  |  |  |  | set= call= |  |
| `dart_map_int_keys` |  |  |  |  |  | setx callx |  |
| `dart_map_dollar_key` |  |  |  |  |  | set= call= |  |
| `dart_record` |  |  |  |  |  | setx callx |  |
| `dart_named_record` |  |  |  |  |  | setx callx |  |
| `dart_datetime` |  |  |  |  |  | setx callx |  |
| `dart_duration` |  |  |  |  |  | setx callx |  |
| `dart_bigint_2p64` |  |  |  |  |  | setx callx |  |
| `dart_lazy_iterable` |  |  |  |  |  | set~ call~ |  |
| `dart_lone_surrogate` |  |  |  |  |  | setx callx |  |
| `dart_self_ref` |  |  |  |  |  | setx callx |  |
| `dart_object` |  |  |  |  |  | setx callx |  |
| `dart_matrix` |  |  |  |  |  | set= call= |  |
| `dart_matrix_names` |  |  |  |  |  | set= call= |  |
| `dart_tuple_nested` |  |  |  |  |  | set= call= |  |
| `c_int_neg0` |  |  |  |  |  |  | set~ call~ |
| `c_float_exp_upper` |  |  |  |  |  |  | set= call= |
| `c_float_exp_plus` |  |  |  |  |  |  | set= call= |
| `c_float_overflow` |  |  |  |  |  |  | setx callx |
| `c_int_leading_zero` |  |  |  |  |  |  | setx callx |
| `c_bare_nan` |  |  |  |  |  |  | setx callx |
| `c_float_tag_lowercase` |  |  |  |  |  |  | setx callx |
| `c_bad_json` |  |  |  |  |  |  | setx callx |
| `c_trailing_text` |  |  |  |  |  |  | setx callx |
| `c_empty_text` |  |  |  |  |  |  | setx callx |
| `c_duplicate_keys` |  |  |  |  |  |  | set~ call~ |
| `c_record_tag` |  |  |  |  |  |  | set= call= |
| `c_map_tag` |  |  |  |  |  |  | set= call= |
| `c_tag_and_key` |  |  |  |  |  |  | setx callx |
| `c_unknown_tag` |  |  |  |  |  |  | setx callx |
| `c_opaque` |  |  |  |  |  |  | setx callx |
| `c_matrix` |  |  |  |  |  |  | set= call= |
| `c_matrix_short` |  |  |  |  |  |  | setx callx |
| `c_table_ragged` |  |  |  |  |  |  | setx callx |
| `c_table_dup_cols` |  |  |  |  |  |  | set= call= |
| `c_escaped_slash` |  |  |  |  |  |  | set= call= |
| `c_escaped_unicode` |  |  |  |  |  |  | set= call= |
| `c_lone_surrogate_escape` |  |  |  |  |  |  | setx callx |
| `c_invalid_utf8` |  |  |  |  |  |  | setx callx |
| `c_deep_nesting` |  |  |  |  |  |  | setx callx |
| `c_huge_int_text` |  |  |  |  |  |  | setx callx |

### What came back when it was not the same


**python**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `int_2p64` | set | 18446744073709551616 | ArgumentError: 18446744073709551616 is too large for a BioLang Int (64 bits) |  |
| `int_2p64` | call | 18446744073709551616 | ArgumentError: 18446744073709551616 is too large for a BioLang Int (64 bits) |  |
| `dna_lower` | set | DNA("atgc") | DNA: DNA("ATGC") | DNA |
| `dna_lower` | call | DNA("atgc") | DNA: DNA("ATGC") |  |
| `dna_invalid` | set | DNA("ATGX") | ArgumentError: invalid DNA base 'X' at position 3 |  |
| `dna_invalid` | call | DNA("ATGX") | ArgumentError: invalid DNA base 'X' at position 3 |  |
| `np_int64` | set | np.int64(7) | int: 7 | Int |
| `np_int64` | call | np.int64(7) | int: 7 |  |
| `np_float32` | set | np.float32(0.1) | float: 0.10000000149011612 | Float |
| `np_float32` | call | np.float32(0.1) | float: 0.10000000149011612 |  |
| `np_bool` | set | np.True_ | bool: True | Bool |
| `np_bool` | call | np.True_ | bool: True |  |
| `np_array_f64` | set | array([1. , 2.5]) | list: [1.0, 2.5] | List |
| `np_array_f64` | call | array([1. , 2.5]) | list: [1.0, 2.5] |  |
| `np_array_i32` | set | array([1, 2], dtype=int32) | list: [1, 2] | List |
| `np_array_i32` | call | array([1, 2], dtype=int32) | list: [1, 2] |  |
| `np_array_2d` | set | array([[1., 2.],        [3., 4.]]) | Matrix: Matrix 2 x 2 | Matrix |
| `np_array_2d` | call | array([[1., 2.],        [3., 4.]]) | Matrix: Matrix 2 x 2 |  |
| `np_nan_array` | set | array([ 1., nan]) | list: [1.0, nan] | List |
| `np_nan_array` | call | array([ 1., nan]) | list: [1.0, nan] |  |
| `pd_int64` | set |    a 0  1 1  2 | Table: Table(columns=['a'], rows=2, first=[[1], [2]]) | Table |
| `pd_int64` | call |    a 0  1 1  2 | Table: Table(columns=['a'], rows=2, first=[[1], [2]]) |  |
| `pd_nan` | set |      f 0  1.0 1  NaN | Table: Table(columns=['f'], rows=2, first=[[1.0], [None]]) | Table |
| `pd_nan` | call |      f 0  1.0 1  NaN | Table: Table(columns=['f'], rows=2, first=[[1.0], [None]]) |  |
| `pd_NA_Int64` | set |       i 0     1 1  <NA> | Table: Table(columns=['i'], rows=2, first=[[1], [None]]) | Table |
| `pd_NA_Int64` | call |       i 0     1 1  <NA> | Table: Table(columns=['i'], rows=2, first=[[1], [None]]) |  |
| `pd_NA_string` | set |       s 0     a 1  <NA> | Table: Table(columns=['s'], rows=2, first=[['a'], [None]]) | Table |
| `pd_NA_string` | call |       s 0     a 1  <NA> | Table: Table(columns=['s'], rows=2, first=[['a'], [None]]) |  |
| `pd_datetime` | set |            d 0 2024-01-02 | ArgumentError: BioLang has no value for a Python Timestamp |  |
| `pd_datetime` | call |            d 0 2024-01-02 | ArgumentError: BioLang has no value for a Python Timestamp |  |
| `pd_category` | set |    c 0  x 1  y 2  x | Table: Table(columns=['c'], rows=3, first=[['x'], ['y']]) | Table |
| `pd_category` | call |    c 0  x 1  y 2  x | Table: Table(columns=['c'], rows=3, first=[['x'], ['y']]) |  |
| `pd_series` | set | 0    1 1    2 2    3 dtype: int64 | list: [1, 2, 3] | List |
| `pd_series` | call | 0    1 1    2 2    3 dtype: int64 | list: [1, 2, 3] |  |
| `bytes` | set | b'abc' | ArgumentError: BioLang has no value for a Python bytes |  |
| `bytes` | call | b'abc' | ArgumentError: BioLang has no value for a Python bytes |  |
| `decimal` | set | Decimal('1.10') | ArgumentError: BioLang has no value for a Python Decimal |  |
| `decimal` | call | Decimal('1.10') | ArgumentError: BioLang has no value for a Python Decimal |  |
| `complex` | set | (1+2j) | ArgumentError: BioLang has no value for a Python complex |  |
| `complex` | call | (1+2j) | ArgumentError: BioLang has no value for a Python complex |  |
| `datetime` | set | datetime.date(2024, 1, 2) | ArgumentError: BioLang has no value for a Python date |  |
| `datetime` | call | datetime.date(2024, 1, 2) | ArgumentError: BioLang has no value for a Python date |  |

**r**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `int_2p31_literal` | lit | 2147483648 | numeric: numeric: 2147483648 |  |
| `int_2p53p1_literal` | lit | 9007199254740993 | numeric: numeric: 9007199254740992 |  |
| `int_max64_literal` | lit | 9223372036854775807 | numeric: numeric: 9.2233720368547758e+18 |  |
| `NA_logical` | set | logical: NA | NULL: NULL: NULL | Nil |
| `NA_logical` | call | logical: NA | NULL: NULL: NULL |  |
| `NA_integer` | set | integer: NA_integer_ | NULL: NULL: NULL | Nil |
| `NA_integer` | call | integer: NA_integer_ | NULL: NULL: NULL |  |
| `NA_real` | set | numeric: NA_real_ | NULL: NULL: NULL | Nil |
| `NA_real` | call | numeric: NA_real_ | NULL: NULL: NULL |  |
| `NA_character` | set | character: NA_character_ | NULL: NULL: NULL | Nil |
| `NA_character` | call | character: NA_character_ | NULL: NULL: NULL |  |
| `list_nested` | set | list: list(list(1L, 2L), list(3L, list(4L, 5L))) | list: list: list(1:2, list(3L, 4:5)) | List |
| `list_nested` | call | list: list(list(1L, 2L), list(3L, list(4L, 5L))) | list: list: list(1:2, list(3L, 4:5)) |  |
| `I_one` | set | AsIs: structure(1L, class = "AsIs") | integer: integer: 1L | List |
| `I_one` | call | AsIs: structure(1L, class = "AsIs") | integer: integer: 1L |  |
| `I_one` | lit | [1] | integer: integer: 1L |  |
| `named_vector` | set | numeric: c(a = 1, b = 2) | numeric: numeric: c(1, 2) | List |
| `named_vector` | call | numeric: c(a = 1, b = 2) | numeric: numeric: c(1, 2) |  |
| `map_empty_name` | set | list: list(1L, b = 2L) | ArgumentError: a record's fields all have names; one is unnamed |  |
| `map_empty_name` | call | list: list(1L, b = 2L) | ArgumentError: a record's fields all have names; one is unnamed |  |
| `dna_lower` | set | bl_dna: structure("atgc", class = "bl_dna") | bl_dna: bl_dna: structure("ATGC", class = "bl_dna") | DNA |
| `dna_lower` | call | bl_dna: structure("atgc", class = "bl_dna") | bl_dna: bl_dna: structure("ATGC", class = "bl_dna") |  |
| `dna_invalid` | set | bl_dna: structure("ATGX", class = "bl_dna") | ArgumentError: invalid DNA base 'X' at position 3 |  |
| `dna_invalid` | call | bl_dna: structure("ATGX", class = "bl_dna") | ArgumentError: invalid DNA base 'X' at position 3 |  |
| `factor` | set | factor: structure(c(1L, 2L, 1L), levels = c("x", "y"), class = "factor | character: character: c("x", "y", "x") | List |
| `factor` | call | factor: structure(c(1L, 2L, 1L), levels = c("x", "y"), class = "factor | character: character: c("x", "y", "x") |  |
| `factor_NA` | set | factor: structure(c(1L, NA), levels = "x", class = "factor") | character: character: c("x", NA) | List |
| `factor_NA` | call | factor: structure(c(1L, NA), levels = "x", class = "factor") | character: character: c("x", NA) |  |
| `Date` | set | Date: structure(19724, class = "Date") | numeric: numeric: 19724 | Float |
| `Date` | call | Date: structure(19724, class = "Date") | numeric: numeric: 19724 |  |
| `POSIXct` | set | POSIXct/POSIXt: structure(1704164645, class = c("POSIXct", "POSIXt"),  | numeric: numeric: 1704164645 | Float |
| `POSIXct` | call | POSIXct/POSIXt: structure(1704164645, class = c("POSIXct", "POSIXt"),  | numeric: numeric: 1704164645 |  |
| `int_matrix` | set | matrix/array: structure(1:4, dim = c(2L, 2L)) | matrix/array: matrix/array: structure(c(1, 2, 3, 4), dim = c(2L, 2L)) | Matrix |
| `int_matrix` | call | matrix/array: structure(1:4, dim = c(2L, 2L)) | matrix/array: matrix/array: structure(c(1, 2, 3, 4), dim = c(2L, 2L)) |  |
| `table_0rows` | set | data.frame: structure(list(a = integer(0), b = character(0)), class =  | data.frame: data.frame: structure(list(a = list(), b = list()), row.names = integer(0), class = "data.frame") | Table |
| `table_0rows` | call | data.frame: structure(list(a = integer(0), b = character(0)), class =  | data.frame: data.frame: structure(list(a = list(), b = list()), row.names = integer(0), class = "data.frame") |  |
| `table_factor_col` | set | data.frame: structure(list(f = structure(1:2, levels = c("a", "b"), cl | data.frame: data.frame: structure(list(f = c("a", "b")), row.names = 1:2, class = "data.frame") | Table |
| `table_factor_col` | call | data.frame: structure(list(f = structure(1:2, levels = c("a", "b"), cl | data.frame: data.frame: structure(list(f = c("a", "b")), row.names = 1:2, class = "data.frame") |  |
| `table_rownames` | set | data.frame: structure(list(x = 1:2), class = "data.frame", row.names = | data.frame: data.frame: structure(list(x = 1:2), row.names = 1:2, class = "data.frame") | Table |
| `table_rownames` | call | data.frame: structure(list(x = 1:2), class = "data.frame", row.names = | data.frame: data.frame: structure(list(x = 1:2), row.names = 1:2, class = "data.frame") |  |
| `raw` | set | raw: as.raw(c(0x01, 0x02)) | ArgumentError: BioLang has no value for an R Raw |  |
| `raw` | call | raw: as.raw(c(0x01, 0x02)) | ArgumentError: BioLang has no value for an R Raw |  |
| `complex` | set | complex: 1+2i | ArgumentError: BioLang has no value for an R Complexes |  |
| `complex` | call | complex: 1+2i | ArgumentError: BioLang has no value for an R Complexes |  |
| `function` | set | function: function (x)  x | ArgumentError: an R function cannot be passed to BioLang yet; define the function with bl_eval("fn ...") and p |  |
| `function` | call | function: function (x)  x | ArgumentError: an R function cannot be passed to BioLang yet; define the function with bl_eval("fn ...") and p |  |
| `environment` | set | environment: <environment> | ArgumentError: BioLang has no value for an R Environment |  |
| `environment` | call | environment: <environment> | ArgumentError: BioLang has no value for an R Environment |  |

**javascript**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `int_2p64` | set | 18446744073709551616n | Error: invalid signed 64-bit integer |  |
| `int_2p64` | call | 18446744073709551616n | Error: invalid signed 64-bit integer |  |
| `int_2p53_number` | set | 9007199254740992 | Error: unsafe JavaScript integer; pass a bigint to preserve it exactly |  |
| `int_2p53_number` | call | 9007199254740992 | Error: unsafe JavaScript integer; pass a bigint to preserve it exactly |  |
| `int_2p53_number` | lit | 9007199254740992 | bigint: 9007199254740992n |  |
| `float_neg0` | set | -0 | number: 0 | Int |
| `float_neg0` | call | -0 | number: 0 |  |
| `float_1e308` | set | 1e+308 | Error: unsafe JavaScript integer; pass a bigint to preserve it exactly |  |
| `float_1e308` | call | 1e+308 | Error: unsafe JavaScript integer; pass a bigint to preserve it exactly |  |
| `float_nan` | set | "NaN" | TypeError: Cannot marshal non-finite JavaScript number NaN; BioLang Float values must be finite |  |
| `float_nan` | call | "NaN" | TypeError: Cannot marshal non-finite JavaScript number NaN; BioLang Float values must be finite |  |
| `float_inf` | set | "Infinity" | TypeError: Cannot marshal non-finite JavaScript number Infinity; BioLang Float values must be finite |  |
| `float_inf` | call | "Infinity" | TypeError: Cannot marshal non-finite JavaScript number Infinity; BioLang Float values must be finite |  |
| `float_neginf` | set | "-Infinity" | TypeError: Cannot marshal non-finite JavaScript number -Infinity; BioLang Float values must be finite |  |
| `float_neginf` | call | "-Infinity" | TypeError: Cannot marshal non-finite JavaScript number -Infinity; BioLang Float values must be finite |  |
| `str_lone_surrogate` | set | "a\ud800b" | string: "a�b" | Str |
| `str_lone_surrogate` | call | "a\ud800b" | string: "a�b" |  |
| `undefined` | set | undefined | null: null | Nil |
| `undefined` | call | undefined | null: null |  |
| `list_sparse` | set | [1,null,3] | Array: [1,null,3] | List |
| `list_sparse` | call | [1,null,3] | Array: [1,null,3] |  |
| `typed_f64` | set | Float64Array[1,2.5] | Array: [1,2.5] | List |
| `typed_f64` | call | Float64Array[1,2.5] | Array: [1,2.5] |  |
| `typed_i32` | set | Int32Array[1,2] | TypeError: Cannot marshal JavaScript Int32Array |  |
| `typed_i32` | call | Int32Array[1,2] | TypeError: Cannot marshal JavaScript Int32Array |  |
| `typed_u8` | set | Uint8Array[1,2,255] | TypeError: Uint8Array has no unambiguous BioLang type; wrap Phred scores in BioQualityValue or pass Array.from |  |
| `typed_u8` | call | Uint8Array[1,2,255] | TypeError: Uint8Array has no unambiguous BioLang type; wrap Phred scores in BioQualityValue or pass Array.from |  |
| `date` | set | Date "2024-01-02T00:00:00.000Z" | TypeError: Cannot marshal JavaScript Date |  |
| `date` | call | Date "2024-01-02T00:00:00.000Z" | TypeError: Cannot marshal JavaScript Date |  |
| `function` | set | (x) => x | TypeError: Cannot marshal JavaScript function as a BioLang value |  |
| `function` | call | (x) => x | bound BioValueHandle: <describe failed: cannot access field on Function> |  |
| `symbol` | set | Symbol(s) | TypeError: Cannot marshal JavaScript symbol as a BioLang value |  |
| `symbol` | call | Symbol(s) | TypeError: Cannot marshal JavaScript symbol as a BioLang value |  |

**dotnet**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `int_2p64` | set | 18446744073709551616 | JsonValue(Number, float): 1.8446744073709552e+19 | Float |
| `int_2p64` | call | 18446744073709551616 | JsonValue(Number, float): 1.8446744073709552e+19 |  |
| `dna_lower` | set | {"$dna":"atgc"} | JsonObject($dna): {"$dna":"ATGC"} | DNA |
| `dna_lower` | call | {"$dna":"atgc"} | JsonObject($dna): {"$dna":"ATGC"} |  |
| `dna_invalid` | set | {"$dna":"ATGX"} | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `dna_invalid` | call | {"$dna":"ATGX"} | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `dotnet_ulong_2p63` | set | 9223372036854775808 | JsonValue(Number, float): 9.223372036854776e+18 | Float |
| `dotnet_ulong_2p63` | call | 9223372036854775808 | JsonValue(Number, float): 9.223372036854776e+18 |  |
| `dotnet_ulong_max` | set | 18446744073709551615 | JsonValue(Number, float): 1.8446744073709552e+19 | Float |
| `dotnet_ulong_max` | call | 18446744073709551615 | JsonValue(Number, float): 1.8446744073709552e+19 |  |
| `dotnet_double_2.0` | set | 2 | JsonValue(Number, int): 2 | Int |
| `dotnet_double_2.0` | call | 2 | JsonValue(Number, int): 2 |  |
| `dotnet_double_nan` | set | <ToJsonString failed: ArgumentException: .NET number values such as po | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_double_nan` | call | <ToJsonString failed: ArgumentException: .NET number values such as po | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_double_inf` | set | <ToJsonString failed: ArgumentException: .NET number values such as po | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_double_inf` | call | <ToJsonString failed: ArgumentException: .NET number values such as po | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_float_2` | set | 2 | JsonValue(Number, int): 2 | Int |
| `dotnet_float_2` | call | 2 | JsonValue(Number, int): 2 |  |
| `dotnet_decimal_whole` | set | 3 | JsonValue(Number, int): 3 | Int |
| `dotnet_decimal_whole` | call | 3 | JsonValue(Number, int): 3 |  |
| `dotnet_datetime` | set | "2024-01-02T00:00:00" | JsonValue(String): "2024-01-02T00:00:00" | Str |
| `dotnet_datetime` | call | "2024-01-02T00:00:00" | JsonValue(String): "2024-01-02T00:00:00" |  |
| `dotnet_dateonly` | set | "2024-01-02" | JsonValue(String): "2024-01-02" | Str |
| `dotnet_dateonly` | call | "2024-01-02" | JsonValue(String): "2024-01-02" |  |
| `dotnet_guid` | set | "12345678-1234-1234-1234-123456789abc" | JsonValue(String): "12345678-1234-1234-1234-123456789abc" | Str |
| `dotnet_guid` | call | "12345678-1234-1234-1234-123456789abc" | JsonValue(String): "12345678-1234-1234-1234-123456789abc" |  |
| `dotnet_enum` | set | 1 | JsonValue(Number, int): 1 | Int |
| `dotnet_enum` | call | 1 | JsonValue(Number, int): 1 |  |
| `dotnet_bytes` | set | "AQID" | JsonValue(String): "AQID" | Str |
| `dotnet_bytes` | call | "AQID" | JsonValue(String): "AQID" |  |
| `dotnet_lone_surrogate` | set | "a\uFFFDb" | JsonValue(String): "a�b" | Str |
| `dotnet_lone_surrogate` | call | "a\uFFFDb" | JsonValue(String): "a�b" |  |
| `dotnet_wirefrom_list_double` | set | [1,2.5] | JsonArray: [1,2.5] | List |
| `dotnet_wirefrom_list_double` | call | [1,2.5] | JsonArray: [1,2.5] |  |
| `dotnet_wirefrom_double_array` | set | [0,0.5,1] | JsonArray: [0,0.5,1] | List |
| `dotnet_wirefrom_double_array` | call | [0,0.5,1] | JsonArray: [0,0.5,1] |  |
| `dotnet_wirefrom_dictionary_intkey` | set | {"1":"a"} | JsonObject: {"1":"a"} | Record |
| `dotnet_wirefrom_dictionary_intkey` | call | {"1":"a"} | JsonObject: {"1":"a"} |  |
| `dotnet_wirefrom_hashset` | set | [1,2,3] | JsonArray: [1,2,3] | List |
| `dotnet_wirefrom_hashset` | call | [1,2,3] | JsonArray: [1,2,3] |  |
| `dotnet_wirefrom_valuetuple` | set | {} | JsonObject: {} | Record |
| `dotnet_wirefrom_valuetuple` | call | {} | JsonObject: {} |  |
| `dotnet_wirefrom_nan` | set | <could not be made: ArgumentException: .NET number values such as posi | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_wirefrom_nan` | call | <could not be made: ArgumentException: .NET number values such as posi | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_wirefrom_list_with_nan` | set | <could not be made: ArgumentException: .NET number values such as posi | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_wirefrom_list_with_nan` | call | <could not be made: ArgumentException: .NET number values such as posi | ArgumentException: .NET number values such as positive and negative infinity cannot be written as valid JSON.  |  |
| `dotnet_dollar_key` | set | {"$dna":"x","n":1} | ArgumentError: an object with a key that starts with '$' is a tag and has only that key; got $dna, n |  |
| `dotnet_dollar_key` | call | {"$dna":"x","n":1} | ArgumentError: an object with a key that starts with '$' is a tag and has only that key; got $dna, n |  |
| `dotnet_record_with_dollar_key_only` | set | {"$dna":"ACGT"} | JsonObject($dna): {"$dna":"ACGT"} | DNA |
| `dotnet_record_with_dollar_key_only` | call | {"$dna":"ACGT"} | JsonObject($dna): {"$dna":"ACGT"} |  |
| `dotnet_misspelt_tag` | set | {"$dan":"ACGT"} | ArgumentError: unknown tag '$dan' |  |
| `dotnet_misspelt_tag` | call | {"$dan":"ACGT"} | ArgumentError: unknown tag '$dan' |  |
| `dotnet_wire_set_child_node` | set | <could not be made: InvalidOperationException: The node already has a  | InvalidOperationException: The node already has a parent. |  |
| `dotnet_wire_set_child_node` | call | <could not be made: InvalidOperationException: The node already has a  | InvalidOperationException: The node already has a parent. |  |

**go**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `dna_lower` | set | biolang.DNA("atgc") | biolang.DNA: biolang.DNA("ATGC") | DNA |
| `dna_lower` | call | biolang.DNA("atgc") | biolang.DNA: biolang.DNA("ATGC") |  |
| `dna_invalid` | set | biolang.DNA("ATGX") | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `dna_invalid` | call | biolang.DNA("ATGX") | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `go_int` | set | 7 | int64: 7 | Int |
| `go_int` | call | 7 | int64: 7 |  |
| `go_int8` | set | -8 | int64: -8 | Int |
| `go_int8` | call | -8 | int64: -8 |  |
| `go_int16` | set | 300 | int64: 300 | Int |
| `go_int16` | call | 300 | int64: 300 |  |
| `go_int32_max` | set | 2147483647 | int64: 2147483647 | Int |
| `go_int32_max` | call | 2147483647 | int64: 2147483647 |  |
| `go_uint8` | set | 0xff | int64: 255 | Int |
| `go_uint8` | call | 0xff | int64: 255 |  |
| `go_uint32_max` | set | 0xffffffff | int64: 4294967295 | Int |
| `go_uint32_max` | call | 0xffffffff | int64: 4294967295 |  |
| `go_uint64_2p63m1` | set | 0x7fffffffffffffff | int64: 9223372036854775807 | Int |
| `go_uint64_2p63m1` | call | 0x7fffffffffffffff | int64: 9223372036854775807 |  |
| `go_uint64_2p63` | set | 0x8000000000000000 | ArgumentError: 9223372036854775808 is too large for a BioLang Int (64 bits) |  |
| `go_uint64_2p63` | call | 0x8000000000000000 | ArgumentError: 9223372036854775808 is too large for a BioLang Int (64 bits) |  |
| `go_uint64_max` | set | 0xffffffffffffffff | ArgumentError: 18446744073709551615 is too large for a BioLang Int (64 bits) |  |
| `go_uint64_max` | call | 0xffffffffffffffff | ArgumentError: 18446744073709551615 is too large for a BioLang Int (64 bits) |  |
| `go_float32` | set | 0.1 | float64: 0.10000000149011612 | Float |
| `go_float32` | call | 0.1 | float64: 0.10000000149011612 |  |
| `go_float32_whole` | set | 2 | float64: 2 | Float |
| `go_float32_whole` | call | 2 | float64: 2 |  |
| `go_float32_nan` | set | NaN | float64: NaN | Float |
| `go_float32_nan` | call | NaN | float64: NaN |  |
| `go_bytes` | set | []byte{0x61, 0x62, 0x63} | []interface {}: []interface {}{97, 98, 99} | List |
| `go_bytes` | call | []byte{0x61, 0x62, 0x63} | []interface {}: []interface {}{97, 98, 99} |  |
| `go_nil_slice` | set | []interface {}(nil) | []interface {}: []interface {}{} | List |
| `go_nil_slice` | call | []interface {}(nil) | []interface {}: []interface {}{} |  |
| `go_nil_int_slice` | set | []int(nil) | []interface {}: []interface {}{} | List |
| `go_nil_int_slice` | call | []int(nil) | []interface {}: []interface {}{} |  |
| `go_int_slice` | set | []int{1, 2} | []interface {}: []interface {}{1, 2} | List |
| `go_int_slice` | call | []int{1, 2} | []interface {}: []interface {}{1, 2} |  |
| `go_float_slice` | set | []float64{1, 2.5} | []interface {}: []interface {}{1, 2.5} | List |
| `go_float_slice` | call | []float64{1, 2.5} | []interface {}: []interface {}{1, 2.5} |  |
| `go_string_slice` | set | []string{"a", "b"} | []interface {}: []interface {}{"a", "b"} | List |
| `go_string_slice` | call | []string{"a", "b"} | []interface {}: []interface {}{"a", "b"} |  |
| `go_array` | set | [3]int64{1, 2, 3} | []interface {}: []interface {}{1, 2, 3} | List |
| `go_array` | call | [3]int64{1, 2, 3} | []interface {}: []interface {}{1, 2, 3} |  |
| `go_nil_map` | set | map[string]interface {}(nil) | map[string]interface {}: map[string]interface {}{} | Record |
| `go_nil_map` | call | map[string]interface {}(nil) | map[string]interface {}: map[string]interface {}{} |  |
| `go_map_int` | set | map[string]int{"a":1} | map[string]interface {}: map[string]interface {}{"a":1} | Record |
| `go_map_int` | call | map[string]int{"a":1} | map[string]interface {}: map[string]interface {}{"a":1} |  |
| `go_map_intkey` | set | map[int]string{1:"a"} | ArgumentError: a record's keys are strings; this map's keys are int |  |
| `go_map_intkey` | call | map[int]string{1:"a"} | ArgumentError: a record's keys are strings; this map's keys are int |  |
| `go_struct` | set | main.point{X:1, Y:2} | ArgumentError: BioLang has no value for a Go main.point |  |
| `go_struct` | call | main.point{X:1, Y:2} | ArgumentError: BioLang has no value for a Go main.point |  |
| `go_struct_ptr` | set | &main.point{X:1, Y:2} | ArgumentError: BioLang has no value for a Go main.point |  |
| `go_struct_ptr` | call | &main.point{X:1, Y:2} | ArgumentError: BioLang has no value for a Go main.point |  |
| `go_ptr_int` | set | (*int64)(0x3c668e0c61f0) | int64: 5 | Int |
| `go_ptr_int` | call | (*int64)(0x3c668e0c61f0) | int64: 5 |  |
| `go_ptr_ptr` | set | (**int64)(0x3c668e0c00c0) | int64: 5 | Int |
| `go_ptr_ptr` | call | (**int64)(0x3c668e0c00c0) | int64: 5 |  |
| `go_nil_ptr` | set | (*int64)(nil) | nil: <nil> | Nil |
| `go_nil_ptr` | call | (*int64)(nil) | nil: <nil> |  |
| `go_time` | set | time.Date(2024, time.January, 2, 0, 0, 0, 0, time.UTC) | ArgumentError: BioLang has no value for a Go time.Time |  |
| `go_time` | call | time.Date(2024, time.January, 2, 0, 0, 0, 0, time.UTC) | ArgumentError: BioLang has no value for a Go time.Time |  |
| `go_complex` | set | (1+2i) | ArgumentError: BioLang has no value for a Go complex128 |  |
| `go_complex` | call | (1+2i) | ArgumentError: BioLang has no value for a Go complex128 |  |
| `go_chan` | set | (chan int)(0x3c668e0e2150) | ArgumentError: BioLang has no value for a Go chan int |  |
| `go_chan` | call | (chan int)(0x3c668e0e2150) | ArgumentError: BioLang has no value for a Go chan int |  |
| `go_func` | set | (func())(0x7ff6ef91f300) | ArgumentError: BioLang has no value for a Go func() |  |
| `go_func` | call | (func())(0x7ff6ef91f300) | ArgumentError: BioLang has no value for a Go func() |  |
| `go_self_ref` | set | []any{<itself>} | ArgumentError: the value nests more than 200 deep; does a slice or map contain itself? |  |
| `go_self_ref` | call | []any{<itself>} | ArgumentError: the value nests more than 200 deep; does a slice or map contain itself? |  |
| `go_invalid_utf8` | set | "a\xffb" | string: "a�b" | Str |
| `go_invalid_utf8` | call | "a\xffb" | string: "a�b" |  |
| `go_table_ragged` | set | Table(columns=["a" "b"], rows=1, first=[][]interface {}{[]interface {} | ArgumentError: table row 0 has 1 values for 2 columns |  |
| `go_table_ragged` | call | Table(columns=["a" "b"], rows=1, first=[][]interface {}{[]interface {} | ArgumentError: table row 0 has 1 values for 2 columns |  |
| `go_dna_type_set` | set | biolang.Set{Items:[]interface {}{"AC", "AC"}} | biolang.Set: biolang.Set{Items:[]interface {}{"AC"}} | Set |
| `go_dna_type_set` | call | biolang.Set{Items:[]interface {}{"AC", "AC"}} | biolang.Set: biolang.Set{Items:[]interface {}{"AC"}} |  |

**dart**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `dna_lower` | set | Dna('atgc') | Dna: Dna('ATGC') | DNA |
| `dna_lower` | call | Dna('atgc') | Dna: Dna('ATGC') |  |
| `dna_invalid` | set | Dna('ATGX') | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `dna_invalid` | call | Dna('ATGX') | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `dart_uint8list` | set | Uint8List[1, 2, 255] | List<Object?>: [1, 2, 255] | List |
| `dart_uint8list` | call | Uint8List[1, 2, 255] | List<Object?>: [1, 2, 255] |  |
| `dart_int32list` | set | Int32List[-1, 2] | List<Object?>: [-1, 2] | List |
| `dart_int32list` | call | Int32List[-1, 2] | List<Object?>: [-1, 2] |  |
| `dart_int64list` | set | Int64List[9223372036854775807] | List<Object?>: [9223372036854775807] | List |
| `dart_int64list` | call | Int64List[9223372036854775807] | List<Object?>: [9223372036854775807] |  |
| `dart_float64list` | set | Float64List[1.0, 2.5] | List<Object?>: [1.0, 2.5] | List |
| `dart_float64list` | call | Float64List[1.0, 2.5] | List<Object?>: [1.0, 2.5] |  |
| `dart_float32list` | set | Float32List[0.10000000149011612] | List<Object?>: [0.10000000149011612] | List |
| `dart_float32list` | call | Float32List[0.10000000149011612] | List<Object?>: [0.10000000149011612] |  |
| `dart_float64list_nan` | set | Float64List[1.0, NaN] | List<Object?>: [1.0, NaN] | List |
| `dart_float64list_nan` | call | Float64List[1.0, NaN] | List<Object?>: [1.0, NaN] |  |
| `dart_set_of_dna_case` | set | Set{Dna('AC'), Dna('ac')} | _Set<Object?>: Set{Dna('AC')} | Set |
| `dart_set_of_dna_case` | call | Set{Dna('AC'), Dna('ac')} | _Set<Object?>: Set{Dna('AC')} |  |
| `dart_map_int_keys` | set | {1: "a"} | ArgumentError: a record's keys are strings; this map has the key 1 |  |
| `dart_map_int_keys` | call | {1: "a"} | ArgumentError: a record's keys are strings; this map has the key 1 |  |
| `dart_record` | set | (1, a) | ArgumentError: BioLang has no value for a Dart (int, String) |  |
| `dart_record` | call | (1, a) | ArgumentError: BioLang has no value for a Dart (int, String) |  |
| `dart_named_record` | set | (a: 1) | ArgumentError: BioLang has no value for a Dart ({int a}) |  |
| `dart_named_record` | call | (a: 1) | ArgumentError: BioLang has no value for a Dart ({int a}) |  |
| `dart_datetime` | set | 2024-01-02 00:00:00.000Z | ArgumentError: BioLang has no value for a Dart DateTime |  |
| `dart_datetime` | call | 2024-01-02 00:00:00.000Z | ArgumentError: BioLang has no value for a Dart DateTime |  |
| `dart_duration` | set | 0:00:01.000000 | ArgumentError: BioLang has no value for a Dart Duration |  |
| `dart_duration` | call | 0:00:01.000000 | ArgumentError: BioLang has no value for a Dart Duration |  |
| `dart_bigint_2p64` | set | 18446744073709551616 | ArgumentError: BioLang has no value for a Dart _BigIntImpl |  |
| `dart_bigint_2p64` | call | 18446744073709551616 | ArgumentError: BioLang has no value for a Dart _BigIntImpl |  |
| `dart_lazy_iterable` | set | (2, 4, 6) | List<Object?>: [2, 4, 6] | List |
| `dart_lazy_iterable` | call | (2, 4, 6) | List<Object?>: [2, 4, 6] |  |
| `dart_lone_surrogate` | set | "a\ud800b" | ArgumentError: not JSON: unexpected end of hex escape at line 1 column 9 |  |
| `dart_lone_surrogate` | call | "a\ud800b" | ArgumentError: not JSON: unexpected end of hex escape at line 1 column 10 |  |
| `dart_self_ref` | set | [<itself>] | ArgumentError: the value nests more than 200 deep; does a list or map contain itself? |  |
| `dart_self_ref` | call | [<itself>] | ArgumentError: the value nests more than 200 deep; does a list or map contain itself? |  |
| `dart_object` | set | Instance of 'Object' | ArgumentError: BioLang has no value for a Dart Object |  |
| `dart_object` | call | Instance of 'Object' | ArgumentError: BioLang has no value for a Dart Object |  |

**c**

| value | route | sent | came back / error | BioLang saw |
|---|---|---|---|---|
| `int_2p64` | set | 18446744073709551616 | float: 1.8446744073709552e+19 | Float |
| `int_2p64` | call | 18446744073709551616 | float: 1.8446744073709552e+19 |  |
| `dna_lower` | set | {"$dna":"atgc"} | $dna: {"$dna":"ATGC"} | DNA |
| `dna_lower` | call | {"$dna":"atgc"} | $dna: {"$dna":"ATGC"} |  |
| `dna_invalid` | set | {"$dna":"ATGX"} | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `dna_invalid` | call | {"$dna":"ATGX"} | ArgumentError: $dna: invalid DNA base 'X' at position 3 |  |
| `c_int_neg0` | set | -0 | float: -0.0 | Float |
| `c_int_neg0` | call | -0 | float: -0.0 |  |
| `c_float_overflow` | set | 1e400 | ArgumentError: not JSON: number out of range at line 1 column 5 |  |
| `c_float_overflow` | call | 1e400 | ArgumentError: not JSON: number out of range at line 1 column 6 |  |
| `c_int_leading_zero` | set | 007 | ArgumentError: not JSON: invalid number at line 1 column 2 |  |
| `c_int_leading_zero` | call | 007 | ArgumentError: not JSON: invalid number at line 1 column 3 |  |
| `c_bare_nan` | set | NaN | ArgumentError: not JSON: expected value at line 1 column 1 |  |
| `c_bare_nan` | call | NaN | ArgumentError: not JSON: expected value at line 1 column 2 |  |
| `c_float_tag_lowercase` | set | {"$float":"nan"} | ArgumentError: $float is "NaN", "Infinity" or "-Infinity" |  |
| `c_float_tag_lowercase` | call | {"$float":"nan"} | ArgumentError: $float is "NaN", "Infinity" or "-Infinity" |  |
| `c_bad_json` | set | [1,2 | ArgumentError: not JSON: EOF while parsing a list at line 1 column 4 |  |
| `c_bad_json` | call | [1,2 | ArgumentError: not JSON: EOF while parsing a list at line 1 column 6 |  |
| `c_trailing_text` | set | 1 2 | ArgumentError: not JSON: trailing characters at line 1 column 3 |  |
| `c_trailing_text` | call | 1 2 | ArgumentError: not JSON: expected `,` or `]` at line 1 column 4 |  |
| `c_empty_text` | set |  | ArgumentError: not JSON: EOF while parsing a value at line 1 column 0 |  |
| `c_empty_text` | call |  | ArityError: missing argument 'x' |  |
| `c_duplicate_keys` | set | {"a":1,"a":2} | record: {"a":2} | Record |
| `c_duplicate_keys` | call | {"a":1,"a":2} | record: {"a":2} |  |
| `c_tag_and_key` | set | {"$dna":"ACGT","n":1} | ArgumentError: an object with a key that starts with '$' is a tag and has only that key; got $dna, n |  |
| `c_tag_and_key` | call | {"$dna":"ACGT","n":1} | ArgumentError: an object with a key that starts with '$' is a tag and has only that key; got $dna, n |  |
| `c_unknown_tag` | set | {"$dan":"ACGT"} | ArgumentError: unknown tag '$dan' |  |
| `c_unknown_tag` | call | {"$dan":"ACGT"} | ArgumentError: unknown tag '$dan' |  |
| `c_opaque` | set | {"$opaque":{"type":"Stream","text":"x"}} | ArgumentError: an $opaque value has no wire form and cannot be sent back |  |
| `c_opaque` | call | {"$opaque":{"type":"Stream","text":"x"}} | ArgumentError: an $opaque value has no wire form and cannot be sent back |  |
| `c_matrix_short` | set | {"$matrix":{"nrow":2,"ncol":2,"data":[1.0]}} | ArgumentError: data length 1 != nrow(2) * ncol(2) |  |
| `c_matrix_short` | call | {"$matrix":{"nrow":2,"ncol":2,"data":[1.0]}} | ArgumentError: data length 1 != nrow(2) * ncol(2) |  |
| `c_table_ragged` | set | {"$table":{"columns":["a","b"],"rows":[[1]]}} | ArgumentError: $table row 0 has 1 values for 2 columns |  |
| `c_table_ragged` | call | {"$table":{"columns":["a","b"],"rows":[[1]]}} | ArgumentError: $table row 0 has 1 values for 2 columns |  |
| `c_lone_surrogate_escape` | set | "a\ud800b" | ArgumentError: not JSON: unexpected end of hex escape at line 1 column 9 |  |
| `c_lone_surrogate_escape` | call | "a\ud800b" | ArgumentError: not JSON: unexpected end of hex escape at line 1 column 10 |  |
| `c_invalid_utf8` | set | "a\xffb" | ArgumentError: the value is not UTF-8 |  |
| `c_invalid_utf8` | call | "a\xffb" | ArgumentError: the arguments is not UTF-8 |  |
| `c_deep_nesting` | set | [[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[ | ArgumentError: not JSON: recursion limit exceeded at line 1 column 128 |  |
| `c_deep_nesting` | call | [[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[[ | ArgumentError: not JSON: recursion limit exceeded at line 1 column 128 |  |
| `c_huge_int_text` | set | 9999999999999999999999999999999999999999999999999999999999999999999999 | ArgumentError: not JSON: number out of range at line 1 column 400 |  |
| `c_huge_int_text` | call | 9999999999999999999999999999999999999999999999999999999999999999999999 | ArgumentError: not JSON: number out of range at line 1 column 401 |  |

## 2. Large data

Seconds for the transfer alone (the value is built before the clock starts), and the peak memory of the whole process as measured from outside (`peak MB`, with the process's baseline after loading the SDK). `in` is host to BioLang, `out` BioLang to host. A step that failed stops the larger sizes of that test.


**python** (baseline 26 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.008 | 87 |  |
| table_in | 100,000 | yes | 0.071 | 149 |  |
| table_in | 1,000,000 | yes | 1.268 | 833 |  |
| table_out | 10,000 | yes | 0.004 | 87 | to_pandas 0.003 s |
| table_out | 100,000 | yes | 0.047 | 157 | to_pandas 0.024 s |
| table_out | 1,000,000 | yes | 0.753 | 846 | to_pandas 0.232 s |
| list_in | 1,000,000 | yes | 0.028 | 119 |  |
| list_in | 10,000,000 | yes | 0.427 | 1163 |  |
| list_out | 1,000,000 | yes | 0.016 | 131 |  |
| list_out | 10,000,000 | yes | 0.160 | 1092 |  |
| dna_in | 1,000,000 | yes | 0.002 | 28 |  |
| dna_in | 10,000,000 | yes | 0.015 | 45 |  |
| dna_in | 100,000,000 | yes | 0.138 | 406 |  |
| dna_out | 1,000,000 | yes | 0.001 | 28 |  |
| dna_out | 10,000,000 | yes | 0.005 | 45 |  |
| dna_out | 100,000,000 | yes | 0.055 | 372 |  |
| calls | 100,000 | yes | 0.209 | 26 | 2.1 µs per call |
| leak | 100,000 | yes | 6.846 | 223 | RSS over 50 rounds: 144.5 → 190.9 → 190.1 MB |

**r** (baseline 93 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.001 | 93 |  |
| table_in | 100,000 | yes | 0.016 | 104 |  |
| table_in | 1,000,000 | yes | 0.152 | 679 |  |
| table_out | 10,000 | yes | 0.003 | 100 |  |
| table_out | 100,000 | yes | 0.032 | 166 |  |
| table_out | 1,000,000 | yes | 0.515 | 633 |  |
| list_in | 1,000,000 | yes | 0.009 | 121 |  |
| list_in | 10,000,000 | yes | 0.109 | 692 |  |
| list_out | 1,000,000 | yes | 0.007 | 203 |  |
| list_out | 10,000,000 | yes | 0.095 | 1159 |  |
| dna_in | 1,000,000 | yes | 0.001 | 87 |  |
| dna_in | 10,000,000 | yes | 0.012 | 109 |  |
| dna_in | 100,000,000 | yes | 0.104 | 384 |  |
| dna_out | 1,000,000 | yes | 0.001 | 95 |  |
| dna_out | 10,000,000 | yes | 0.012 | 118 |  |
| dna_out | 100,000,000 | yes | 0.136 | 289 |  |
| calls | 100,000 | yes | 1.500 | 110 | 15.0 µs per call |
| leak | 100,000 | yes | 75.272 | 266 | RSS over 50 rounds: 159.2 → 161.4 → 145.1 MB |

**javascript** (baseline 93 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.114 | 198 |  |
| table_in | 100,000 | yes | 1.832 | 331 |  |
| table_in | 1,000,000 | **no** |  | 1600 | over the 1600 MB cap |
| table_out | 10,000 | yes | 0.014 | 192 | to_rows 0.014 s |
| table_out | 100,000 | yes | 0.062 | 202 | to_rows 0.056 s |
| table_out | 1,000,000 | yes | 0.554 | 889 | to_rows 0.681 s |
| list_in | 1,000,000 | yes | 0.125 | 158 |  |
| list_in | 10,000,000 | yes | 1.154 | 878 |  |
| list_out | 1,000,000 | yes | 0.055 | 210 |  |
| list_out | 10,000,000 | yes | 0.730 | 1255 |  |
| dna_in | 1,000,000 | yes | 0.002 | 154 |  |
| dna_in | 10,000,000 | yes | 0.002 | 189 |  |
| dna_in | 100,000,000 | yes | 0.007 | 535 |  |
| dna_out | 1,000,000 | yes | 0.001 | 176 |  |
| dna_out | 10,000,000 | yes | 0.004 | 200 |  |
| dna_out | 100,000,000 | yes | 0.031 | 371 |  |
| calls | 100,000 | yes | 0.143 | 164 | 1.4 µs per call; method 2.4 µs |
| leak | 100,000 | yes | 2.592 | 352 | RSS over 50 rounds: 299 → 329.7 → 329.3 MB |

**dotnet** (baseline 27 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.053 | 42 | wire 0.008 s |
| table_in | 100,000 | yes | 0.194 | 147 | wire 0.066 s |
| table_in | 1,000,000 | **no** |  | 1626 | over the 1600 MB cap |
| table_out | 10,000 | yes | 0.019 | 42 | convert 0.017 s |
| table_out | 100,000 | yes | 0.196 | 167 | convert 0.170 s |
| table_out | 1,000,000 | yes | 1.318 | 1160 | convert 1.118 s |
| list_in | 1,000,000 | yes | 0.289 | 167 | element type in BioLang: Int; wire 0.172 s |
| list_in | 10,000,000 | **no** |  | 1714 | over the 1600 MB cap |
| list_out | 1,000,000 | yes | 0.164 | 207 | convert 0.262 s |
| list_out | 10,000,000 | **no** |  | 1721 | over the 1600 MB cap |
| dna_in | 1,000,000 | yes | 0.287 | 37 |  |
| dna_in | 10,000,000 | yes | 0.072 | 105 |  |
| dna_in | 100,000,000 | yes | 0.379 | 1232 |  |
| dna_out | 1,000,000 | yes | 0.004 | 27 |  |
| dna_out | 10,000,000 | yes | 0.025 | 95 |  |
| dna_out | 100,000,000 | yes | 0.243 | 697 |  |
| calls | 100,000 | yes | 1.013 | 48 | 10.1 µs per call |
| leak | 100,000 | yes | 10.389 | 361 | RSS over 50 rounds: 181.9 → 242.1 → 253.7 MB |

**go** (baseline 6 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.021 | 7 |  |
| table_in | 100,000 | yes | 0.200 | 144 |  |
| table_in | 1,000,000 | **no** |  | 1661 | over the 1600 MB cap |
| table_out | 10,000 | yes | 0.034 | 22 |  |
| table_out | 100,000 | yes | 0.353 | 100 |  |
| table_out | 1,000,000 | yes | 4.555 | 1192 |  |
| list_in | 1,000,000 | yes | 0.698 | 190 | element type in BioLang: Float |
| list_in | 10,000,000 | **no** |  | 1693 | over the 1600 MB cap |
| list_out | 1,000,000 | yes | 0.495 | 173 |  |
| list_out | 10,000,000 | **no** |  | 1765 | over the 1600 MB cap |
| dna_in | 1,000,000 | yes | 0.007 | 7 |  |
| dna_in | 10,000,000 | yes | 0.049 | 97 |  |
| dna_in | 100,000,000 | yes | 0.294 | 937 |  |
| dna_out | 1,000,000 | yes | 0.005 | 7 |  |
| dna_out | 10,000,000 | yes | 0.043 | 62 |  |
| dna_out | 100,000,000 | yes | 0.399 | 525 |  |
| calls | 100,000 | yes | 0.468 | 19 | 4.7 µs per call |
| leak | 100,000 | yes | 23.777 | 292 | RSS over 50 rounds: 133.9 → 182.2 → 248 MB |

**dart** (baseline 270 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.039 | 273 |  |
| table_in | 100,000 | yes | 0.169 | 444 |  |
| table_in | 1,000,000 | **no** |  | 1633 | over the 1600 MB cap |
| table_out | 10,000 | yes | 0.030 | 284 |  |
| table_out | 100,000 | yes | 0.163 | 377 |  |
| table_out | 1,000,000 | yes | 1.845 | 1429 |  |
| list_in | 1,000,000 | yes | 0.281 | 418 | element type in BioLang: Float |
| list_in | 10,000,000 | **no** |  | 1727 | over the 1600 MB cap |
| list_out | 1,000,000 | yes | 0.151 | 378 |  |
| list_out | 10,000,000 | **no** |  | 1757 | over the 1600 MB cap |
| dna_in | 1,000,000 | yes | 0.023 | 287 |  |
| dna_in | 10,000,000 | yes | 0.060 | 306 |  |
| dna_in | 100,000,000 | yes | 0.479 | 1187 |  |
| dna_out | 1,000,000 | yes | 0.006 | 269 |  |
| dna_out | 10,000,000 | yes | 0.036 | 296 |  |
| dna_out | 100,000,000 | yes | 0.338 | 538 |  |
| calls | 100,000 | yes | 0.515 | 268 | 5.1 µs per call |
| leak | 100,000 | yes | 13.415 | 514 | RSS over 50 rounds: 350.4 → 349.1 → 359.5 MB |

**c** (baseline 4 MB, cap 1600 MB)

| test | size | ok | seconds | peak MB | note |
|---|---:|---|---:|---:|---|
| table_in | 10,000 | yes | 0.011 | 7 |  |
| table_in | 100,000 | yes | 0.106 | 63 |  |
| table_in | 1,000,000 | yes | 1.061 | 1176 |  |
| table_out | 10,000 | yes | 0.019 | 5 | scan 0.000 s |
| table_out | 100,000 | yes | 0.141 | 112 | scan 0.003 s |
| table_out | 1,000,000 | yes | 1.311 | 1152 | scan 0.020 s |
| list_in | 1,000,000 | yes | 0.063 | 125 | element type in BioLang: Float |
| list_in | 10,000,000 | yes | 0.831 | 1580 | element type in BioLang: Float |
| list_out | 1,000,000 | yes | 0.070 | 135 |  |
| list_out | 10,000,000 | **no** |  | 1634 | over the 1600 MB cap |
| dna_in | 1,000,000 | yes | 0.002 | 4 |  |
| dna_in | 10,000,000 | yes | 0.017 | 4 |  |
| dna_in | 100,000,000 | yes | 0.160 | 486 |  |
| dna_out | 1,000,000 | yes | 0.002 | 4 |  |
| dna_out | 10,000,000 | yes | 0.018 | 4 |  |
| dna_out | 100,000,000 | yes | 0.175 | 201 |  |
| calls | 100,000 | yes | 0.239 | 9 | 2.4 µs per call |
| leak | 100,000 | yes | 7.669 | 181 | RSS over 50 rounds: 63.7 → 84.7 → 88.3 MB |

## 3. Every builtin through each SDK

1265 builtins: 121 run their metadata example, the rest a probe call with arguments picked from the parameter names; 143 are skipped (network, external tools, terminal). `bl run` reference: error 635, ok 487, skip 143. 2 cases print something different on each `bl run` (random numbers, clocks) and are not compared.

| SDK | ran | same as bl run | different | of which: SDK error where bl ok | bl error where SDK ok | different value/text | different output | timeout | crash/hang | value did not convert back | same but for the last float digits |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| python | 1122 | 1117 | 3 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 6 |
| r | 1122 | 1117 | 3 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 16 |
| javascript | 1022 | 987 | 35 | 8 | 0 | 27 | 0 | 0 | 0 | 0 | 21 |
| dotnet | 1122 | 1117 | 3 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 6 |
| go | 1122 | 1117 | 3 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 6 |
| dart | 1122 | 1117 | 3 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 6 |
| c | 1122 | 1117 | 3 | 0 | 0 | 3 | 0 | 0 | 0 | 0 | 6 |

<details><summary>python: 3 differences from bl run</summary>

| builtin | difference |
|---|---|
| `assert` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'assert'` vs bl `ParseError: expected expression, found 'assert'` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `where` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'where'` vs bl `ParseError: expected expression, found 'where'` |

</details>

<details><summary>r: 3 differences from bl run</summary>

| builtin | difference |
|---|---|
| `assert` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'assert'` vs bl `ParseError: expected expression, found 'assert'` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `where` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'where'` vs bl `ParseError: expected expression, found 'where'` |

</details>

<details><summary>javascript: 35 differences from bl run</summary>

| builtin | difference |
|---|---|
| `await_all` (probe) | SDK : unreachable — bl run gave `[12.1, 12.4, 13.0, 29.0, 14.2, 15.5, 11.8, 13.3]` |
| `bam` (probe) | error differs: SDK `: bam expects a string path argument` vs bl `TypeError: bam() requires Str, got List` |
| `bed` (probe) | error differs: SDK `: bed expects a string path argument` vs bl `TypeError: bed() requires Str, got List` |
| `cwd` (probe) | SDK : cwd(): operation not supported on this platform — bl run gave `C:\work\bio\biolang-samples\out\stress\sandbox-bl` |
| `excel_sheets` (probe) | error differs: SDK `: excel_sheets(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe` vs bl `TypeError: read_excel(): this is not a spreadsheet calamine can read (.xlsx, .xlsm, .xlsb, .xls or .ods): Cannot detect file format` |
| `fasta` (probe) | error differs: SDK `: fasta expects a string path argument` vs bl `TypeError: fasta() requires Str, got List` |
| `fastq` (probe) | error differs: SDK `: fastq expects a string path argument` vs bl `TypeError: fastq() requires Str, got List` |
| `fit_ic50` (probe) | str: SDK `{bottom: 622.4548705235358, ic50: 508.7698023121967, r2: 0.9999999829559602, slope: 1.0596433972430979, top: 0.485785480` vs bl `{bottom: 622.4548705229547, ic50: 508.76980231162054, r2: 0.9999999829559602, slope: 1.059643397243188, top: 0.485785480` |
| `gen_str` (probe) | str: SDK `etixmbqfuj` vs bl `yncrgvkzod` |
| `gff` (probe) | error differs: SDK `: gff expects a string path argument` vs bl `TypeError: gff() requires Str, got List` |
| `mzml_chromatograms` (probe) | error differs: SDK `: mzml_chromatograms(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript` vs bl `TypeError: mzml_chromatograms(): not an mzML file` |
| `pzfx_tables` (probe) | error differs: SDK `: pzfx_tables(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_` vs bl `IOError: not a readable Prism .pzfx file: unknown token at 1:1` |
| `read_10x_h5` (example) | error differs: SDK `: read_10x_h5(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\filter` vs bl `IOError: read_10x_h5(): cannot read 'filtered_feature_bc_matrix.h5': The system cannot find the file specified. (os error 2)` |
| `read_bam` (probe) | error differs: SDK `: read_bam expects a string path argument` vs bl `TypeError: read_bam() requires Str, got List` |
| `read_dta` (probe) | error differs: SDK `: read_dta(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_mis` vs bl `IOError: read_dta(): unrecognized Stata .dta header (supported versions: 114, 115, 117, 118, 119)` |
| `read_excel` (probe) | error differs: SDK `: read_excel(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_m` vs bl `TypeError: read_excel(): this is not a spreadsheet calamine can read (.xlsx, .xlsm, .xlsb, .xls or .ods): Cannot detect file format` |
| `read_gff` (probe) | SDK : read_gff: ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_missing.txt' — bl run gave `Table: 0 rows x 9 cols  seqid \| source \| type  \| start \| end   \| score \| s` |
| `read_h5ad` (example) | error differs: SDK `: read_h5ad(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\pbmc3k.h` vs bl `IOError: read_h5ad(): cannot read 'pbmc3k.h5ad': The system cannot find the file specified. (os error 2)` |
| `read_mzml` (probe) | error differs: SDK `: read_mzml(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_mi` vs bl `TypeError: read_mzml(): not an mzML file` |
| `read_pzfx` (probe) | error differs: SDK `: read_pzfx(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_mi` vs bl `IOError: not a readable Prism .pzfx file: unknown token at 1:1` |
| `read_sam` (probe) | error differs: SDK `: read_sam expects a string path argument` vs bl `TypeError: read_sam() requires Str, got List` |
| `read_sas` (probe) | error differs: SDK `: read_sas(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_mis` vs bl `TypeError: read_sas(): not a SAS dataset (.sas7bdat)` |
| `read_sav` (probe) | error differs: SDK `: read_sav(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_mis` vs bl `IOError: read_sav(): file too short to be a valid SPSS .sav file (< 176 bytes)` |
| `read_text` (probe) | SDK : read_text: ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_missing.txt' — bl run gave `Hello, World` |
| `read_tsv` (probe) | SDK : csv: cannot open 'probe_missing.txt': operation not supported on this platform — bl run gave `Table: 0 rows x 1 cols  Hello, World  <nil>         ------------` |
| `read_xpt` (probe) | error differs: SDK `: read_xpt(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_mis` vs bl `TypeError: read_xpt(): the file is too short to be a SAS transport file` |
| `resume_checkpoint` (probe) | str: SDK `nil` vs bl `2.5` |
| `sam` (probe) | error differs: SDK `: sam expects a string path argument` vs bl `TypeError: sam() requires Str, got List` |
| `sample` (probe) | str: SDK `[12.1, 13.3, 11.8]` vs bl `[12.1, 11.8, 13.0]` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `tsv` (probe) | SDK : csv: cannot open 'probe_missing.txt': operation not supported on this platform — bl run gave `Table: 0 rows x 1 cols  2.5    <nil>  -----` |
| `vcf` (probe) | error differs: SDK `: vcf expects a string path argument` vs bl `TypeError: vcf() requires Str, got List` |
| `write_csv` (probe) | SDK : write_csv: cannot create 'probe_missing.txt': operation not supported on this platform — bl run gave `{cols: 3, output: probe_missing.txt, rows: 3}` |
| `write_tsv` (probe) | SDK : write_csv: cannot create 'probe_missing.txt': operation not supported on this platform — bl run gave `{cols: 3, output: probe_missing.txt, rows: 3}` |
| `xpt_members` (probe) | error differs: SDK `: xpt_members(): ENOENT: no such file or directory, open 'C:\work\bio\biolang-samples\out\stress\sandbox-javascript\probe_` vs bl `TypeError: read_xpt(): not a SAS transport file (no library header)` |

</details>

<details><summary>dotnet: 3 differences from bl run</summary>

| builtin | difference |
|---|---|
| `assert` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'assert'` vs bl `ParseError: expected expression, found 'assert'` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `where` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'where'` vs bl `ParseError: expected expression, found 'where'` |

</details>

<details><summary>go: 3 differences from bl run</summary>

| builtin | difference |
|---|---|
| `assert` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'assert'` vs bl `ParseError: expected expression, found 'assert'` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `where` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'where'` vs bl `ParseError: expected expression, found 'where'` |

</details>

<details><summary>dart: 3 differences from bl run</summary>

| builtin | difference |
|---|---|
| `assert` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'assert'` vs bl `ParseError: expected expression, found 'assert'` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `where` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'where'` vs bl `ParseError: expected expression, found 'where'` |

</details>

<details><summary>c: 3 differences from bl run</summary>

| builtin | difference |
|---|---|
| `assert` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'assert'` vs bl `ParseError: expected expression, found 'assert'` |
| `stats_report` (example) | str: SDK `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` vs bl `{automatic_changes: false, centre_scale_guidance: Table: 4 rows x 8 cols  automatic_choice \| centre \| column   \| heur` |
| `where` (probe) | error differs: SDK `ExpectedExpression: ParseError: expected expression, found 'where'` vs bl `ParseError: expected expression, found 'where'` |

</details>

## 4. Sessions: concurrency and lifecycle

| check | python | r | javascript | dotnet | go | dart | c |
|---|---|---|---|---|---|---|---|
| two_sessions | ok: a=1 b=2 | ok: a=1 b=2 | ok: a=1 b=2 | ok: a=1 b=2 | ok: a=1 b=2 | ok: a=1 b=2 | ok: a=1 b=2 (session ids 1, 2; interface version 1) |
| one_session_two_threads | ok: sums={'a': 300, 'b': 300} errors=[] | ok: not applicable: R is single-threaded | ok: not applicable: a session lives on one JavaScript thread (use one per Worker) | ok: sums={a: 300, b: 300} errors=[] | ok: sums=map[a:300 b:300] errors=[] | ok: sums={b: 300, a: 300} errors=[] (two concurrent loops of evalAsync, 600 isolates) | ok: sums={a: 300, b: 300} |
| close_twice | ok: second close did nothing | ok: second close did nothing | ok: second dispose did nothing | ok: second Dispose did nothing | ok: first close=<nil> second close=<nil> | ok: second close did nothing | ok: first close returned 0, second -1 |
| use_after_close | ok: BioLangError: the session is closed | ok: SessionError: the session is closed | ok: Error: This BioLang session has been disposed | ok: eval: ObjectDisposedException: Cannot access a disposed object.; get: ObjectDisposedException: Cannot access a disposed object.; interrupt:  | ok: eval: SessionError: the session is closed; get: SessionError: the session is closed; set: SessionError: the session is closed; interrupt: no | ok: eval: SessionError: the session is closed; get: SessionError: the session is closed; interrupt: SessionError: the session is closed; evalAsy | ok: eval: SessionError: there is no open session 5; get: SessionError: there is no open session 5; set: SessionError: there is no open session 5 |
| interrupt_loop | ok: result=Interrupted stop_latency=0.000s usable_after=2 | ok: result=Interrupted stopped after 0.552s (limit 0.5s) usable_after=2 | **no**: not available: the WebAssembly session has no interrupt; a runaway eval blocks the thread until the process or Worker is terminated | ok: result=Interrupted stop_latency=0.000s usable_after=2 | ok: result=Interrupted stop_latency=0.000s usable_after=2 | ok: result=Interrupted stop_latency=0.001s usable_after=2 (evalAsync + interrupt) | ok: result=Interrupted stop_latency=0.016s usable_after=2 (interrupt returned 0) |
| interrupt_builtin | ok: result=Interrupted stop_latency=0.049s | ok: result=Interrupted stopped after 0.585s (limit 0.5s) usable_after=2 |  | ok: result=Interrupted stop_latency=0.034s | ok: result=Interrupted stop_latency=0.033s | ok: result=Interrupted stop_latency=0.032s | ok: result=Interrupted stop_latency=0.045s |
| deep_recursion | ok: RecursionLimit: RecursionLimit: maximum recursion depth (600) exceeded - a function is probably calling itself without a base case | ok: RecursionLimit: RecursionLimit: maximum recursion depth (600) exceeded - a function is probably calling itself without a base case | ok: memory access out of bounds | ok: RecursionLimit: RecursionLimit: maximum recursion depth (600) exceeded - a function is probably calling itself without a base case | ok: RecursionLimit: maximum recursion depth (600) exceeded - a function is probably calling itself without a base case | ok: RecursionLimit: maximum recursion depth (600) exceeded - a function is probably calling itself without a base case | ok: RecursionLimit: maximum recursion depth (600) exceeded - a function is probably calling itself without a base case |
| many_sessions | ok: rss before=24.0 MB after 500 open/close=24.3 MB | ok: rss before=73.2 MB after 500 open/close=77.6 MB | ok: rss before=77.1 MB after 500 create/dispose=109.6 MB | ok: rss before=32.7 MB after 500 open/close=37.3 MB | ok: rss before=16.4 MB after 500 open/close=19 MB | ok: rss before=218.8 MB after 500 open/close=220.7 MB | ok: rss before=9.9 MB after 500 open/close=11.0 MB; open failures=0 |
| sessions_not_closed | ok: rss before=24.3 MB after 200 unclosed sessions=25.7 MB | ok: rss before=76.3 MB after 200 unclosed sessions + gc()=255.5 MB | ok: rss before=109.7 MB after 200 undisposed sessions=437 MB (no finalizer frees the WebAssembly side) | ok: rss before=37.3 MB with 200 unclosed sessions=382.4 MB after GC and finalizers=40.2 MB | ok: rss before=19 MB after 200 unclosed sessions=402.1 MB (the Go SDK has no finalizer: an unclosed session is never closed) | ok: rss before=220.7 MB after 200 unclosed sessions=565.2 MB (the Dart SDK has no finalizer: an unclosed session is never closed) | ok: rss before=11.0 MB after 200 unclosed sessions=356.8 MB after closing them=15.3 MB (C has no collector) |
| handle_after_reset |  |  | ok: stale handle rejected: BioLang handle is stale after reset |  |  |  |  |
| handle_other_session |  |  | ok: rejected: BioLang handle is stale, disposed, or belongs to another session |  |  |  |  |
| new_session_after_deep_recursion |  |  | **no**: a new session fails after the trap: memory access out of bounds |  |  |  |  |
| interrupt_idle |  |  |  | ok: eval after an idle interrupt: 2 | ok: eval after an idle interrupt: value=2 err=<nil> | ok: eval after an idle interrupt: 2 | ok: interrupt returned 0; eval after it: 2 |
| eval_async_cancel |  |  |  | ok: result=Interrupted returned after 0.519s (cancelled at 0.5s) usable_after=2 |  |  |  |
| eval_async_cancelled_before |  |  |  | ok: result=Interrupted: the call was cancelled before it started; the program ran: False |  |  |  |
| eval_async_while_other_call_runs |  |  |  | **no**: long call: finished; waiting EvalAsync: finished |  |  |  |
| close_during_eval |  |  |  | **no**: Dispose returned after 0.000s but the running Eval was still running 10 s later | **no**: Close returned after 0.000s but the running Eval was still running 10 s later | **no**: close returned after 0.000s but the running evalAsync was still running 10 s later | **no**: bl_session_close returned 0 after 0.015s, but the running bl_eval was still running 10 s later (bl_session_interrupt on the closed id return |
| evalcontext_timeout |  |  |  |  | ok: result=Interrupted returned after 0.500s (timeout 0.5s) usable_after=2 |  |  |
| evalcontext_cancelled_before |  |  |  |  | ok: value=<nil> result=Interrupted; the program ran: false |  |  |
| evalcontext_while_other_call_runs |  |  |  |  | ok: long call: finished; waiting EvalContext: Interrupted |  |  |
| session_inside_isolate |  |  |  |  |  | ok: Isolate.run(() => session.eval(...)) gave 42 |  |
| evalasync_interrupt |  |  |  |  |  | ok: result=Interrupted after 0.514s (Timer at 0.5s); timer ticks meanwhile=36; usable_after=2 |  |
| sync_eval_blocks_isolate |  |  |  |  |  | ok: a 50 ms Timer fired during a 0.107 s eval: false |  |
| interrupt_from_thread |  |  |  |  |  |  | ok: bl_eval returned Interrupted after 0.505s (interrupt at 0.5s returned 0); usable_after=2 |
| invented_session |  |  |  |  |  |  | ok: eval: SessionError: there is no open session 987654321; get: SessionError: there is no open session 987654321; set: SessionError: there is n |
| null_and_bad_arguments |  |  |  |  |  |  | ok: eval(NULL): ArgumentError: the source is a null pointer; call(NULL, NULL): ArgumentError: the name is a null pointer; call(abs, NULL): Argum |
| output_callback |  |  |  |  |  |  | ok: set_output returned 0; callback got "one\ntwo" in 2 calls, on another thread; result output while set: ""; after unset: back  |

open Core
module C = Snapshot_columnar_codec
module Header = C.Header

(* [Error Invalid_argument] if any row's schema hash differs from [h]. *)
let _check_all_hashes_equal h (rest : Snapshot.t list) =
  match
    List.find rest ~f:(fun s -> not (String.equal s.schema.schema_hash h))
  with
  | None -> Ok ()
  | Some bad ->
      Status.error_invalid_argument
        (Printf.sprintf
           "Snapshot_columnar.write: mixed schema hashes (%s vs %s)" h
           bad.schema.schema_hash)

(* [Error Invalid_argument] if any row's symbol differs from [sym]. *)
let _check_all_symbols_equal sym (rest : Snapshot.t list) =
  match List.find rest ~f:(fun s -> not (String.equal s.symbol sym)) with
  | None -> Ok ()
  | Some bad ->
      Status.error_invalid_argument
        (Printf.sprintf "Snapshot_columnar.write: mixed symbols (%s vs %s)" sym
           bad.symbol)

let _validate (snapshots : Snapshot.t list) =
  match snapshots with
  | [] -> Ok ()
  | first :: rest ->
      let open Result.Let_syntax in
      let%bind () = _check_all_hashes_equal first.schema.schema_hash rest in
      _check_all_symbols_equal first.symbol rest

let _header_for ~(schema : Snapshot_schema.t) ~symbol ~n_rows : Header.t =
  {
    format_version = C.format_version;
    n_rows;
    n_fields = Snapshot_schema.n_fields schema;
    schema_hash = schema.schema_hash;
    symbol;
  }

let _header_of_rows (sorted : Snapshot.t list) : Header.t =
  let n_rows = List.length sorted in
  match sorted with
  | (first : Snapshot.t) :: _ ->
      _header_for ~schema:first.schema ~symbol:first.symbol ~n_rows
  | [] -> _header_for ~schema:Snapshot_schema.default ~symbol:"" ~n_rows:0

(* Encodes the sorted date column as raw int32-LE bytes. *)
let _dates_to_bytes (sorted : Snapshot.t list) : Bytes.t =
  let n = List.length sorted in
  let b = Stdlib.Bytes.create (n * C.int32_bytes) in
  List.iteri sorted ~f:(fun i (s : Snapshot.t) ->
      let days = Int32.of_int_exn (C.date_to_epoch_days s.date) in
      Stdlib.Bytes.set_int32_le b (i * C.int32_bytes) days);
  b

(* Encodes column [c] (one float64-LE block) across all rows. *)
let _column_to_bytes (rows : Snapshot.t array) ~col : Bytes.t =
  let n = Array.length rows in
  let b = Stdlib.Bytes.create (n * C.float64_bytes) in
  Array.iteri rows ~f:(fun i (s : Snapshot.t) ->
      let bits = Int64.bits_of_float s.values.(col) in
      Stdlib.Bytes.set_int64_le b (i * C.float64_bytes) bits);
  b

let _write_all_columns oc (rows : Snapshot.t array) ~n_fields =
  for col = 0 to n_fields - 1 do
    Out_channel.output_bytes oc (_column_to_bytes rows ~col)
  done

let _flush_file oc (sorted : Snapshot.t list) (header : Header.t) =
  let header_bytes = Header.to_bytes header in
  let len_prefix = Stdlib.Bytes.create C.int32_bytes in
  Stdlib.Bytes.set_int32_le len_prefix 0
    (Int32.of_int_exn (Bytes.length header_bytes));
  Out_channel.output_string oc C.magic;
  Out_channel.output_bytes oc len_prefix;
  Out_channel.output_bytes oc header_bytes;
  Out_channel.output_bytes oc (_dates_to_bytes sorted);
  _write_all_columns oc (Array.of_list sorted) ~n_fields:header.n_fields

let _try_write ~path sorted header =
  try
    Out_channel.with_file path ~f:(fun oc -> _flush_file oc sorted header);
    Ok ()
  with Sys_error msg | Failure msg ->
    Status.error_internal (Printf.sprintf "Snapshot_columnar.write: %s" msg)

let _by_date (a : Snapshot.t) (b : Snapshot.t) = Date.compare a.date b.date

let write ~path snapshots =
  match _validate snapshots with
  | Error _ as e -> e
  | Ok () ->
      let sorted = List.sort snapshots ~compare:_by_date in
      _try_write ~path sorted (_header_of_rows sorted)

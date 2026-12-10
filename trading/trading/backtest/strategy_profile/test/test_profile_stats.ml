(** Unit tests for [Strategy_profile.Profile_stats] on hand-computable synthetic
    series. *)

open OUnit2
open Core
open Matchers
module S = Strategy_profile.Profile_stats

let _d = Date.of_string

let test_moments _ =
  assert_that (S.mean [ 1.0; 2.0; 6.0 ]) (is_some_and (float_equal 3.0));
  assert_that (S.mean []) is_none;
  (* Deviations -2, -1, 3: ss = 14, n - 1 = 2. *)
  assert_that
    (S.sample_sd [ 1.0; 2.0; 6.0 ])
    (is_some_and (float_equal (Float.sqrt 7.0)));
  assert_that (S.sample_sd [ 1.0 ]) is_none;
  assert_that (S.median [ 4.0; 1.0; 3.0; 2.0 ]) (is_some_and (float_equal 2.5))

let test_skewness_sign _ =
  (* Symmetric sample has zero skew; one big right outlier is positive. *)
  assert_that (S.skewness [ -1.0; 0.0; 1.0 ]) (is_some_and (float_equal 0.0));
  assert_that
    (S.skewness [ 0.0; 0.0; 0.0; 10.0 ])
    (is_some_and (gt (module Float_ord) 0.0));
  assert_that (S.skewness [ 2.0; 2.0; 2.0 ]) is_none

(* y = 1 + 2x + 3x^2 exactly: the fit recovers g = 3. *)
let test_quadratic_gamma_exact _ =
  let pairs =
    List.map [ -2.0; -1.0; 0.0; 1.0; 2.0; 3.0 ] ~f:(fun x ->
        (1.0 +. (2.0 *. x) +. (3.0 *. x *. x), x))
  in
  assert_that (S.quadratic_gamma pairs)
    (is_some_and (float_equal ~epsilon:1e-9 3.0));
  assert_that (S.quadratic_gamma (List.take pairs 4)) is_none

(* Ten pairs, two per quintile. Strategy returns 5 in the outer buckets and 1
   in the middle three: (5 + 5) / (1 + 1 + 1). *)
let test_bucket_asymmetry _ =
  let pairs =
    List.init 10 ~f:(fun i ->
        let bucket = i / 2 in
        let y = if bucket = 0 || bucket = 4 then 5.0 else 1.0 in
        (y, Float.of_int i))
  in
  assert_that (S.bucket_asymmetry pairs)
    (is_some_and (float_equal (10.0 /. 3.0)))

let test_beta_and_capture _ =
  (* y = 2x: beta 2, both captures 2. *)
  let pairs = [ (2.0, 1.0); (-4.0, -2.0); (6.0, 3.0); (-2.0, -1.0) ] in
  assert_that (S.beta pairs) (is_some_and (float_equal 2.0));
  assert_that (S.capture ~up:true pairs) (is_some_and (float_equal 2.0));
  assert_that (S.capture ~up:false pairs) (is_some_and (float_equal 2.0));
  assert_that (S.capture ~up:false [ (1.0, 1.0) ]) is_none

let test_week_key _ =
  (* 2024-01-01 is a Monday; that week's Friday is 2024-01-05. *)
  assert_that (S.week_key (_d "2024-01-01")) (equal_to (_d "2024-01-05"));
  assert_that (S.week_key (_d "2024-01-05")) (equal_to (_d "2024-01-05"));
  assert_that (S.week_key (_d "2024-01-06")) (equal_to (_d "2024-01-05"));
  assert_that (S.week_key (_d "2024-01-07")) (equal_to (_d "2024-01-12"))

let test_weekly_closes_last_of_week _ =
  let daily =
    [
      (_d "2024-01-02", 10.0);
      (_d "2024-01-04", 11.0);
      (* Thursday close stands in for a Friday holiday. *)
      (_d "2024-01-08", 12.0);
      (_d "2024-01-12", 13.0);
    ]
  in
  assert_that (S.weekly_closes daily)
    (elements_are
       [
         pair (equal_to (_d "2024-01-05")) (float_equal 11.0);
         pair (equal_to (_d "2024-01-12")) (float_equal 13.0);
       ])

let test_paired_weekly_returns _ =
  let strategy =
    [
      (_d "2024-01-05", 100.0); (_d "2024-01-12", 110.0); (_d "2024-01-19", 99.0);
    ]
  in
  (* Index misses the middle week: one pair spanning two weeks. *)
  let index = [ (_d "2024-01-05", 50.0); (_d "2024-01-19", 55.0) ] in
  assert_that
    (S.paired_weekly_returns ~strategy ~index)
    (elements_are
       [
         all_of
           [
             field (fun (k, _, _) -> k) (equal_to (_d "2024-01-19"));
             field (fun (_, s, _) -> s) (float_equal ~epsilon:1e-9 (-1.0));
             field (fun (_, _, i) -> i) (float_equal ~epsilon:1e-9 10.0);
           ];
       ])

let test_value_on_or_before _ =
  let series = [ (_d "2024-01-02", 1.0); (_d "2024-01-04", 2.0) ] in
  assert_that
    (S.value_on_or_before series (_d "2024-01-03"))
    (is_some_and (float_equal 1.0));
  assert_that
    (S.value_on_or_before series (_d "2024-01-09"))
    (is_some_and (float_equal 2.0));
  assert_that (S.value_on_or_before series (_d "2024-01-01")) is_none

let suite =
  "profile_stats"
  >::: [
         "moments" >:: test_moments;
         "skewness sign" >:: test_skewness_sign;
         "quadratic gamma exact" >:: test_quadratic_gamma_exact;
         "bucket asymmetry" >:: test_bucket_asymmetry;
         "beta and capture" >:: test_beta_and_capture;
         "week key" >:: test_week_key;
         "weekly closes last of week" >:: test_weekly_closes_last_of_week;
         "paired weekly returns" >:: test_paired_weekly_returns;
         "value on or before" >:: test_value_on_or_before;
       ]

let () = run_test_tt_main suite

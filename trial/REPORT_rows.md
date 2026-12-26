Status: in progress

# Report for the contract rows

## Wrong in the plan, or not as expected

1. **The two-form wrapper moves every line of a generated header down by one.** The prototype puts `#ifndef CEEDLING_PARTIALS_SECOND_FORM` on line 1. An error inside a generated header then reports a new line number. PART-032 records `ceedling_partial_lock_impl.h:6:15` on master and the prototype reports `7:15`. The plan's "compiled exactly as today" does not hold for line numbers. A `#line 1` straight after that `#ifndef` should put them back. PART-032 will show whether it did.
2. **A build where both forms fail does not record as master does** on the prototype (PART-029, PART-032, PART-034 build 1).
   - A second `Compiling …` line appears. The plan logs it at OBNOXIOUS, so the finished code should not show it.
   - `entered > dependencies` gains `src/log.h`. The `.d` file left behind is the second attempt's. The lead may keep that or not. If kept, these three rows need their recordings updated.
3. **PART-034, build 1, on the prototype** compiles `test_log.c` twice and reports master's message, `variable 'l' has initializer but incomplete type`. It does not get as far as the test. Builds 2 and 3 match master. No `divergences` note is called for, since those cover resolved entries only.
4. **`m_b1_option_dot` does not clash at link on master.** It fails with `unknown type name 'sensor_t'`. PART-023 starts from `w_same_named_real_header` (`partial`), which does clash.

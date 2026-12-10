
#!/bin/bash

set -uo pipefail

echo "=========================================="
echo "       AXI4-LITE REGRESSION SUITE"
echo "=========================================="

# Create a unique directory for this regression run
mkdir -p logs

run_dir="logs/regression_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$run_dir"

# Save all terminal output to a consolidated log
exec > >(tee "$run_dir/regression.log") 2>&1

echo "[INFO] Regression logs: $run_dir"

# Initialize summary report
{
    echo "AXI4-LITE REGRESSION SUMMARY"
    echo "Date: $(date)"
    echo "=========================================="
    echo ""
} > "$run_dir/summary.txt"

# ==========================================
# PART 1: COMPILE CLASS-BASED TESTBENCH
# ==========================================

echo ""
echo "=========================================="
echo " COMPILING CLASS-BASED TESTBENCH"
echo "=========================================="

if verilator --binary --timing -Wall \
    --top-module tb_axi_driver \
    -f filelists/class_tb.f \
    > "$run_dir/compile.log" 2>&1; then

    cat "$run_dir/compile.log"
    echo "[PASS] Verilator compilation successful"

else
    cat "$run_dir/compile.log"
    echo "[FAIL] Verilator compilation failed"
    echo "Compilation: FAIL" >> "$run_dir/summary.txt"
    exit 1
fi

# ==========================================
# PART 2: RUN CLASS-BASED TESTS
# ==========================================

tests=(
    WRITE
    READ
    SEQUENCE
    RANDOM
    STROBE
    BACKPRESSURE
    RESET
    RANDOM_BACKPRESSURE
    BOUNDARY
    RANDOM_STROBE
    CONCURRENT
    CONCURRENT_RESET
    CHANNEL_ORDER
    WRITE_STRESS
    RANDOM_STRESS
    BACKPRESSURE_STRESS
    RESET_STRESS
    RANDOM_STROBE_STRESS
    CONCURRENT_STRESS
)

pass_count=0
fail_count=0

for test in "${tests[@]}"; do

    echo ""
    echo "------------------------------------------"
    echo "RUNNING TEST: $test"
    echo "------------------------------------------"

    test_log="$run_dir/${test}.log"
    coverage_file="$run_dir/${test}.coverage.csv"

    if ./obj_dir/Vtb_axi_driver \
        +TEST="$test" \
        +COVERAGE_FILE="$coverage_file" \
        > "$test_log" 2>&1; then

        cat "$test_log"
        echo "[PASS] $test"

        echo "$test : PASS" >> "$run_dir/summary.txt"
        ((pass_count+=1))

    else

        cat "$test_log"
        echo "[FAIL] $test"

        echo "$test : FAIL" >> "$run_dir/summary.txt"
        ((fail_count+=1))

    fi

done

echo ""
echo "=========================================="
echo "       CLASS-BASED REGRESSION"
echo "=========================================="

echo "Total Tests : ${#tests[@]}"
echo "Passed      : $pass_count"
echo "Failed      : $fail_count"

{
    echo ""
    echo "CLASS-BASED REGRESSION"
    echo "Total Tests : ${#tests[@]}"
    echo "Passed      : $pass_count"
    echo "Failed      : $fail_count"
} >> "$run_dir/summary.txt"

# ==========================================
# PART 3: FUNCTIONAL COVERAGE AGGREGATION
# ==========================================

echo ""
echo "=========================================="
echo "       FUNCTIONAL COVERAGE ANALYSIS"
echo "=========================================="

coverage_status=0

if python3 scripts/coverage/aggregate_coverage.py "$run_dir"; then
    echo "[PASS] Coverage aggregation successful"
    echo "Coverage Result: PASS" >> "$run_dir/summary.txt"
else
    echo "[FAIL] Coverage aggregation failed or incomplete"
    echo "Coverage Result: FAIL" >> "$run_dir/summary.txt"
    coverage_status=1
fi

# ==========================================
# PART 4: COMPILE PROTOCOL CHECKER
# ==========================================

echo ""
echo "=========================================="
echo "       PROTOCOL CHECKER COMPILATION"
echo "=========================================="

protocol_pass_count=0
protocol_fail_count=0
protocol_run_count=0
protocol_compile_status=0

if iverilog -g2012 \
    -s tb_protocol_checker \
    -o "$run_dir/tb_protocol_checker.vvp" \
    -f filelists/protocol_checker.f \
    > "$run_dir/protocol_compile.log" 2>&1; then

    cat "$run_dir/protocol_compile.log"
    echo "[PASS] Protocol checker compilation successful"

else

    cat "$run_dir/protocol_compile.log"
    echo "[FAIL] Protocol checker compilation failed"
    protocol_compile_status=1

fi

# ==========================================
# PART 5: RUN 20 NEGATIVE PROTOCOL TESTS
# ==========================================

if [ "$protocol_compile_status" -eq 0 ]; then

    echo ""
    echo "=========================================="
    echo "       NEGATIVE PROTOCOL TESTS"
    echo "=========================================="

    for test in {1..20}; do

        echo ""
        echo "------------------------------------------"
        echo "PROTOCOL NEGATIVE TEST: $test"
        echo "------------------------------------------"

        test_log="$run_dir/PROTOCOL_NEGATIVE_${test}.log"

        if vvp "$run_dir/tb_protocol_checker.vvp" \
            +TEST="$test" > "$test_log" 2>&1; then

            # Negative tests must terminate with an error.
            echo "[FAIL] Test $test: Expected protocol error was not detected"
            cat "$test_log"
            echo "PROTOCOL_NEGATIVE_$test : FAIL" >> "$run_dir/summary.txt"
            ((protocol_fail_count+=1))

        else

            # A nonzero exit is expected only if the checker
            # printed its protocol error message.
            if grep -Fq "[PROTOCOL ERROR]" "$test_log"; then

                cat "$test_log"
                echo "[PASS] Protocol negative test $test"

                echo "PROTOCOL_NEGATIVE_$test : PASS" >> "$run_dir/summary.txt"
                ((protocol_pass_count+=1))

            else

                cat "$test_log"
                echo "[FAIL] Test $test: Unexpected simulation failure"

                echo "PROTOCOL_NEGATIVE_$test : FAIL" >> "$run_dir/summary.txt"
                ((protocol_fail_count+=1))

            fi

        fi

        ((protocol_run_count+=1))

    done

    # ==========================================
    # PART 6: RUN 5 POSITIVE PROTOCOL TESTS
    # ==========================================

    echo ""
    echo "=========================================="
    echo "       POSITIVE PROTOCOL TESTS"
    echo "=========================================="

    for test in {21..25}; do

        echo ""
        echo "------------------------------------------"
        echo "PROTOCOL POSITIVE TEST: $test"
        echo "------------------------------------------"

        test_log="$run_dir/PROTOCOL_POSITIVE_${test}.log"

        if vvp "$run_dir/tb_protocol_checker.vvp" \
            +TEST="$test" > "$test_log" 2>&1; then

            if grep -Fq "[PASS] Legal backpressure handled without protocol error" "$test_log"; then

                cat "$test_log"
                echo "[PASS] Protocol positive test $test"

                echo "PROTOCOL_POSITIVE_$test : PASS" >> "$run_dir/summary.txt"
                ((protocol_pass_count+=1))

            else

                cat "$test_log"
                echo "[FAIL] Test $test: Expected PASS message missing"

                echo "PROTOCOL_POSITIVE_$test : FAIL" >> "$run_dir/summary.txt"
                ((protocol_fail_count+=1))

            fi

        else

            cat "$test_log"
            echo "[FAIL] Protocol positive test $test"

            echo "PROTOCOL_POSITIVE_$test : FAIL" >> "$run_dir/summary.txt"
            ((protocol_fail_count+=1))

        fi

        ((protocol_run_count+=1))

    done

fi

# ==========================================
# PART 7: PROTOCOL CHECKER SUMMARY
# ==========================================

echo ""
echo "=========================================="
echo "       PROTOCOL CHECKER SUMMARY"
echo "=========================================="

echo "Total Tests : 25"
echo "Executed    : $protocol_run_count"
echo "Passed      : $protocol_pass_count"
echo "Failed      : $protocol_fail_count"

protocol_status=0

if [ "$protocol_compile_status" -ne 0 ] ||
   [ "$protocol_run_count" -ne 25 ] ||
   [ "$protocol_fail_count" -ne 0 ]; then
    protocol_status=1
fi

{
    echo ""
    echo "PROTOCOL CHECKER SUMMARY"
    echo "Total Tests : 25"
    echo "Executed    : $protocol_run_count"
    echo "Passed      : $protocol_pass_count"
    echo "Failed      : $protocol_fail_count"

    if [ "$protocol_status" -eq 0 ]; then
        echo "Protocol Checker Result: PASS"
    else
        echo "Protocol Checker Result: FAIL"
    fi
} >> "$run_dir/summary.txt"

# ==========================================
# PART 8: SVA ASSERTION TESTS
# ==========================================

echo ""
echo "=========================================="
echo "          SVA ASSERTION TESTS"
echo "=========================================="

sva_status=0
sva_pass_count=0
sva_fail_count=0
sva_run_count=0
sva_compile_status=0

mkdir -p "$run_dir/sva_obj"

if verilator --binary --timing --assert -Wall -Wno-BLKSEQ \
    --Mdir "$run_dir/sva_obj" \
    --top-module tb_axi_protocol_sva \
    -f filelists/sva.f \
    > "$run_dir/sva_compile.log" 2>&1; then

    cat "$run_dir/sva_compile.log"
    echo "[PASS] SVA compilation successful"

else

    cat "$run_dir/sva_compile.log"
    echo "[FAIL] SVA compilation failed"
    sva_compile_status=1
    sva_status=1

fi

if [ "$sva_compile_status" -eq 0 ]; then

    sva_executable="$run_dir/sva_obj/Vtb_axi_protocol_sva"

    # ------------------------------------------
    # Positive SVA test
    # ------------------------------------------

    echo ""
    echo "------------------------------------------"
    echo "SVA POSITIVE TEST: POSITIVE"
    echo "------------------------------------------"

    test_log="$run_dir/SVA_POSITIVE.log"

    if "$sva_executable" +TEST=POSITIVE > "$test_log" 2>&1; then

        if grep -Fq "[PASS] All five AXI channels handled legal backpressure" "$test_log"; then

            cat "$test_log"
            echo "[PASS] SVA positive test"

            echo "SVA_POSITIVE : PASS" >> "$run_dir/summary.txt"
            ((sva_pass_count+=1))

        else

            cat "$test_log"
            echo "[FAIL] SVA positive PASS message missing"

            echo "SVA_POSITIVE : FAIL" >> "$run_dir/summary.txt"
            ((sva_fail_count+=1))

        fi

    else

        cat "$test_log"
        echo "[FAIL] SVA positive test"

        echo "SVA_POSITIVE : FAIL" >> "$run_dir/summary.txt"
        ((sva_fail_count+=1))

    fi

    ((sva_run_count+=1))

    # ------------------------------------------
    # Five negative SVA tests
    # ------------------------------------------

    for channel in AW W B AR R; do

        echo ""
        echo "------------------------------------------"
        echo "SVA NEGATIVE TEST: $channel"
        echo "------------------------------------------"

        test_log="$run_dir/SVA_NEGATIVE_${channel}.log"

        if "$sva_executable" +TEST="$channel" > "$test_log" 2>&1; then

            cat "$test_log"
            echo "[FAIL] SVA $channel violation was not detected"

            echo "SVA_NEGATIVE_$channel : FAIL" >> "$run_dir/summary.txt"
            ((sva_fail_count+=1))

        else

            if grep -Fq "[SVA ERROR] $channel channel stability violation" "$test_log"; then

                cat "$test_log"
                echo "[PASS] SVA negative test $channel"

                echo "SVA_NEGATIVE_$channel : PASS" >> "$run_dir/summary.txt"
                ((sva_pass_count+=1))

            else

                cat "$test_log"
                echo "[FAIL] Unexpected SVA simulation failure: $channel"

                echo "SVA_NEGATIVE_$channel : FAIL" >> "$run_dir/summary.txt"
                ((sva_fail_count+=1))

            fi

        fi

        ((sva_run_count+=1))

    done

fi

echo ""
echo "=========================================="
echo "           SVA TEST SUMMARY"
echo "=========================================="

echo "Total Tests : 6"
echo "Executed    : $sva_run_count"
echo "Passed      : $sva_pass_count"
echo "Failed      : $sva_fail_count"

if [ "$sva_compile_status" -ne 0 ] ||
   [ "$sva_run_count" -ne 6 ] ||
   [ "$sva_fail_count" -ne 0 ]; then
    sva_status=1
fi

{
    echo ""
    echo "SVA ASSERTION SUMMARY"
    echo "Total Tests : 6"
    echo "Executed    : $sva_run_count"
    echo "Passed      : $sva_pass_count"
    echo "Failed      : $sva_fail_count"

    if [ "$sva_status" -eq 0 ]; then
        echo "SVA Result: PASS"
    else
        echo "SVA Result: FAIL"
    fi
} >> "$run_dir/summary.txt"

# ==========================================
# PART 9: ORIGINAL RTL TESTBENCH
# ==========================================

echo ""
echo "=========================================="
echo "       ORIGINAL RTL TESTBENCH"
echo "=========================================="

rtl_tb_status=1
rtl_tb_compile_status=0

if iverilog -g2012 \
    -s tb_axi4_lite_slave \
    -o "$run_dir/axi4_lite_tb.vvp" \
    -f filelists/rtl_tb.f \
    > "$run_dir/rtl_tb_compile.log" 2>&1; then

    cat "$run_dir/rtl_tb_compile.log"
    echo "[PASS] Original RTL testbench compilation successful"

else

    cat "$run_dir/rtl_tb_compile.log"
    echo "[FAIL] Original RTL testbench compilation failed"
    rtl_tb_compile_status=1

fi

if [ "$rtl_tb_compile_status" -eq 0 ]; then

    rtl_tb_log="$run_dir/original_rtl_tb.log"

    if vvp "$run_dir/axi4_lite_tb.vvp" > "$rtl_tb_log" 2>&1; then

        cat "$rtl_tb_log"

        if grep -Fq "ALL TESTS PASSED" "$rtl_tb_log" &&
           grep -Eq 'Total checks:[[:space:]]+1065' "$rtl_tb_log"; then

            echo "[PASS] Original RTL testbench: 1065 checks"
            rtl_tb_status=0

        else

            echo "[FAIL] RTL testbench PASS message or expected check count missing"

        fi

    else

        cat "$rtl_tb_log"
        echo "[FAIL] Original RTL testbench simulation failed"

    fi

fi

{
    echo ""
    echo "ORIGINAL RTL TESTBENCH"
    echo "Expected Checks : 1065"

    if [ "$rtl_tb_status" -eq 0 ]; then
        echo "RTL Testbench Result: PASS"
    else
        echo "RTL Testbench Result: FAIL"
    fi
} >> "$run_dir/summary.txt"

# ==========================================
# PART 10: FINAL RESULT
# ==========================================

# ==========================================

echo ""
echo "=========================================="
echo "             FINAL RESULT"
echo "=========================================="

if [ "$fail_count" -eq 0 ] &&
   [ "$coverage_status" -eq 0 ] &&
   [ "$protocol_status" -eq 0 ] &&
   [ "$sva_status" -eq 0 ] &&
   [ "$rtl_tb_status" -eq 0 ]; then

    echo "[PASS] ALL VERIFICATION STAGES COMPLETE"
    echo "Final Result: PASS" >> "$run_dir/summary.txt"

else

    echo "[FAIL] REGRESSION SUITE INCOMPLETE"
    echo "Final Result: FAIL" >> "$run_dir/summary.txt"

fi

echo ""
echo "[INFO] Reports saved in: $run_dir"
echo "[INFO] Regression summary: $run_dir/summary.txt"
echo "[INFO] Coverage summary: $run_dir/coverage_summary.txt"
echo "[INFO] Coverage CSV: $run_dir/coverage_summary.csv"
echo "[INFO] Full log: $run_dir/regression.log"

if [ "$fail_count" -eq 0 ] &&
   [ "$coverage_status" -eq 0 ] &&
   [ "$protocol_status" -eq 0 ] &&
   [ "$sva_status" -eq 0 ] &&
   [ "$rtl_tb_status" -eq 0 ]; then
    exit 0
else
    exit 1
fi
